-- Compare only the mouth channels. Other rows may have changed since generation.
local function sameMouth(a, b, ids)
    if not a or not b then return false end
    for i in pairs(ids) do
        local p = "f"..i
        if a.only and not a.only[p] or a.skip and a.skip[p] then return false end
        if math.abs(((a.flex or {})[i] or 0) - ((b.flex or {})[i] or 0)) > .0001 then return false end
    end
    return true
end

local function equal(a,b)
    if a==b then return true end
    if type(a)~="table" or type(b)~="table" then return false end
    for k,v in pairs(a) do if not equal(v,b[k]) then return false end end
    for k in pairs(b) do if a[k]==nil then return false end end
    return true
end

local function matches(k,expected,ids)
    if not k or not expected or not sameMouth(k.st,expected.st,ids) then return false end
    if k.e~=expected.e or not equal(k.bz,expected.bz) then return false end
    for i in pairs(ids) do
        local p="f"..i
        if not equal((k.pe or {})[p],(expected.pe or {})[p]) then return false end
    end
    return true
end

-- A newly generated clip may have supplied the very first full face key.
-- Later partial keys interpolate from that pose, even on unrelated channels.
local function hasExpression(tr,owners,rec)
    for f,k in pairs(tr.keys) do
        local r=owners and owners[k]
        if not r or r==rec or r.base[f] or not k.st.only then return true end
        for part in pairs(k.st.only) do
            local id=tonumber(part:match("^f(%d+)$"))
            if not id or r.ids[id]==nil then return true end
        end
    end
    return false
end

-- Inserted expression-only keys can coexist in a fitted interval. A new
-- mouth key there is a manual edit and invalidates automatic replacement.
local function touches(k,ids)
    if not k then return false end
    for i in pairs(ids) do
        local p="f"..i
        if (not k.st.only or k.st.only[p]) and not (k.st.skip and k.st.skip[p]) then return true end
    end
    return false
end

local function lift(tr, record, ids, owners)
    local anchor
    for f=record.first,record.last do
        if not record.written[f] and touches(tr.keys[f],ids) then return false end
    end
    for f in pairs(record.written) do
        local k = tr.keys[f]
        if not matches(k,record.written[f],ids) then return false end
        local st = k.st
        local original = record.base[f]
        local prev = original and original.st
        for i in pairs(ids) do
            local p = "f"..i
            st.flex[i] = prev and prev.flex and prev.flex[i] or nil
            if st.only then st.only[p] = prev and prev.only and prev.only[p] or nil end
            if prev and prev.skip and prev.skip[p] then
                st.skip = st.skip or {}
                st.skip[p] = true
            end
        end
        if not prev then
            if st.only and not next(st.only) and not next(k.pe or {}) then
                tr.keys[f] = nil
            elseif not st.only then
                local baseline = record.written[f].st
                local keep = baseline.only ~= nil or st.eye ~= baseline.eye or next(st.skip or {}) ~= nil or next(k.pe or {}) ~= nil
                for i,v in pairs(st.flex) do if not ids[i] and baseline.flex[i] ~= v then keep = true end end
                for i,v in pairs(baseline.flex) do if not ids[i] and st.flex[i] ~= v then keep = true end end
                if not keep then
                    if f==record.first then anchor=k end
                    tr.keys[f] = nil
                end
            end
        end
    end
    if anchor and hasExpression(tr,owners,record) then
        tr.keys[record.first]=anchor
    end
    tr.order = {}
    for f in pairs(tr.keys) do tr.order[#tr.order+1] = f end
    table.sort(tr.order)
    return true
end

-- Changes to independent expression sliders belong to the animator.
local function merge(st, values, replace)
    st.flex = st.flex or {}
    for i in pairs(values) do
        local part = "f"..i
        if not replace and (not st.only or st.only[part]) and not (st.skip and st.skip[part])
            and math.abs(st.flex[i] or 0) > .001 then
            return false
        end
    end
    for i,v in pairs(values) do
        local part = "f"..i
        if st.only then st.only[part] = true end
        if st.skip then st.skip[part] = nil end
        st.flex[i] = math.abs(v) > .001 and v or nil
    end
    return true
end
return {lift=lift,merge=merge,matches=matches,touches=touches}
