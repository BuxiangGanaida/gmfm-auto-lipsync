local intensity=include("gmfm_lipsync/intensity.lua")
local settle=include("gmfm_lipsync/settle.lua")
local factory = include("gmfm_lipsync/speech.lua")
local mandarin = include("gmfm_lipsync/mandarin.lua")
local audio = include("gmfm_lipsync/acoustics.lua")
local timing = include("gmfm_lipsync/timing.lua")
return function(p, fps, preview)
    local text = factory(mandarin,p.speech or "auto")
    local first = math.Round(p.first or 0)
    local n, rows, spans
    if p.mode == "text" then
        rows,n,spans = timing.render(text,p.text,fps,p.seconds or 0,p.speed or 1,p.smooth,p.pause or 1,p.ui)
        if not rows then return nil,n end
    else
        local clip = p.clip
        if not clip or not clip.path then return nil,"wav" end
        local path = clip.path
        if path:find("..",1,true) or path:find(":",1,true) or not path:lower():match("%.wav$") then return nil,"wav" end
        local size = file.Size(path,"GAME")
        if size <= 0 or size > 64*1024*1024 then return nil,"wav" end
        local bytes = file.Read(path,"GAME")
        if not bytes then return nil,"wav" end
        local length, err = audio.duration(bytes)
        if not length then return nil,"pcm" end
        local lo, hi = clip.cin or 0, length-(clip.cout or 0)
        n = math.Round((hi-lo)*fps*100/math.max(1,clip.pitch or 100))
        if n < 2 or n > math.min(1800,30*fps) then return nil,"length" end
        if p.mode=="combined" and timing.normalize(p.text):find("[{}]") then return nil,"tags" end
        if preview then return {n=n,first=first,fps=fps} end
        local d
        d,err = audio.analyze(bytes,lo,hi,fps,n,p.smooth)
        if not d then return nil,"pcm" end
        local peak = 0
        for f=0,n do peak = math.max(peak,d.activity[f]) end
        if peak < .1 then return nil,"quiet" end
        if p.mode == "combined" then
            local tokens
            tokens,err = text.parse(timing.normalize(p.text))
            if not tokens then return nil,err end
            local spans = audio.align(d,tokens)
            if not spans then return nil,"align" end
            rows,err = text.frames(tokens,fps,n,p.smooth,spans)
            if not rows then return nil,err end
            for f=0,n do
                local gate = math.min(1,.42+1.7*d.activity[f])
                if d.activity[f] < .05 and d.activity[f-1] == 0 and d.activity[f+1] == 0 then gate = 0 end
                for j=1,5 do rows[f][j] = rows[f][j]*gate end
            end
        else
            rows = d.rows
        end
    end
    if not n or n < 2 or n > math.min(1800,30*fps) then return nil,"length" end
    if preview then return {n=n,first=first,fps=fps} end
    rows=settle(rows,n,fps,p.smooth or .32)
    if spans then intensity(rows,spans,fps) end local bytes = {}
    for f=0,n do
        for j=1,7 do
            bytes[#bytes+1] = string.char(math.Round(255*math.Clamp(rows[f][j] or 0,0,1)))
        end
    end
    return {first=first,n=n,fps=fps,bytes=table.concat(bytes)}
end
