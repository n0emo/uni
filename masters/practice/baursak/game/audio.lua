local rl = require("raylib")

local audio = {}

local MUSIC_VOLUME = 0.065
local SFX_VOLUME = 0.09

local function unload_store(a)
    if not a then
        return
    end

    for _, track in ipairs(a.music or {}) do
        if track.stream and rl.is_music_valid(track.stream) then
            rl.stop_music_stream(track.stream)
            rl.unload_music_stream(track.stream)
        end
    end

    for _, sfx in ipairs(a.sounds or {}) do
        if sfx.sound and rl.is_sound_valid(sfx.sound) then
            rl.unload_sound(sfx.sound)
        end
    end
end

local function start_active_music(a)
    local track = a.music[a.active_music]
    if not track or not track.stream then
        return
    end

    rl.set_music_volume(track.stream, a.muted and 0.0 or MUSIC_VOLUME)
    if not a.muted then
        rl.play_music_stream(track.stream)
    end
end

function audio.load(manifest_path, muted, preferred_music_name)
    local manifest = json.decode(fs.read(manifest_path))

    local store = {
        manifest_path = manifest_path,
        project = manifest.project or "FamiStudio",
        music = {},
        sounds = {},
        sounds_by_name = {},
        active_music = 1,
        muted = muted or false,
    }

    if not rl.is_audio_device_ready() then
        return store
    end

    for _, item in ipairs(manifest.music or {}) do
        local stream = rl.load_music_stream(item.path)
        assert(rl.is_music_valid(stream), "Failed to load music stream: " .. item.path)
        stream.looping = true

        store.music[#store.music + 1] = {
            name = item.name,
            path = item.path,
            stream = stream,
        }

        if preferred_music_name and item.name == preferred_music_name then
            store.active_music = #store.music
        end
    end

    for _, item in ipairs(manifest.sounds or {}) do
        local sound = rl.load_sound(item.path)
        assert(rl.is_sound_valid(sound), "Failed to load sound effect: " .. item.path)
        rl.set_sound_volume(sound, SFX_VOLUME)

        local entry = {
            name = item.name,
            path = item.path,
            sound = sound,
        }

        store.sounds[#store.sounds + 1] = entry
        store.sounds_by_name[item.name:lower()] = entry
    end

    require("game.resonance").load(store)
    start_active_music(store)
    return store
end

function audio.reload(current, manifest_path)
    local muted = current and current.muted or false
    local active_name = nil
    if current and current.music[current.active_music] then
        active_name = current.music[current.active_music].name
    end

    local ok, loaded = pcall(audio.load, manifest_path, muted, active_name)
    if not ok then
        return current, tostring(loaded)
    end

    unload_store(current)
    return loaded, nil
end

function audio.unload(a)
    unload_store(a)
end

function audio.level(a, quiet)
    if not a then
        return
    end
    a.volume = quiet and 0.016 or MUSIC_VOLUME
    local track = a.music[a.active_music]
    if track then
        rl.set_music_volume(track.stream, a.volume)
    end
end

function audio.update(a)
    if not a or a.muted then
        return
    end

    local track = a.music[a.active_music]
    if track and track.stream and rl.is_music_valid(track.stream) then
        rl.update_music_stream(track.stream)
    end
end

function audio.toggle_mute(a)
    if not a then
        return false
    end

    a.muted = not a.muted

    local track = a.music[a.active_music]
    if track and track.stream and rl.is_music_valid(track.stream) then
        if a.muted then
            rl.stop_music_stream(track.stream)
        else
            rl.set_music_volume(track.stream, a.volume or MUSIC_VOLUME)
            rl.play_music_stream(track.stream)
        end
    end

    return a.muted
end

function audio.next_music(a)
    if not a or #a.music <= 1 then
        return audio.current_music_name(a)
    end

    local current = a.music[a.active_music]
    if current and current.stream and rl.is_music_valid(current.stream) then
        rl.stop_music_stream(current.stream)
    end

    a.active_music = (a.active_music % #a.music) + 1
    start_active_music(a)
    return audio.current_music_name(a)
end

function audio.current_music_name(a)
    if not a or not a.music[a.active_music] then
        return "None"
    end

    return a.music[a.active_music].name
end

function audio.play_sfx(a, name)
    if not a or a.muted then
        return false
    end

    local entry = name and a.sounds_by_name[name:lower()] or nil
    if not entry then
        entry = a.sounds[1]
    end

    if entry and entry.sound and rl.is_sound_valid(entry.sound) then
        rl.play_sound(entry.sound)
        return true
    end

    return false
end

return audio
