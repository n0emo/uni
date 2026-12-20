local rl = require("raylib")

local shader = require("game.shader")
local sprite = require("game.sprite")

local scene = {}

local ORIGIN = rl.Vector3.new(0, 0, 0)
local UP = rl.Vector3.new(0, 1, 0)

local COLOR_FLOOR = rl.get_color(0x18152aff)
local COLOR_PEDESTAL = rl.get_color(0x282246ff)
local COLOR_PEDESTAL_HOVER = rl.get_color(0x52458cff)
local COLOR_RING = rl.get_color(0x473a7aff)

scene.items = {
    {
        id = "totem",
        title = "Blender Model",
        subtitle = "Totem",
        app_kind = "blender",
        app_label = "Blender",
        source = "assets/models/scene.blend",
        position = { -3.9, 1.35, 0.0 },
        spin_speed = 0.55,
        bob_phase = 0.0,
        use_atlas = false,
        shader_orb = false,
        tint = rl.WHITE,
        hint = "Edit mesh in Blender and save to hot-reload",
    },
    {
        id = "sprite_cube",
        title = "Aseprite 3D Texture",
        subtitle = "Animated Sprite",
        app_kind = "aseprite",
        app_label = "Aseprite",
        source = "assets/sprites/mascot.aseprite",
        position = { -1.3, 1.35, 0.0 },
        spin_speed = 0.45,
        bob_phase = 1.4,
        use_atlas = true,
        shader_orb = false,
        tint = rl.WHITE,
        hint = "Click to open in Aseprite  |  Right-click / Tab: switch animation tag",
    },
    {
        id = "speaker",
        title = "FamiStudio Audio",
        subtitle = "Music & SFX",
        app_kind = "famistudio",
        app_label = "FamiStudio",
        source = "assets/audio/demo.fms",
        position = { 1.3, 1.35, 0.0 },
        spin_speed = 0.35,
        bob_phase = 2.8,
        use_atlas = false,
        shader_orb = false,
        pulse_with_music = true,
        tint = rl.WHITE,
        hint = "Click to open in FamiStudio  |  Right-click / M: mute  |  Space: SFX",
    },
    {
        id = "shader_orb",
        title = "GLSL Shader",
        subtitle = "Live Material",
        app_kind = "shader",
        app_label = "Editor",
        source = "assets/shaders/scene.fs",
        position = { 3.9, 1.35, 0.0 },
        spin_speed = 0.65,
        bob_phase = 4.2,
        use_atlas = false,
        shader_orb = true,
        tint = rl.WHITE,
        hint = "Edit scene.fs or common.glsl and save to hot-reload",
    },
}

function scene.new_camera_state()
    return {
        yaw = 0.0,
        pitch = 0.34,
        distance = 9.4,
        target = { 0.0, 1.25, 0.0 },
    }
end

function scene.build_camera(cam_state)
    local cos_p = math.cos(cam_state.pitch)
    local sin_p = math.sin(cam_state.pitch)
    local x = cam_state.target[1] + cam_state.distance * cos_p * math.sin(cam_state.yaw)
    local y = cam_state.target[2] + cam_state.distance * sin_p
    local z = cam_state.target[3] + cam_state.distance * cos_p * math.cos(cam_state.yaw)

    return rl.Camera3D.new(
        rl.Vector3.new(x, y, z),
        rl.Vector3.new(cam_state.target[1], cam_state.target[2], cam_state.target[3]),
        UP,
        42.0,
        rl.CAMERA_PERSPECTIVE
    )
end

