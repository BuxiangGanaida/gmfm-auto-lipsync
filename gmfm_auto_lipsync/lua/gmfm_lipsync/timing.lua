-- Text timing for the speech curve engine (Lua 5.1).
-- {x1.5:...} local rate, {0.5s} rest, {2s:...} timed phrase,
-- {+0.3} extend the preceding syllable. All explicit times are seconds.
-- {soft:...} and {strong:...} attach intensity without changing duration.
local M = {}
local floor, min, max = math.floor, math.min, math.max
local function finite(x)
    return type(x) == "number" and x > -math.huge and x < math.huge
end
local function round(x)
    return floor(x + 0.5 + 1e-9)
end
local function decimal(s)
    if s and (s:match("^%d+$") or s:match("^%d*%.%d+$")) then return tonumber(s) end
end

-- Normalize common input-method variants before looking for any markers.
-- The speech engine handles punctuation in the normalized body.
local forms = {
    ["﹛"]="{", ["﹜"]="}", ["︷"]="{", ["︸"]="}", ["　"]=" ", [" "]=" "
}
for i=33,126 do
    forms[string.char(239, 188 + floor((i-32)/64), 128 + (i-32)%64)] = string.char(i)
end
function M.normalize(text)
    if type(text) ~= "string" then return "" end
    return (text:gsub("[\194-\244][\128-\191]*", forms))
end

local function message(en, zh, english, ...)
    return string.format(en and english or zh, ...)
end

local function problem(en, index, zh, english, ...)
    local prefix = message(en, "第 %d 个时间标记，", "Timing tag %d. ", index)
    return nil, prefix .. message(en, zh, english, ...)
end

local function readTag(tag, index, fps, en)
    local head, body = tag:match("^([^:]*):(.*)$")
    head = (head or tag):lower():gsub("×","x"):gsub("秒","s"):gsub("。",".")
    head = head:match("^%s*(.-)%s*$")
    local rate = decimal(head:match("^x%s*(.-)$"))
    local add = decimal(head:match("^%+%s*([%d.]+)%s*s?$"))
    local time = decimal(head:match("^([%d.]+)%s*s$"))
    local level
    if head=="soft" or head=="strong" then
        if not body then
            return problem(en,index,"强度标记缺少冒号和文本，例如 {soft:轻声}。","Add a colon and text, as in {soft:hello}.")
        end
        level=head
    elseif rate then
        if rate < 0.5 or rate > 2 then
            return problem(en,index,"局部语速应为 0.5 至 2 倍。","Local speed must be between 0.5 and 2.")
        end
        if not body then
            return problem(en,index,"倍速后缺少冒号和文本，例如 {x1.5:快说}。",
                "Add a colon and text after the speed, as in {x1.5:ni hao}.")
        end
    elseif add or time then
        if add and body then
            return problem(en,index,"延长标记应放在要延长的音节后，例如 好{+0.3}。",
                "Place the extension after the syllable, as in hao{+0.3}.")
        end
        local value = add or time
        if value <= 0 or value > 30 or round(value*fps) < 1 then
            return problem(en,index,"时长必须能取整到至少 1 帧且不超过 30 秒。",
                "Duration must round to at least one frame and cannot exceed 30 seconds.")
        end
    else
        return problem(en,index,"格式错误，请用 {x1.5:快说}、{0.5s}、{2s:慢说}、好{+0.3}、{soft:轻声} 或 {strong:强调}。",
            "Use {x1.5:ni hao}, {0.5s}, {2s:ni hao}, hao{+0.3}, {soft:hello} or {strong:yes}.")
    end
    if body and body:match("^%s*$") then
        return problem(en,index,"冒号后缺少发音文本。","Add text after the colon.")
    end
    return {index=index, body=body, rate=rate or 1, time=time, add=add, level=level}
end

