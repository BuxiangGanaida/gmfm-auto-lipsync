-- PCM analysis in relative frame coordinates. No file I/O or engine dependencies.
local M = {}
local min, max, floor, sqrt, abs = math.min, math.max, math.floor, math.sqrt, math.abs
local byte, sub = string.byte, string.sub
local function clip(x)
    return min(1, max(0, x))
end
local function round(x)
    return floor(x + 0.5)
end
local function finite(x)
    return type(x) == "number" and x > -math.huge and x < math.huge
end
local function u16(s, i)
    local a, b = byte(s, i, i + 1)
    return a + 256 * b
end
local function u32(s, i)
    return u16(s, i) + 65536 * u16(s, i + 2)
end

local function parse(s)
    if type(s) ~= "string" or #s < 12 or sub(s, 1, 4) ~= "RIFF" or sub(s, 9, 12) ~= "WAVE" then
        return nil, "请使用未压缩的 PCM WAV 文件"
    end
    local limit = u32(s, 5) + 8
    if limit > #s then return nil, "WAV 文件不完整" end
    local at, fmt, pos, size = 13
    local count = 0
    while at + 7 <= limit do
        local name, len = sub(s, at, at + 3), u32(s, at + 4)
        at = at + 8
        count = count + 1
        if count > 4096 or at + len - 1 > limit then return nil, "WAV 数据块损坏" end
        if name == "fmt " and not fmt then
            if len < 16 then return nil, "WAV 格式块过短" end
            local tag = u16(s, at)
            if tag == 65534 then
                if len < 40 or u16(s, at+16) < 22 or
                    sub(s, at+28, at+39) ~= "\0\0\16\0\128\0\0\170\0\56\155\113" then
                    return nil, "不支持此扩展 WAV 格式"
                end
                tag = u32(s, at + 24)
            end
            local ch, rate, stride, bits = u16(s, at+2), u32(s, at+4), u16(s, at+12), u16(s, at+14)
            if tag ~= 1 or (bits ~= 8 and bits ~= 16 and bits ~= 24 and bits ~= 32) then
                return nil, "请转换为 8/16/24/32 位整数 PCM WAV"
            end
            if ch < 1 or ch > 2 or rate < 8000 or rate > 192000 or stride ~= ch * bits / 8 then
                return nil, "请使用 8–192 kHz 的单声道或立体声 PCM WAV"
            end
            fmt = { rate = rate, stride = stride, width = bits / 8, channels = ch }
        elseif name == "data" and len > 0 and not pos then
            pos, size = at, len
        end
        if fmt and pos then break end
        at = at + len + len % 2
    end
    if not pos or not fmt or size % fmt.stride ~= 0 then
        return nil, "WAV 缺少有效音频数据"
    end
    fmt.offset, fmt.samples = pos, size / fmt.stride
    fmt.duration = fmt.samples / fmt.rate
    return fmt
end

function M.duration(s)
    local fmt, err = parse(s)
    if fmt then return fmt.duration end
    return nil, err
end

-- Use the upper 16 bits for wider integer PCM. Select the stronger stereo
-- channel per block, so inverted channels cannot cancel each other.
local function sample(s, pos, width)
    if width == 1 then return (byte(s, pos) - 128) / 128 end
    local a, b = byte(s, pos + width - 2, pos + width - 1)
    return ((b >= 128 and b - 256 or b) + a / 256) / 128
end

-- Short-time resonator bank. Keep all sample buffers block-sized.
local function features(s, fmt, lo, hi)
    local rate, width, stride = fmt.rate, fmt.width, fmt.stride
    local step = max(1, floor(rate / 10000))
    local sr = rate / step
    local bank = {}
    for i, f in ipairs({260, 475, 765, 1110, 1540, 2100, 2750, min(3750, sr * 0.45)}) do
        local w = 2 * math.pi * f / sr
        local a = math.sin(w) / 4.6
        bank[i] = {a / (1 + a), 2 * math.cos(w) / (1 + a), (a - 1) / (1 + a)}
    end
    local left, right, blocks = {}, {}, {}
    local stereo = fmt.channels == 2
    local len = (hi - lo) / rate
    local count = max(1, round(len * 80))
    local pad = round(sr * 0.010) * step
    for k = 1, count do
        local begin = max(lo, lo + floor((k-1) * (hi-lo) / count) - pad)
        local stop = min(hi, lo + floor(k * (hi-lo) / count) + pad)
        local l2, r2, lsum, rsum, total = 0, 0, 0, 0, 0
        for p = fmt.offset + begin * stride, fmt.offset + (stop-1) * stride, step * stride do
            local v = sample(s, p, width)
            total = total + 1
            left[total] = v
            lsum, l2 = lsum + v, l2 + v * v
            if stereo then
                local u = sample(s, p + width, width)
                right[total] = u
                rsum, r2 = rsum + u, r2 + u * u
            end
        end
        local lmean, rmean = lsum / total, rsum / total
        local el, er = l2 / total - lmean^2, r2 / total - rmean^2
        local wave, mean, power = left, lmean, el
        if er > el then wave, mean, power = right, rmean, er end
        local b = { level = sqrt(max(0, power)), z = 0 }
        blocks[k] = b
        if power > 1e-10 then
            local prev, older, changes = 0, 0, 0
            for j = 1, total do
                local x = wave[j] - mean
                if x * prev < 0 then changes = changes + 1 end
                wave[j] = x - older
                older, prev = prev, x
            end
            b.z = changes * sr / (2 * total)
            for i = 1, #bank do
                local c = bank[i]
                local gain, c1, c2 = c[1], c[2], c[3]
                local energy, y1, y2 = 0, 0, 0
                for j = 1, total do
                    local y = wave[j] * gain + c1 * y1 + c2 * y2
                    energy = energy + y * y
                    y2, y1 = y1, y
                end
                b[i] = sqrt(energy / total)
            end
        else
            for i = 1, #bank do b[i] = 0 end
        end
    end
    return blocks
