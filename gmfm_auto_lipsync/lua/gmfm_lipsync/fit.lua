-- Fit the complete mapped mouth pose, so vowel channels change together.
-- Inputs are indexed 0..n. The returned table maps retained offsets to
-- outgoing native curve names. A pinned offset already has an editor key.
local abs,cos,pi=math.abs,math.cos,math.pi
local curves={
    {"sine",function(t) return (1-cos(pi*t))*.5 end},
    {"ease_in",function(t) return t*t end},
    {"ease_out",function(t) return t*(2-t) end},
    {"linear",function(t) return t end}
}
local tolerance=7/255
local function fit(rows,n,pin)
    local keep={[0]="sine",[n]="sine"}
    local function quiet(row)
        for _,x in pairs(row) do if abs(x)>.001 then return false end end
        return true
    end
    local wasQuiet=quiet(rows[0])
    for i=0,n do
        local silent=quiet(rows[i])
        -- A shared native key retains its easing. Keep the next sample too.
        if pin[i] or pin[i-1] or n<=4 then keep[i]="sine" end
        if silent~=wasQuiet then keep[silent and i or i-1]="sine" end
        wasQuiet=silent
        if i>0 and i<n then
            for id,v in pairs(rows[i]) do
                local l,r=rows[i-1][id],rows[i+1][id]
                if (v-l)*(r-v)<0 and math.max(abs(v-l),abs(r-v))>=.025 then
                    keep[i]="sine"
                    break
                end
            end
        end
    end
    local function choose(l,r)
        if r-l<=1 then return "sine",0 end
        local winner,err,split
        for _,curve in ipairs(curves) do
            local worst,at=0
            for i=l+1,r-1 do
                local t=curve[2]((i-l)/(r-l))
                for id,a in pairs(rows[l]) do
                    local d=abs(rows[i][id]-(a+(rows[r][id]-a)*t))
                    if d>worst then worst,at=d,i end
                end
            end
            -- Prefer a soft start and finish when fits are visually equivalent.
            if not err or worst+.002<err or (err>tolerance and worst<=tolerance) then
                winner,err,split=curve[1],worst,at
            end
        end
        return winner,err,split
    end
    local left=0
    for right=1,n do
        if keep[right] then
            local stack={right}
            while #stack>0 do
                local stop=stack[#stack]
                local ease,err,mid=choose(left,stop)
                if err<=tolerance then
                    keep[left]=ease
                    stack[#stack]=nil
                    left=stop
                else
                    -- Bound pathological splits in long, noisy recordings.
                    if stop-left>32 and math.min(mid-left,stop-mid)<(stop-left)/8 then
                        mid=math.floor((left+stop)/2)
                    end
                    stack[#stack+1]=mid
                end
            end
        end
    end
    return keep
end
return fit
