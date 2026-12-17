-- Conditioning is done in seconds before quantisation. A hard cut to
-- punctuation must settle inside the spoken span, without filling the pause.
local function settle(rows,n,fps,smooth)
    if smooth<=0 then return rows end
    local out={}
    local radius=math.max(1,math.floor(fps*(.042+.083*smooth)+.5))
    local sigma=fps*(.015+.050*smooth)
    local kernel,total={},0
    for d=-radius,radius do
        kernel[d]=math.exp(-.5*(d/sigma)^2)
        total=total+kernel[d]
    end
    local function active(f)
        if not rows[f] then return false end
        for j=1,7 do if (rows[f][j] or 0)>.001 then return true end end
        return false
    end
    local f=0
    while f<=n do
        if not active(f) then
            out[f]=rows[f]
            f=f+1
        else
            local first=f
            while f<=n and active(f) do f=f+1 end
            local last=f-1
            local fade=math.min(fps*(.066+.075*smooth),(last-first+2)/2)
            for i=first,last do
                local dst,src={},rows[i]
                local d=math.min(i-first+1,last-i+1)
                local edge=math.sin(math.min(1,d/fade)*math.pi*.5)^2
                local taper=1-(1-edge)*math.min(1,4*smooth)
                local influence=math.min(.9,2.2*smooth)
                -- Preserve lip contacts and avoid bleeding vowels through them.
                local contact=math.max(src[6] or 0,src[7] or 0)
                influence=influence*(1-contact*contact*(3-2*contact))
                for j=1,7 do
                    local x=src[j] or 0
                    local sum=0
                    for k=math.max(first,i-radius),math.min(last,i+radius) do
                        sum=sum+(rows[k][j] or 0)*kernel[k-i]
                    end
                    local mean=sum/total
                    local bias=j<=5 and x>mean and .88 or 1
                    local v=x+(mean-x)*influence*bias
                    dst[j]=j<=5 and v*taper or math.max(x,v)
                end
                out[i]=dst
            end
        end
    end
    return out
end
return settle
