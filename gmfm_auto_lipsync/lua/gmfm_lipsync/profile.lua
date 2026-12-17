-- Convert normalized A I U E O seal teeth channels to available model controllers.
local names = {
    {"moutha","あ","口あ","visemeaa","vrcvaa","aa"},
    {"mouthi","い","口い","visemeih","vrcvih","vrcvi"},
    {"mouthu","う","口う","visemeou","vrcvou","vrcvu"},
    {"mouthe","え","口え","visemee","vrcve"},
    {"moutho","お","口お","visemeoh","vrcvoh"},
    {"mouthclose","mouthclosed","mouthpress","lipclose","visemepp","vrcvpp","mbp"},
    {"mouthbite","visemeff","vrcvff"}
}
local function project(ent, matrix)
    local limits = {}
    for id in pairs(matrix) do
        local low, high = ent:GetFlexBounds(id)
        limits[id] = {low or 0, high or 1}
    end
    return function(row, strength)
        local values = {}
        for id, weights in pairs(matrix) do
            local x = 0
            for ch, scale in pairs(weights) do x = x + row[ch] * scale end
            local range = limits[id]
            values[id] = math.Clamp(x * strength, range[1], range[2])
        end
        return values
    end
end
return function(sa, ent, manual)
    local lookup, ids, mat = {}, {}, {}
    for id = 0, ent:GetFlexNum()-1 do
        local key = (ent:GetFlexName(id) or ""):lower():gsub("[%s%._%-]", "")
        lookup[key] = lookup[key] or id
    end
    for ch, group in ipairs(names) do
        for _, name in ipairs(group) do
            if lookup[name] then ids[ch] = lookup[name] break end
        end
    end
    if manual and next(manual) then
        local occupied={}
        for ch,label in ipairs({"A","I","U","E","O"}) do
            local name=manual[label]
            if name then
                local id=lookup[name:lower():gsub("[%s%._%-]","")]
                if id==nil or ent:GetFlexName(id)~=name or occupied[id] then return end
                ids[ch]=id
                occupied[id]=true
            end
        end
        if not ids[1] then ids[1]=lookup.jawopen or lookup.jawdrop or lookup.mouthopen end
        if not ids[1] then return end
    end
    local count = 0
    for ch = 1, 5 do if ids[ch] then count = count + 1 end end
    if ids[1] and (count >= 2 or manual and next(manual)) then
        local function add(target, from, gain)
            local id = ids[target] or ids[1]
            mat[id] = mat[id] or {}
            mat[id][from] = (mat[id][from] or 0) + gain
        end
        for ch = 1, 7 do
            if ids[ch] then add(ch, ch, ch == 1 and .88 or 1)
            elseif ch == 4 then add(2,4,.61) add(1,4,.32)
            elseif ch == 5 then add(3,5,.69) add(1,5,.29)
            elseif ch == 2 then add(4,2,.52)
            elseif ch == 3 then add(5,3,.65)
            elseif ch == 7 then add(2,7,.16) end
        end
        return project(ent, mat), count, ids
    end
    local native = sa.MouthMap and sa.MouthMap(ent)
    if native and next(native) then
        for id, w in pairs(native) do
            -- Keep expression controls independent, even if the phoneme file drives them.
            local name = (ent:GetFlexName(id) or ""):lower():gsub("[%s%._%-]", "")
            local protected = false
            for _,token in ipairs({"corner","smile","frown","brow","blink","eyelid","eyeball"}) do
                if name:find(token,1,true) then protected = true break end
            end
            if not protected then
                local a, i, u = w[1] or 0, w[2] or 0, w[3] or 0
                mat[id] = {a, .32*a+i, .39*a+u, .56*a+.6*i, .68*a+.7*u, w[4] or 0, w[5] or 0}
            end
        end
    else
        local jaw = ids[1] or lookup.jawopen or lookup.mouthopen
        if not jaw then return end
        mat[jaw] = {1,.32,.4,.54,.66,0,.1}
    end
    if next(mat) then return project(ent, mat), 0 end
end