function scene.update_camera(cam_state, dt)
    if rl.is_mouse_button_down(rl.MOUSE_BUTTON_RIGHT) then
        local delta = rl.get_mouse_delta()
        cam_state.yaw = cam_state.yaw - delta.x * 0.007
        cam_state.pitch = math.max(0.08, math.min(1.25, cam_state.pitch + delta.y * 0.007))
    end

    local turn = 1.6 * dt
    if rl.is_key_down(rl.KEY_LEFT) or rl.is_key_down(rl.KEY_A) then
        cam_state.yaw = cam_state.yaw - turn
    end
    if rl.is_key_down(rl.KEY_RIGHT) or rl.is_key_down(rl.KEY_D) then
        cam_state.yaw = cam_state.yaw + turn
    end
    if rl.is_key_down(rl.KEY_UP) or rl.is_key_down(rl.KEY_W) then
        cam_state.pitch = math.min(1.25, cam_state.pitch + turn * 0.7)
    end
    if rl.is_key_down(rl.KEY_DOWN) or rl.is_key_down(rl.KEY_S) then
        cam_state.pitch = math.max(0.08, cam_state.pitch - turn * 0.7)
    end

    local wheel = rl.get_mouse_wheel_move()
    if wheel ~= 0 then
        cam_state.distance = math.max(4.8, math.min(16.0, cam_state.distance - wheel * 0.65))
    end
end

function scene.item_transform(item, time, is_hovered, music_playing)
    local bob = math.sin(time * 2.1 + item.bob_phase) * 0.12
    local x = item.position[1]
    local y = item.position[2] + bob
    local z = item.position[3]

    local scale = is_hovered and 1.09 or 1.0
    if item.pulse_with_music and music_playing then
        scale = scale * (1.0 + 0.05 * math.max(0, math.sin(time * 8.0)))
    end

    local angle = time * item.spin_speed
    local s = rl.matrix_scale(scale, scale, scale)
    local r = rl.matrix_rotate_y(angle)
    local t = rl.matrix_translate(x, y, z)

    -- In raymath, MatrixMultiply(left, right) applies left first, then right.
    return rl.matrix_multiply(rl.matrix_multiply(s, r), t)
end

function scene.pick(camera, asset_store, time, hovered_id, music_playing)
    local ray = rl.get_screen_to_world_ray(rl.get_mouse_position(), camera)
    local best_item = nil
    local best_dist = math.huge

    for _, item in ipairs(scene.items) do
        local entry = asset_store.models[item.id]
        if entry and entry.model and rl.is_model_valid(entry.model) then
            local transform = scene.item_transform(item, time, hovered_id == item.id, music_playing)

            for i = 1, entry.model.mesh_count do
                local mesh = rl.Mesh.read(entry.model.meshes, i)
                local hit = rl.get_ray_collision_mesh(ray, mesh, transform)
                if hit.hit and hit.distance < best_dist then
                    best_dist = hit.distance
                    best_item = item
                end
            end
        end
    end

    return best_item
end

function scene.draw(camera, asset_store, time, hovered_id, music_playing)
    local sh = asset_store.shader
    if sh then
        shader.set_frame_uniforms(sh, time, camera.position)
    end

    local u, v, du, dv = sprite.uv_rect(asset_store.sprite)
    local uv_rect = { u, v, du, dv }

    rl.begin_mode_3d(camera)

    rl.draw_plane(rl.Vector3.new(0, 0, 0), rl.Vector2.new(26, 20), COLOR_FLOOR)
    rl.draw_grid(20, 1.0)

    for _, item in ipairs(scene.items) do
        local is_hovered = (hovered_id == item.id)
        local base_pos = rl.Vector3.new(item.position[1], 0.0, item.position[3])
        local ped_color = is_hovered and COLOR_PEDESTAL_HOVER or COLOR_PEDESTAL

        rl.draw_cylinder(base_pos, 0.92, 1.04, 0.24, 24, ped_color)
        rl.draw_cylinder_wires(base_pos, 0.94, 1.06, 0.25, 24, COLOR_RING)

        local entry = asset_store.models[item.id]
        if entry and entry.model and rl.is_model_valid(entry.model) then
            if sh then
                shader.set_object_uniforms(sh, {
                    hover = is_hovered,
                    use_atlas = item.use_atlas,
                    uv_rect = item.use_atlas and uv_rect or nil,
                    shader_orb = item.shader_orb,
                })
            end

            entry.model.transform = scene.item_transform(item, time, is_hovered, music_playing)
            rl.draw_model(entry.model, ORIGIN, 1.0, item.tint)
        end
    end

    rl.end_mode_3d()
end

return scene