-- Validate the whole control structure before invoking the pronunciation
-- engine. A malformed tag must never be spoken as part of a sentence.
local function split(text, fps, en)
    local parts, at, index = {}, 1, 0
    while at <= #text do
        local a = text:find("[{}]",at)
        if not a or a > at then
            parts[#parts+1] = {body=text:sub(at, a and a-1 or #text), rate=1}
        end
        if not a then break end
        index = index + 1
        if text:sub(a,a) == "}" then
            return problem(en,index,"多出了右花括号 }。","Unexpected closing brace }.")
        end
        local b = text:find("[{}]",a+1)
        if not b then
            return problem(en,index,"缺少右花括号 }。","Missing closing brace }.")
        end
        if text:sub(b,b) == "{" then
            return problem(en,index,"不能嵌套标记，请将各段分开。","Nested tags are not allowed. Split them into separate tags.")
        end
        local part, err = readTag(text:sub(a+1,b-1),index,fps,en)
        if not part then return nil,err end
        parts[#parts+1] = part
        at = b+1
    end
    return parts
end

local function parseError(en, err)
    local s = tostring(err)
    local word = s:match("^Invalid pinyin: ([^ ]+)")
    if word then
        return message(en,"无法解析拼音 %s，请用空格分隔音节。","Cannot parse pinyin %s. Separate syllables with spaces.",word)
    end
    local ch = s:match("^Unsupported (.-) at byte ")
    if ch then
        return message(en,"不支持字符 %s，请换用拼音。","Unsupported character %s. Try pinyin.",ch)
    end
    if s == "Unexpected control character" then
        return message(en,"文本含不支持的控制字符。","The text contains an unsupported control character.")
    end
    if s:find("Invalid UTF%-8") then
        return message(en,"文本含无效的 UTF-8 字符。","The text contains invalid UTF-8.")
    end
    local english, chinese = s:match("^(.-) / (.+)$")
    if english then return en and english or chinese end
    if en and not s:find("[\128-\255]") then return s end
    if not en and s:find("[\228-\233][\128-\191][\128-\191]") then return s end
    return message(en,"请检查文本和发音模式。","Check the text and pronunciation mode.")
end

-- A punctuation-only fragment can occur between tags. Only accept the
-- sentinel fallback if it adds exactly one final spoken token.
local function parsePart(engine, text, en)
    if text:match("^%s*$") then return {} end
    local list, err = engine.parse(text)
    if list then return list end
    list = engine.parse(text .. " a")
    if list and #list > 0 and list[#list].py then
        list[#list] = nil
        for _,token in ipairs(list) do
            if token.py then return nil,parseError(en,err) end
        end
        return list
    end
    return nil,parseError(en,err)
end

local function scan(engine, text, fps, en)
    local parts, why = split(text,fps,en)
    if not parts then return nil,why end
    local free = {}
    local groups, items, plain = {free}, {}, {}
    local voices = 0
    for _, part in ipairs(parts) do
        local prev = items[#items]
        if part.add then
            if not prev or not prev.token.py then
                return problem(en,part.index,"延长标记前需要一个发音音节，例如 好{+0.3}。",
                    "An extension needs a preceding syllable, as in hao{+0.3}.")
            end
            if prev.group ~= free or prev.extra then
                return problem(en,part.index,"已定长或已延长的音节不能再次延长。",
                    "A fixed or previously extended syllable cannot be extended again.")
            end
            prev.extra = round(part.add*fps)
        elseif not part.body then
            if prev and prev.token.pause and not prev.fixed then items[#items] = nil end
            items[#items+1] = {token={pause=part.time}, fixed=round(part.time*fps)}
            plain[#plain+1] = " "
        else
            local tokens, err = parsePart(engine,part.body,en)
            if not tokens then
                if part.index then return problem(en,part.index,"%s","%s",err) end
                return nil,err
            end
            local group = free
            if part.time then
                group = {budget=round(part.time*fps), index=part.index}
                groups[#groups+1] = group
            end
            local count = voices
            -- Do not join Latin words across tags. Adjacent Han characters
            -- still need phrase context for polyphonic readings.
            local before = plain[#plain]
            if before and (before:match("[%w]$") or part.body:match("^[%w]")) then
                plain[#plain+1] = " "
            end
            plain[#plain+1] = part.body
            for _, token in ipairs(tokens) do
                prev = items[#items]
                if token.pause and prev and prev.token.pause then
                    if not prev.fixed and prev.token.pause < token.pause then
                        prev.token, prev.rate, prev.group = token, part.rate, group
                    end
                else
                    if token.py then voices = voices+1 end
                    items[#items+1] = {token=token, group=group, rate=part.rate, level=part.level}
                end
            end
            if part.index and count == voices then
                return problem(en,part.index,"片段里需要可发音的文本。","The phrase needs spoken text.")
            end
        end
    end
    if voices == 0 then return nil,message(en,"请输入可发音的文本。","Enter text to pronounce.") end
    if #plain > 1 then
        local spoken = {}
        for _, t in ipairs(engine.parse(table.concat(plain)) or {}) do
            if t.py then spoken[#spoken+1] = t end
        end
        if #spoken == voices then
            local k = 1
            for _, item in ipairs(items) do
                if item.token.py then
                    -- Restore the engine's contextual reading, including
                    -- English digits and ambiguous pinyin next to other words.
                    item.token = spoken[k]
                    k = k+1
                end
            end
        end
    end
    return items, groups
end

-- Quantize locked durations independently. Use cumulative rounding for
-- ordinary syllables so timing error cannot build up across a long line.
local function schedule(engine, items, groups, fps, seconds, speed, en)
    local fixed = 0
    for _, group in ipairs(groups) do
        group.total, group.minimum = 0, 0
        fixed = fixed + (group.budget or 0)
    end
    for _, item in ipairs(items) do
        fixed = fixed + (item.fixed or item.extra or 0)
        if not item.fixed then
            local token, group = item.token, item.group
            local duration, err = engine.duration({token})
            if not duration then return nil, parseError(en,err) end
            item.natural = duration * fps / (speed * item.rate)
            item.minimum = token.py and max(2, round(0.05*fps)) or 1
            group[#group+1] = item
            group.total = group.total + item.natural
            group.minimum = group.minimum + item.minimum
        end
    end
    local free = groups[1]
    local target = seconds > 0 and round(seconds*fps) or fixed + max(free.minimum, round(free.total))
    if target > 1800 or target > 30*fps + 1e-8 then
        return nil,message(en,"时长超过 30 秒或 1800 帧，请分段生成。","Split the text to stay within 30 seconds and 1800 frames.")
    end
    if target < fixed then
        return nil,message(en,"固定片段、停顿和延长共 %d 帧，超过总时长 %d 帧。",
            "Timed phrases, pauses and extensions need %d frames. The total is %d.",fixed,target)
    end
    free.budget = target - fixed
    if #free == 0 and free.budget ~= 0 then
        return nil,message(en,"所有片段都已定长，共 %d 帧。请使用自动时长或匹配该帧数。",
            "All phrases have fixed durations totaling %d frames. Use automatic duration or match that total.",fixed)
    end
    for _, group in ipairs(groups) do
        if group.budget < group.minimum then
            if group.index then
                return problem(en,group.index,"此片段至少需要 %d 帧，当前只有 %d 帧。",
                    "This phrase needs at least %d frames. Only %d are available.",group.minimum,group.budget)
            end
            return nil,message(en,"总时长至少需要 %d 帧，当前只有 %d 帧。",
                "The text needs at least %d frames. Only %d are available.",fixed+group.minimum,target)
        end
        local pos, cumulative, reserve = 0, 0, group.minimum
        for _, item in ipairs(group) do
            reserve = reserve - item.minimum
            cumulative = cumulative + item.natural
            local stop = round(group.budget * cumulative / group.total)
            stop = max(pos + item.minimum, min(group.budget-reserve, stop))
            item.frames = stop - pos + (item.extra or 0)
            pos = stop
        end
    end
    return target
end

function M.render(engine, text, fps, seconds, speed, smooth, pause, language)
    local en = language == "en"
    text = M.normalize(text)
    if #text == 0 then return nil,message(en,"请输入可发音的文本。","Enter text to pronounce.") end
    if not finite(fps) or fps <= 0 then
        return nil,message(en,"帧率必须为正数。","Frame rate must be positive.")
    end
    if not finite(seconds) or seconds < 0 or seconds > 30 then
        return nil,message(en,"时长范围为 0 至 30 秒，0 表示自动。",
            "Duration must be 0 to 30 seconds. Use 0 for automatic timing.")
    end
    if not finite(speed) or speed < 0.5 or speed > 2 then
        return nil,message(en,"整体语速范围为 0.5 至 2 倍。","Overall speed must be between 0.5 and 2.")
    end
    if smooth == nil then smooth = 0.5 end
    if not finite(smooth) or smooth < 0 or smooth > 1 then
        return nil,message(en,"平滑度范围为 0 至 1。","Smoothing must be between 0 and 1.")
    end
    if pause == nil then pause = 1 end
    if not finite(pause) or pause < 0.25 or pause > 3 then
        return nil,message(en,"标点停顿系数范围为 0.25 至 3。","Pause scale must be between 0.25 and 3.")
    end
    local items, groups = scan(engine, text, fps, en)
    if not items then return nil, groups end
    for _, item in ipairs(items) do
        if item.token.pause and not item.fixed then
            item.token = {pause=item.token.pause * pause}
        end
    end
    local n, err = schedule(engine, items, groups, fps, seconds, speed, en)
    if not n then return nil, err end
    local tokens, spans, cursor = {}, {}, 0
    for i, item in ipairs(items) do
        tokens[i] = item.token
        local finish = cursor + (item.fixed or item.frames)
        if item.token.py then
            -- Speech windows share their boundary. Before a rest, release
            -- the endpoint so exactly the requested number of frames are quiet.
            local rest = items[i+1] and items[i+1].token.pause
            spans[#spans+1] = {first=cursor, last=rest and finish-1 or finish,
                level=item.level, py=item.token.py, en=item.token.en}
        end
        cursor = finish
    end
    local rows, why = engine.frames(tokens, fps, n, smooth, spans)
    if not rows then return nil, parseError(en,why) end
    return rows, n, spans
end

return M


