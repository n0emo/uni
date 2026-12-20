local rl = require("raylib")

local models = {}

local ALBEDO_SLOT = rl.MATERIAL_MAP_ALBEDO + 1

function models.restore(entry)
    if not entry or not entry.model or not rl.is_model_valid(entry.model) then
        return
    end

    -- Restore original shaders and textures so UnloadModel never frees shared assets.
    for i = 1, entry.model.material_count do
        local mat = rl.Material.read(entry.model.materials, i)
        if entry.original_shaders[i] then
            mat.shader = entry.original_shaders[i]
        end

        if entry.original_textures[i] and mat.maps then
            local map = rl.MaterialMap.read(mat.maps, ALBEDO_SLOT)
            map.texture = entry.original_textures[i]
            rl.MaterialMap.write(mat.maps, ALBEDO_SLOT, map)
        end

        rl.Material.write(entry.model.materials, i, mat)
    end
end

local function unload_entry(entry)
    if not entry or not entry.model then
        return
    end
    models.restore(entry)
    rl.unload_model(entry.model)
    entry.model = nil
end

function models.load_one(path)
    local model = rl.load_model(path)
    assert(rl.is_model_valid(model), "Failed to load 3D model: " .. path)

    local original_shaders = {}
    local original_textures = {}

    for i = 1, model.material_count do
        local mat = rl.Material.read(model.materials, i)
        original_shaders[i] = mat.shader

        if mat.maps then
            local map = rl.MaterialMap.read(mat.maps, ALBEDO_SLOT)
            original_textures[i] = map.texture
        end
    end

    return {
        path = path,
        model = model,
        bounds = rl.get_model_bounding_box(model),
        original_shaders = original_shaders,
        original_textures = original_textures,
    }
end

function models.apply_shader(entry, shader_handle)
    if not entry or not entry.model or not shader_handle then
        return
    end

    for i = 1, entry.model.material_count do
        local mat = rl.Material.read(entry.model.materials, i)
        mat.shader = shader_handle
        rl.Material.write(entry.model.materials, i, mat)
    end
end

function models.apply_texture(entry, texture)
    if not entry or not entry.model or not texture then
        return
    end

    for i = 1, entry.model.material_count do
        local mat = rl.Material.read(entry.model.materials, i)
        if mat.maps then
            local map = rl.MaterialMap.read(mat.maps, ALBEDO_SLOT)
            map.texture = texture
            rl.MaterialMap.write(mat.maps, ALBEDO_SLOT, map)
        end
    end
end

function models.load_all(specs, shader_handle, sprite_texture)
    local store = {}

    for _, spec in ipairs(specs) do
        local entry = models.load_one(spec.path)
        models.apply_shader(entry, shader_handle)

        if spec.use_sprite_texture and sprite_texture then
            models.apply_texture(entry, sprite_texture)
        end

        store[spec.id] = entry
    end

    return store
end

function models.reload_all(current, specs, shader_handle, sprite_texture)
    local ok, loaded = pcall(models.load_all, specs, shader_handle, sprite_texture)
    if not ok then
        return current, tostring(loaded)
    end

    models.unload_all(current)
    return loaded, nil
end

function models.unload_all(store)
    if not store then
        return
    end

    for _, entry in pairs(store) do
        unload_entry(entry)
    end
end

return models
