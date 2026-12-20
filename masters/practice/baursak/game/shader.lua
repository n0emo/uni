local rl = require("raylib")

local shader = {}

local function fetch_locations(handle)
    return {
        prop = rl.get_shader_location(handle, "uProp"),
        kitchen = rl.get_shader_location(handle, "uKitchen"),
        time = rl.get_shader_location(handle, "uTime"),
        light_dir = rl.get_shader_location(handle, "uLightDir"),
        view_pos = rl.get_shader_location(handle, "uViewPos"),
        uv_rect = rl.get_shader_location(handle, "uUvRect"),
        use_atlas = rl.get_shader_location(handle, "uUseAtlas"),
        hover = rl.get_shader_location(handle, "uHover"),
        shader_orb = rl.get_shader_location(handle, "uShaderOrb"),
    }
end

function shader.load(vs_path, fs_path)
    local handle = rl.load_shader(vs_path, fs_path)
    assert(
        rl.is_shader_valid(handle) and handle.id ~= rl.rl_get_shader_id_default(),
        "Failed to compile GLSL shader: " .. fs_path
    )

    return {
        vs_path = vs_path,
        fs_path = fs_path,
        handle = handle,
        locs = fetch_locations(handle),
    }
end

function shader.reload(current, vs_path, fs_path)
    local ok, loaded = pcall(shader.load, vs_path, fs_path)
    if not ok then
        return current, tostring(loaded)
    end

    if current then
        shader.unload(current)
    end

    return loaded, nil
end

function shader.unload(s)
    if s and s.handle and rl.is_shader_valid(s.handle) then
        rl.unload_shader(s.handle)
        s.handle = nil
    end
end

function shader.set_float(s, loc, value)
    if loc and loc >= 0 then
        rl.set_shader_value(s.handle, loc, string.pack("f", value), rl.SHADER_UNIFORM_FLOAT)
    end
end

function shader.set_vec3(s, loc, x, y, z)
    if loc and loc >= 0 then
        rl.set_shader_value(s.handle, loc, string.pack("fff", x, y, z), rl.SHADER_UNIFORM_VEC3)
    end
end

function shader.set_vec4(s, loc, x, y, z, w)
    if loc and loc >= 0 then
        rl.set_shader_value(s.handle, loc, string.pack("ffff", x, y, z, w), rl.SHADER_UNIFORM_VEC4)
    end
end

function shader.set_frame_uniforms(s, time, camera_pos)
    shader.set_vec3(s, s.locs.prop, 0, 0, 0)
    shader.set_vec4(s, s.locs.kitchen, 0, 0, 0, 0)
    shader.set_float(s, s.locs.time, time)
    shader.set_vec3(s, s.locs.light_dir, 0.55, 0.85, 0.60)
    shader.set_vec3(s, s.locs.view_pos, camera_pos.x, camera_pos.y, camera_pos.z)
end

function shader.set_object_uniforms(s, opts)
    shader.set_float(s, s.locs.hover, opts.hover and 1.0 or 0.0)
    shader.set_float(s, s.locs.use_atlas, opts.use_atlas and 1.0 or 0.0)
    shader.set_float(s, s.locs.shader_orb, opts.shader_orb and 1.0 or 0.0)

    if opts.uv_rect then
        local r = opts.uv_rect
        shader.set_vec4(s, s.locs.uv_rect, r[1], r[2], r[3], r[4])
    else
        shader.set_vec4(s, s.locs.uv_rect, 0.0, 0.0, 1.0, 1.0)
    end
end

return shader
