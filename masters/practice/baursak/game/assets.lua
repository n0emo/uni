local audio = require("game.audio")
local models = require("game.models")
local shader = require("game.shader")
local sprite = require("game.sprite")

local assets = {}

assets.model_specs = {
    { id = "totem", path = "build/assets/models/totem.glb", use_sprite_texture = false },
    { id = "sprite_cube", path = "build/assets/models/sprite-cube.glb", use_sprite_texture = true },
    { id = "speaker", path = "build/assets/models/speaker.glb", use_sprite_texture = false },
    { id = "shader_orb", path = "build/assets/models/shader-orb.glb", use_sprite_texture = false },
}

assets.paths = {
    shader_vs = "build/assets/shaders/scene.vs",
    shader_fs = "build/assets/shaders/scene.fs",
    sprite_png = "build/assets/sprites/mascot.png",
    sprite_json = "build/assets/sprites/mascot.json",
    audio_manifest = "build/assets/audio/manifest.json",
}

local function file_stamp(paths)
    local parts = {}
    for _, path in ipairs(paths) do
        if fs.exists(path) then
            local info = fs.stat(path)
            parts[#parts + 1] = string.format("%s:%.6f:%d", path, info.modified, info.size)
        else
            parts[#parts + 1] = path .. ":missing"
        end
    end

    return table.concat(parts, "|")
end

local function model_paths()
    local list = {}
    for _, spec in ipairs(assets.model_specs) do
        list[#list + 1] = spec.path
    end

    return list
end

local function text_stamp(paths)
    local parts = {}
    for _, path in ipairs(paths) do
        if fs.exists(path) then
            parts[#parts + 1] = path .. ":" .. fs.read(path)
        else
            parts[#parts + 1] = path .. ":missing"
        end
    end

    return table.concat(parts, "\0")
end

local function compute_stamps()
    return {
        shaders = text_stamp({ assets.paths.shader_vs, assets.paths.shader_fs }),
        sprites = file_stamp({ assets.paths.sprite_png, assets.paths.sprite_json }),
        models = file_stamp(model_paths()),
        audio = file_stamp({ assets.paths.audio_manifest }),
    }
end

local function bind_shader_to_all(store)
    if not store.shader then
        return
    end

    for _, entry in pairs(store.models or {}) do
        models.apply_shader(entry, store.shader.handle)
    end
end

local function bind_sprite_to_textured_models(store)
    if not store.sprite or not store.sprite.texture then
        return
    end

    for _, spec in ipairs(assets.model_specs) do
        if spec.use_sprite_texture and store.models[spec.id] then
            models.apply_texture(store.models[spec.id], store.sprite.texture)
        end
    end
end

function assets.load()
    local sh = shader.load(assets.paths.shader_vs, assets.paths.shader_fs)
    local sp = sprite.load(assets.paths.sprite_png, assets.paths.sprite_json)
    local md = models.load_all(assets.model_specs, sh.handle, sp.texture)
    local au = audio.load(assets.paths.audio_manifest)

    return {
        shader = sh,
        sprite = sp,
        models = md,
        audio = au,
        stamps = compute_stamps(),
        reload_counts = {
            shaders = 0,
            sprites = 0,
            models = 0,
            audio = 0,
        },
    }
end

function assets.sync(store)
    local latest = compute_stamps()
    local reloaded = {}
    local errors = {}

    if latest.shaders ~= store.stamps.shaders then
        store.stamps.shaders = latest.shaders
        local next_shader, err = shader.reload(store.shader, assets.paths.shader_vs, assets.paths.shader_fs)
        if err then
            errors[#errors + 1] = "shaders: " .. err
        else
            store.shader = next_shader
            bind_shader_to_all(store)
            store.reload_counts.shaders = store.reload_counts.shaders + 1
            reloaded[#reloaded + 1] = "shaders"
        end
    end

    if latest.sprites ~= store.stamps.sprites then
        store.stamps.sprites = latest.sprites
        local next_sprite, err = sprite.reload(store.sprite, assets.paths.sprite_png, assets.paths.sprite_json)
        if err then
            errors[#errors + 1] = "sprites: " .. err
        else
            store.sprite = next_sprite
            bind_sprite_to_textured_models(store)
            store.reload_counts.sprites = store.reload_counts.sprites + 1
            reloaded[#reloaded + 1] = "sprites"
        end
    end

    if latest.models ~= store.stamps.models then
        store.stamps.models = latest.models
        local sprite_tex = store.sprite and store.sprite.texture or nil
        local shader_handle = store.shader and store.shader.handle or nil
        local next_models, err = models.reload_all(store.models, assets.model_specs, shader_handle, sprite_tex)
        if err then
            errors[#errors + 1] = "models: " .. err
        else
            store.models = next_models
            store.reload_counts.models = store.reload_counts.models + 1
            reloaded[#reloaded + 1] = "models"
        end
    end

    if latest.audio ~= store.stamps.audio then
        store.stamps.audio = latest.audio
        local next_audio, err = audio.reload(store.audio, assets.paths.audio_manifest)
        if err then
            errors[#errors + 1] = "audio: " .. err
        else
            store.audio = next_audio
            store.reload_counts.audio = store.reload_counts.audio + 1
            reloaded[#reloaded + 1] = "audio"
        end
    end

    return reloaded, errors
end

function assets.unload(store)
    if not store then
        return
    end

    models.unload_all(store.models)
    sprite.unload(store.sprite)
    shader.unload(store.shader)
    audio.unload(store.audio)
end

return assets
