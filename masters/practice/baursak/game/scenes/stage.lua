local rl = require("raylib")

local camera = require("game.camera")
local ui = require("game.hud")
local shader = require("game.shader")
local sprite = require("game.sprite")
local resonance = require("game.resonance")

local scene = {}

local ORIGIN = rl.Vector3.new(0, 0, 0)

scene.items = {
    {
        id = "totem",
        app_kind = "blender",
        app_label = "Blender",
        source = "assets/models/scene.blend",
        position = { -3.9, 1.35, 0.0 },
        spin_speed = 0.55,
        bob_phase = 0.0,
        use_atlas = false,
        shader_orb = false,
        tint = rl.WHITE,
    },
    {
        id = "sprite_cube",
        app_kind = "aseprite",
        app_label = "Aseprite",
        source = "assets/sprites/mascot.aseprite",
        position = { -1.3, 1.35, 0.0 },
        spin_speed = 0.45,
        bob_phase = 1.4,
        use_atlas = true,
        shader_orb = false,
        tint = rl.WHITE,
    },
    {
        id = "speaker",
        app_kind = "famistudio",
        app_label = "FamiStudio",
        source = "assets/audio/demo.fms",
        position = { 1.3, 1.35, 0.0 },
        spin_speed = 0.35,
        bob_phase = 2.8,
        use_atlas = false,
        shader_orb = false,
        speaker = true,
        tint = rl.WHITE,
    },
    {
        id = "shader_orb",
        app_kind = "shader",
        app_label = "GLSL",
        source = "assets/shaders/common.glsl",
        position = { 3.9, 1.35, 0.0 },
        spin_speed = 0.65,
        bob_phase = 4.2,
        use_atlas = false,
        shader_orb = true,
        tint = rl.WHITE,
    },
}

function scene.item_transform(item, time, is_hovered)
    local bob = math.sin(time * 2.1 + item.bob_phase) * 0.12
    local x = item.position[1]
    local y = item.position[2] + bob
    local z = item.position[3]

    local scale = is_hovered and 1.09 or 1.0
    local angle = time * item.spin_speed
    if item.speaker then
        angle = 0.53 * math.sin(angle * 2) - 0.15
    elseif item.use_atlas then
        angle = -0.7 + 0.24 * math.cos(angle * 2)
    end
    local s = rl.matrix_scale(scale, scale, scale)
    local r = rl.matrix_rotate_y(angle)
    local t = rl.matrix_translate(x, y, z)

    -- In raymath, MatrixMultiply(left, right) applies left first, then right.
    return rl.matrix_multiply(rl.matrix_multiply(s, r), t)
end

function scene.pick(camera, asset_store, time, hovered_id, mouse)
    local ray = rl.get_screen_to_world_ray_ex(mouse, camera, 1600, 900)
    local best_item = nil
    local best_dist = math.huge

    for _, item in ipairs(scene.items) do
        local entry = asset_store.models[item.id]
        if entry and entry.model and rl.is_model_valid(entry.model) then
            local transform = scene.item_transform(item, time, hovered_id == item.id)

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

local function draw_model(state, item, transform, hover, lit)
    local store = state.assets
    local entry = store.models[item.id]
    if lit then
        local bass, mid = 0, 0
        if item.speaker then
            bass, mid = resonance.levels(store.audio)
        end
        shader.set_vec3(
            store.shader,
            store.shader.locs.prop,
            item.speaker and 1 or item.id == "totem" and -1 or 0,
            bass,
            mid
        )
        shader.set_object_uniforms(store.shader, {
            hover = hover,
            use_atlas = item.use_atlas,
            uv_rect = item.use_atlas and { sprite.uv_rect(store.sprite) },
            shader_orb = item.shader_orb,
        })
    end
    entry.model.transform = transform
    rl.draw_model(entry.model, ORIGIN, 1, item.tint)
end

-- The signal pauses at the hub until the export finishes.
local function draw_transfer(x, time, flow)
    local source = rl.Vector3.new(x, 1.35, 0)
    local hub = rl.Vector3.new(0, 2.77, -1.2)
    local progress = math.min(flow.mode == "start" and 0.5 or 1, flow.age / 3.4)
    local axis = rl.Vector3.new(1, 0, 0)
    for i = 0, 3 do
        local y = 0.28 + ((time * 0.52 + i * 0.25) % 1) * 2.1
        rl.draw_circle_3d(rl.Vector3.new(x, y, 0), 1.08, axis, 90, ui.color(0x73faff9a))
    end
    for i = 0, 28 do
        local phase = math.max(0, progress - i * 0.006)
        local distance = math.sin(math.pi * phase)
        local point = rl.vector3_lerp(source, hub, distance)
        point.y = point.y + math.sin(2 * math.pi * distance) * 0.46
        point.z = point.z + math.sin(2 * math.pi * phase) * 1.5
        rl.draw_sphere_ex(point, 0.11 * (1 - i / 30), 6, 8, ui.color(i < 3 and ui.paper or ui.gold))
    end
    rl.draw_sphere_wires(hub, 0.27 + 0.06 * math.sin(time * 9), 8, 12, ui.color(ui.ice))
end

