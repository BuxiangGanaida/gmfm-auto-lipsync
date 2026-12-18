-- Post-filter articulation. Never touch the seal and lip-to-teeth channels.
local function ease(x)
    x=math.min(1,math.max(0,x))
    return x*x*(3-2*x)
end
local function voice(row, weight, energy)
    local seal=math.max(row[6] or 0,row[7] or 0)
    local amount=weight*(1-ease(seal/.60))
    local total=0
    for j=1,5 do total=total+row[j] end
    amount=amount*ease(total/.36)
    if amount==0 then return end
    -- Preserve the narrow I and rounded U silhouettes even in a whisper.
    local openness={1,.44,.40,.84,.80}
    for j=1,5 do
        local x=row[j]
        if energy<0 then
            row[j]=x*(1+energy*amount*openness[j])
        else
            row[j]=x+energy*amount*openness[j]*x*(1-x)
        end
    end
    if energy>0 then
        local gap=math.min(.18,total*.18)*amount*energy
        row[1]=math.min(1,row[1]+gap*(1-row[1])*(1-.72*row[3]))
    end
end
return function(rows,spans,fps)
    for _,s in ipairs(spans) do
        if s.level=="strong" or s.level=="soft" then
            local length=s.last-s.first
            local ramp=math.max(.5,math.min(fps*.050,length*.32))
            for f=s.first+1,s.last-1 do
                local edge=ease(math.min(f-s.first,s.last-f)/ramp)
                voice(rows[f],edge,s.level=="strong" and 1.35 or -.69)
            end
        end
    end
    return rows
end