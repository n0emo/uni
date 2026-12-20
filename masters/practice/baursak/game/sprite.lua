local rl = require("raylib")

local sprite = {}

local function sorted_keys(tbl)
    local keys = {}
    for k in pairs(tbl or {}) do
        keys[#keys + 1] = k
    end

    table.sort(keys)
    return keys
end

local function start_frame_and_step(direction, count)
    if direction == "reverse" or direction == "pingpong_reverse" then
        return count, -1
    end

    return 1, 1
end

local function select_animation(s, name)
    local names = s.animation_names
    if #names == 0 then
        s.current_anim = nil
        s.frame_index = 1
        s.elapsed_ms = 0
        s.step = 1
        return
    end

    local chosen = (name and s.meta.animations[name]) and name or names[1]
    local frames = s.meta.animations[chosen]
    local playback = s.meta.playback and s.meta.playback[chosen]
    local direction = playback and playback.direction or "forward"

    s.current_anim = chosen
    s.direction = direction
    s.frame_index, s.step = start_frame_and_step(direction, #frames)
    s.elapsed_ms = 0
end

function sprite.load(png_path, json_path, preferred_anim)
    local meta = json.decode(fs.read(json_path))
    local texture = rl.load_texture(png_path)
    assert(rl.is_texture_valid(texture), "Failed to load sprite atlas: " .. png_path)

    rl.set_texture_filter(texture, rl.TEXTURE_FILTER_POINT)

    local s = {
        png_path = png_path,
        json_path = json_path,
        texture = texture,
        meta = meta,
        animation_names = sorted_keys(meta.animations),
        current_anim = nil,
        direction = "forward",
        frame_index = 1,
        step = 1,
        elapsed_ms = 0,
    }

    select_animation(s, preferred_anim)
    return s
end

function sprite.reload(current, png_path, json_path)
    local preferred = current and current.current_anim or nil
    local ok, loaded = pcall(sprite.load, png_path, json_path, preferred)
    if not ok then
        return current, tostring(loaded)
    end

    if current then
        sprite.unload(current)
    end

    return loaded, nil
end

function sprite.unload(s)
    if s and s.texture and rl.is_texture_valid(s.texture) then
        rl.unload_texture(s.texture)
        s.texture = nil
    end
end

function sprite.current_frame(s)
    if not s or not s.current_anim then
        return nil
    end

    local list = s.meta.animations[s.current_anim]
    if not list or #list == 0 then
        return nil
    end

    local idx = math.max(1, math.min(#list, s.frame_index))
    local frame_name = list[idx]
    local frame = s.meta.frames[frame_name]
    if not frame then
        return nil
    end

    return {
        name = frame_name,
        index = idx,
        count = #list,
        x = frame.x,
        y = frame.y,
        w = frame.w,
        h = frame.h,
        duration = math.max(16, frame.duration or 100),
    }
end

function sprite.uv_rect(s)
    local frame = sprite.current_frame(s)
    if not frame or not s.texture or s.texture.width <= 0 or s.texture.height <= 0 then
        return 0, 0, 1, 1
    end

    local tw = s.texture.width
    local th = s.texture.height

    return frame.x / tw, frame.y / th, frame.w / tw, frame.h / th
end

function sprite.update(s, dt)
    local frame = sprite.current_frame(s)
    if not frame or frame.count <= 1 then
        return
    end

    s.elapsed_ms = s.elapsed_ms + dt * 1000.0
    if s.elapsed_ms < frame.duration then
        return
    end

    s.elapsed_ms = s.elapsed_ms - frame.duration

    local count = frame.count
    local dir = s.direction

    if dir == "pingpong" or dir == "pingpong_reverse" then
        local next_idx = s.frame_index + s.step
        if next_idx > count then
            s.step = -1
            s.frame_index = math.max(1, count - 1)
        elseif next_idx < 1 then
            s.step = 1
            s.frame_index = math.min(count, 2)
        else
            s.frame_index = next_idx
        end
    elseif dir == "reverse" then
        s.frame_index = s.frame_index - 1
        if s.frame_index < 1 then
            s.frame_index = count
        end
    else
        s.frame_index = s.frame_index + 1
        if s.frame_index > count then
            s.frame_index = 1
        end
    end
end

function sprite.tag(s, tag)
    if not s then
        return
    end
    for _, name in ipairs(s.animation_names) do
        if name:match("-" .. tag .. "$") then
            select_animation(s, name)
            return
        end
    end
end

function sprite.next_animation(s)
    if not s or #s.animation_names <= 1 then
        return s and s.current_anim or nil
    end

    for i, name in ipairs(s.animation_names) do
        if name == s.current_anim then
            local next_name = s.animation_names[(i % #s.animation_names) + 1]
            select_animation(s, next_name)
            return next_name
        end
    end

    select_animation(s, s.animation_names[1])
    return s.current_anim
end

return sprite