end

local function blend(a, b, t)
    return a + (b-a) * t
end

-- Relative low and upper formant energy distinguish open, spread and
-- rounded shapes. Noise and nasal cues are deliberately low-confidence.
local function shapes(blocks)
    local levels = {}
    for i, b in ipairs(blocks) do levels[i] = b.level end
    table.sort(levels)
    local ref = max(0.0005, levels[math.ceil(#levels * 0.94)], levels[#levels] * 0.15)
    local noise = min(ref * 0.10, levels[math.ceil(#levels * 0.10)] * 1.6)
    local gate = max(0.00008, noise, ref * 0.014)
    for _, b in ipairs(blocks) do
        local level = clip((b.level - gate) / (ref - gate))
        local strength = level ^ 0.48
        local low = b[1] + 0.46*b[2] + 1e-8
        local mid = b[3] + 0.65*b[4]
        local upper = b[6] + b[7]
        local open = clip((mid / (mid + low) - 0.44) * 2.95)
        local jaw = open * clip((b[4] / (b[3] + b[4] + 1e-8) - 0.425) * 6)
        local front = clip(((upper + b[8]) / (b[4] + b[5] + 0.13*low) - 0.46) * 2.35)
        local central = clip((b[5] / (b[4] + 1e-8) - 0.58) * 2.8)
        local hiss = clip((b.z-1450)/1300) * clip((b[8]+upper)/(low+mid))
        local dark = clip((b[1] / (b[1]+mid+upper+1e-8) - 0.55)*3)
        local closure = dark * (1-strength) * 0.80
        local voice = strength * (1 - 0.72*hiss) * (1 - closure)
        local spread = voice * front
        local back = voice * (1-front)
        b[1] = back * jaw + 0.30 * spread * jaw
        b[2] = spread * (1-0.88*open)
        b[3] = back * (1-open)
        b[4] = spread * open * 0.85 + back * (open-jaw) * central
        b[5] = back * (open-jaw) * (1-central)
        b[6] = closure * clip(strength*4)
        b[7] = hiss * min(0.46, strength*1.2)
        b.activity = strength
    end
end

local function frames(blocks, n, seconds, smooth, fps)
    local rows, activity = {}, {}
    local radius = math.ceil(smooth * 0.065 * #blocks / seconds)
    radius = min(radius, #blocks, 8)
    for i = 0, n do
        local x = i * #blocks / n + 0.5
        local a = max(1, floor(x)-radius)
        local b = min(#blocks, floor(x)+1+radius)
        local row = {0,0,0,0,0,0,0}
        local sum = 0
        for j = a, b do
            local r = blocks[j]
            local w = max(0, 1 - abs(j-x)/(1+smooth*0.065*#blocks/seconds))
            sum = sum + w
            for c = 1, 7 do row[c] = row[c] + r[c] * w end
        end
        if i == 0 or i == n then
            for c = 1, 7 do row[c] = 0 end
        else
            for c = 1, 7 do row[c] = clip(row[c] / sum) end
        end
        local k = min(#blocks, max(1, floor(x)))
        local h = min(#blocks, k+1)
        activity[i] = blend(blocks[k].activity, blocks[h].activity, clip(x-k))
        rows[i] = row
    end
    return {rows = rows, activity = activity, n = n, duration = seconds, fps = fps}
end

function M.analyze(s, startSeconds, stopSeconds, fps, n, smooth)
    local fmt, err = parse(s)
    if not fmt then return nil, err end
    if startSeconds == nil then startSeconds = 0 end
    if stopSeconds == nil then stopSeconds = fmt.duration end
    if smooth == nil then smooth = 0.45 end
    if not finite(startSeconds) or not finite(stopSeconds) or not finite(fps)
        or fps <= 0 or not finite(n) or n ~= floor(n) or n < 2 or not finite(smooth) then
        return nil, "无效的分析区间或帧率"
    end
    local lo = max(0, round(startSeconds * fmt.rate))
    local hi = min(fmt.samples, round(stopSeconds * fmt.rate))
    if lo >= hi then return nil, "所选区间没有音频" end
    local len = (hi - lo) / fmt.rate
    if len > 180 or n > 21600 then return nil, "请将音频分段至 180 秒和 21600 帧以内" end
    local blocks = features(s, fmt, lo, hi)
    shapes(blocks)
    return frames(blocks, n, len, clip(smooth), fps)
end

-- Split only at plausible speech boundaries. Remove long quiet runs from
-- the duration model while retaining their real positions for reconstruction.
local function speechGrid(d)
    local frames, valley, gaps = {}, {}, {}
    local threshold, energy = 0.115, d.activity
    local hz = d.n / d.duration
    local nextFrame = 1
    for i = 1, d.n-1 do
        if energy[i] >= threshold then
            if #frames > 0 and i-nextFrame < max(2, round(hz*0.065)) then
                for j = nextFrame, i-1 do frames[#frames+1] = j end
            end
            frames[#frames+1] = i
            nextFrame = i + 1
        end
    end
    local reach = min(24, max(2, round(hz*0.095)))
    for k = 1, #frames-1 do
        local left, right = frames[k], frames[k+1]
        local lmax, rmax = 0, 0
        for j = 0, reach do
            lmax = max(lmax, energy[max(0, left-j)])
            rmax = max(rmax, energy[min(d.n, right+j)])
        end
        gaps[k] = (right-left-1)/hz
        local dip = (energy[left]+energy[right]) / (0.02+lmax+rmax)
        valley[k] = gaps[k] > 0 and 0 or clip(dip) + 0.25*energy[left]
    end
    return frames, valley, gaps
end

-- Keep a reachable nominal split plus the best local minimum in each bin.
-- Bounding the beam prevents quadratic cost on long dialogue.
local function choices(expect, nominal, first, last, radius, valley, gaps, pause)
    local lo = max(first, floor(expect-radius))
    local hi = min(last, math.ceil(expect+radius))
    local step = max(1, math.ceil((hi-lo+1)/26))
    local keys, costs = {}, {}
    local function score(k)
        local gap = gaps[k]
        local drift = (k-expect)/radius
        local c = 1.05*valley[k] + 1.7*drift*drift
        if pause > 0 then
            c = c - 3.5*clip(gap/max(0.08, min(0.32, pause)))
        else
            c = c - 0.45*clip(gap/0.15)
        end
        return c
    end
    for a = lo, hi, step do
        local best, value = a, score(a)
        for j = a+1, min(a+step-1, hi) do
            local cost = score(j)
            if cost < value then best, value = j, cost end
        end
        keys[#keys+1], costs[best] = best, value
    end
    if not costs[nominal] then keys[#keys+1], costs[nominal] = nominal, score(nominal) end
    return keys, costs
end

function M.align(d, tokens)
    if type(d) ~= "table" or not d.activity or type(tokens) ~= "table" then
        return nil, "缺少语音或音节数据"
    end
    local weight, pause, sum = {}, {}, 0
    for _, token in ipairs(tokens) do
        if token.py then
            local w = finite(token.weight) and min(4, max(0.15, token.weight)) or 1
            weight[#weight+1], sum = w, sum+w
        elseif finite(token.pause) and token.pause > 0 and #weight > 0 then
            pause[#weight] = (pause[#weight] or 0) + token.pause
        end
    end
    local m = #weight
    if m == 0 then return nil, "没有可对齐的音节" end
    local grid, valley, gaps = speechGrid(d)
    local size = #grid
    if size == 0 then return nil, "没有检测到有效语音" end
    if size < m then return nil, "语音帧数少于音节数，请缩短文本或提高帧率" end
    local radius = min(140, max(5, size/m * 2, min(size*0.05, d.n/d.duration * 1.2)))
    local prev, costs = {0}, {[0]=0}
    local back, progress = {}, 0
    for i = 1, m do
        progress = progress + weight[i]
        local expected = i + (size-m)*progress/sum
        local goal = 1 + (size-m)*weight[i]/sum
        local nextKeys, boundary = {size}, {[size]=0}
        if i < m then
            nextKeys, boundary = choices(expected, round(expected), i, size-m+i,
                radius, valley, gaps, pause[i] or 0)
        end
        local current, parents = {}, {}
        for _, k in ipairs(nextKeys) do
            local best = math.huge
            for _, j in ipairs(prev) do
                if j < k and costs[j] then
                    local deviation = (k-j-goal)/goal
                    local cost = costs[j] + deviation*deviation * 2.75
                    if cost < best then best, parents[k] = cost, j end
                end
            end
            if parents[k] then current[k] = best + boundary[k] end
        end
        back[i], prev, costs = parents, nextKeys, current
    end
    local spans, edge = {}, size
    for i = m, 1, -1 do
        local start = back[i][edge]
        if not start then return nil, "无法对齐，请检查音频和文本长度" end
        local first, last = grid[start+1], grid[edge]
        if start == 0 or gaps[start] > 0 then first = first-1 end
        if edge == size or gaps[edge] > 0 then last = last+1 else last = grid[edge+1] end
        spans[i] = {first=first, last=last}
        edge = start
    end
    return spans
end

return M
