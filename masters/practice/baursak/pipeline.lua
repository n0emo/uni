local pipeline = {}

pipeline.models = {
    { object = "Baursak", blend = "assets/models/kitchen.blend", output = "build/assets/models/baursak.glb" },
    { object = "Skillet", blend = "assets/models/kitchen.blend", output = "build/assets/models/skillet.glb" },
    { object = "Totem", output = "build/assets/models/totem.glb" },
    { object = "SpriteCube", output = "build/assets/models/sprite-cube.glb" },
    { object = "Speaker", output = "build/assets/models/speaker.glb" },
    { object = "ShaderOrb", output = "build/assets/models/shader-orb.glb" },
}

local function print_warnings(result)
    for _, warning in ipairs(result.warnings or {}) do
        io.stderr:write("WARNING: ", warning, "\n")
    end
end

local function ensure_dir(path)
    local parent = tostring(fs.path(path).parent)
    if parent ~= "" then
        fs.mkdir(parent, { parents = true, exist_ok = true })
    end
end

local function slugify(name, index)
    local slug = name:lower():gsub("[^%w]+", "-"):gsub("^-+", ""):gsub("-+$", "")
    if slug == "" then
        return "song-" .. tostring(index)
    end
    return slug
end

function pipeline.build_models()
    local assets = require("assets")

    for _, entry in ipairs(pipeline.models) do
        ensure_dir(entry.output)
        local result = assets.blender.glb({
            blend = entry.blend or "assets/models/scene.blend",
            object = entry.object,
            output = entry.output,
        })
        print_warnings(result)
    end
end

function pipeline.build_sprites()
    local assets = require("assets")

    ensure_dir("build/assets/sprites/mascot.png")
    local result = assets.aseprite.atlas({
        files = { "assets/sprites/mascot.aseprite" },
        png = "build/assets/sprites/mascot.png",
        json = "build/assets/sprites/mascot.json",
    })
    print_warnings(result)
    print_warnings(assets.aseprite.atlas({
        files = { "assets/sprites/tree.aseprite" },
        png = "build/assets/sprites/tree.png",
        json = "build/assets/sprites/tree.json",
    }))
end

function pipeline.build_shader(source, stage, output, depfile)
    local assets = require("assets")

    ensure_dir(output)
    ensure_dir(depfile)

    local result = assets.glsl.validate({
        source = source,
        stage = stage,
        output = output,
        depfile = depfile,
    })
    print_warnings(result)
end

function pipeline.build_audio()
    local assets = require("assets")
    local project_path = "assets/audio/demo.fms"
    local out_dir = "build/assets/audio"

    fs.mkdir(out_dir, { parents = true, exist_ok = true })

    local meta = assets.famistudio.inspect({ project = project_path })
    local music_list = json.array()
    local sound_list = json.array()

    for _, song in ipairs(meta.songs) do
        local is_music = song.loop_point ~= nil
        local slug = slugify(song.name, song.index)
        local ext = is_music and ".ogg" or ".wav"
        local output = string.format("%s/%02d-%s%s", out_dir, song.index, slug, ext)

        local result = assets.famistudio.export({
            project = project_path,
            song = song.index,
            output = output,
            sample_rate = 44100,
            loops = 1,
        })
        print_warnings(result)

        local entry = {
            index = song.index,
            name = song.name,
            path = output,
            looping = is_music,
        }

        if is_music then
            music_list[#music_list + 1] = entry
        else
            sound_list[#sound_list + 1] = entry
        end
    end

    -- Fallback: if no song has a loop point, treat the first song as music.
    if #music_list == 0 and #sound_list > 0 then
        local first = table.remove(sound_list, 1)
        first.looping = true
        music_list[1] = first
    end

    local manifest = {
        source = project_path,
        project = meta.name or "demo",
        music = music_list,
        sounds = sound_list,
    }

    local manifest_path = out_dir .. "/manifest.json"
    fs.write(manifest_path .. ".tmp", json.encode(manifest, { pretty = true }))
    fs.rename(manifest_path .. ".tmp", manifest_path)
end

return pipeline