local function draw_platform(x, highlighted)
    local center = rl.Vector3.new(x, 0, 0)
    local rim = rl.Vector3.new(x, 0.17, 0)
    local color = highlighted and ui.gold or ui.ice
    rl.draw_cylinder(center, 0.96, 0.85, 0.16, 48, ui.color(0x162848ff))
    rl.draw_circle_3d(rim, 0.91, rl.Vector3.new(1, 0, 0), 90, ui.color(color))
end

local function draw_item(state, item)
    local flow = state.flow
    local highlighted = state.hovered == item
    local x = item.position[1]
    if flow and flow.kind == item.app_kind and flow.mode ~= "error" and flow.mode ~= "cached" then
        local waiting = flow.mode == "start"
        if waiting or flow.age < 4.2 then
            draw_transfer(x, state.time, flow)
            highlighted = highlighted or (not waiting and flow.age >= 3.3)
        end
    end
    draw_platform(x, highlighted)
    local transform = scene.item_transform(item, state.time, highlighted)
    draw_model(state, item, transform, highlighted, true)
end

function scene.draw(state)
    local view = state.ui.view
    shader.set_frame_uniforms(state.assets.shader, state.time, view.position)
    rl.begin_mode_3d(view)
    for _, item in ipairs(scene.items) do
        draw_item(state, item)
    end
    rl.end_mode_3d()

    for _, item in ipairs(scene.items) do
        local x, y = camera.project(view, rl.Vector3.new(item.position[1], -0.36, 0))
        if x and y > 155 and y < 685 then
            local color = state.hovered == item and ui.gold or ui.paper
            ui.text(state.ui, item.app_label, x, y, 28, color, "mono", 0.5)
        end
    end
end

local function mascot(s)
    local sp = s.assets.sprite
    local f = sprite.current_frame(sp)
    if not f then
        return
    end
    local position = ui.world(800, 493 + 9 * math.sin(s.time * 2), 0)
    local mx, my, k = camera.project(s.ui.view, position)
    if mx then
        local r = k * 105
        ui.hit(s.ui, "mascot", mx - r, my - r, 2 * r, 2 * r)
    end
    if s.ui.alphaCutout then
        rl.begin_shader_mode(s.ui.cutout)
    end
    rl.draw_billboard_rec(
        s.ui.view,
        sp.texture,
        rl.Rectangle.new(f.x, f.y, f.w, f.h),
        position,
        rl.Vector2.new(2.42, 2.42),
        rl.WHITE
    )
    if s.ui.alphaCutout then
        rl.end_shader_mode()
    end
end

local orbits = {
    totem = { x = 248, y = 445, scale = 1.34 },
    sprite_cube = { x = 1340, y = 422, scale = 1.24 },
    speaker = { x = 421, y = 646, scale = 0.86 },
    shader_orb = { x = 1170, y = 641, scale = 0.88 },
}

local function orbit_transform(item, index, time, reveal)
    local orbit = orbits[item.id]
    local scale = orbit.scale * reveal
    local x = orbit.x + 13 * math.cos(time * 0.55 + index)
    local y = orbit.y + 18 * math.sin(time + index)
    local position = ui.world(x, y)
    local yaw = time * 0.55 + index
    if item.use_atlas then
        yaw = 0.41 + 0.2 * math.sin(time * 0.75)
    elseif item.speaker then
        yaw = 0.5 * math.sin(time)
    end
    local tilt = 0.18 * math.sin(time * 0.6 + index)
    local rotation = rl.matrix_multiply(rl.matrix_rotate_y(yaw), rl.matrix_rotate_z(tilt))
    local model = rl.matrix_multiply(rl.matrix_scale(scale, scale, scale), rotation)
    return rl.matrix_multiply(model, rl.matrix_translate(position.x, position.y, position.z))
end

function scene.intro(state)
    local hud, time, step = state.ui, state.time, state.step
    local closing = state.page == 7
    if step == 0 and not closing then
        return
    end
    local lit = step >= 4 or closing
    local fade = closing and 1 or ui.ease(state.age / 1.5)
    if lit then
        ui.sky(hud, time, fade, 0.19, 0.5)
    else
        for i = 1, 90 do
            local x = (i * 787 + time * 6) % 1600
            local y = (i * i * 197) % 900
            ui.dot(x, y, 1 + math.sin(time + i), 0x92acdf90)
        end
    end
    if step >= 2 or closing then
        resonance.draw(state)
    end
    rl.begin_mode_3d(hud.view)
    if step >= 3 or closing then
        if lit then
            shader.set_frame_uniforms(state.assets.shader, time, hud.view.position)
        end
        local reveal = step == 3 and ui.ease(state.age * 1.6) or 1
        for index, item in ipairs(scene.items) do
            local transform = orbit_transform(item, index, time, reveal)
            draw_model(state, item, transform, false, lit)
        end
    end
    mascot(state)
    rl.end_mode_3d()
    if closing then
        ui.text(hud, "Спасибо за внимание!", 800, 91, 77, ui.paper, "display", 0.5, 875)
        ui.text(hud, "Ответы на вопросы", 800, 194, 50, ui.paper, "body", 0.5)
    else
        ui.text(hud, "Baursak", 800, 52, 134, ui.paper, "display", 0.5)
        ui.text(hud, "+  Asset Pipeline", 800, 196, 48, ui.gold, "display", 0.5)
    end
end

return scene
