local rl = require("raylib")

local shader = require("game.shader")
local sprite = require("game.sprite")
local resonance = require("game.resonance")

local scene = {}

local ORIGIN = rl.Vector3.new(0, 0, 0)
local camera = require("game.camera")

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

local ui = require("game.hud")
local function draw_model(s, item, transform, hover, lit)
    local store = s.assets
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

function scene.draw(s)
    local u = s.ui
    local view = u.view
    shader.set_frame_uniforms(s.assets.shader, s.time, view.position)
    rl.begin_mode_3d(view)
    local f = s.flow
    for _, item in ipairs(scene.items) do
        local active = f and f.kind == item.app_kind and f.mode ~= "error" and f.mode ~= "cached"
        local hover = s.hovered == item or (active and f.age >= 3.3 and f.age < 4.2 and f.mode ~= "start")
        if active and (f.age < 4.2 or f.mode == "start") then
            local x = item.position[1]
            local start = rl.Vector3.new(x, 1.35, 0)
            local hub = rl.Vector3.new(0, 2.77, -1.2)
            local progress = math.min(f.mode == "start" and 0.5 or 1, f.age / 3.4)
            local axis = rl.Vector3.new(1, 0, 0)
            for i = 0, 3 do
                local y = 0.28 + ((s.time * 0.52 + i * 0.25) % 1) * 2.1
                rl.draw_circle_3d(rl.Vector3.new(x, y, 0), 1.08, axis, 90, ui.color(0x73faff9a))
            end
            for i = 0, 28 do
                local k = math.max(0, progress - i * 0.006)
                local t = math.sin(math.pi * k)
                local point = rl.vector3_lerp(start, hub, t)
                point.y = point.y + math.sin(2 * math.pi * t) * 0.46
                point.z = point.z + math.sin(2 * math.pi * k) * 1.5
                rl.draw_sphere_ex(point, 0.11 * (1 - i / 30), 6, 8, ui.color(i < 3 and ui.paper or ui.gold))
            end
            rl.draw_sphere_wires(hub, 0.27 + 0.06 * math.sin(s.time * 9), 8, 12, ui.color(ui.ice))
        end
        local center = rl.Vector3.new(item.position[1], 0, 0)
        rl.draw_cylinder(center, 0.96, 0.85, 0.16, 48, ui.color(0x162848ff))
        rl.draw_circle_3d(
            rl.Vector3.new(center.x, 0.17, 0),
            0.91,
            rl.Vector3.new(1, 0, 0),
            90,
            ui.color(hover and ui.gold or ui.ice)
        )
        draw_model(s, item, scene.item_transform(item, s.time, hover), hover, true)
    end
    rl.end_mode_3d()
    for _, item in ipairs(scene.items) do
        local x, y = camera.project(view, rl.Vector3.new(item.position[1], -0.36, 0))
        if x and y > 155 and y < 685 then
            ui.text(u, item.app_label, x, y, 28, s.hovered == item and ui.gold or ui.paper, "mono", 0.5)
        end
    end
end

local function mascot(s)
    local sp = s.assets.sprite
    local f = sprite.current_frame(sp)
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

local orbits = { { 248, 445, 1.34 }, { 1340, 422, 1.24 }, { 421, 646, 0.86 }, { 1170, 641, 0.88 } }
function scene.intro(s)
    local u, t, n = s.ui, s.time, s.step
    local closing = s.page == 7
    if n == 0 and not closing then
        return
    end
    local lit = n >= 4 or closing
    local fade = closing and 1 or ui.ease(s.age / 1.5)
    if lit then
        ui.sky(u, t, fade, 0.19, 0.5)
    else
        for i = 1, 90 do
            local x = (i * 787 + t * 6) % 1600
            local y = (i * i * 197) % 900
            ui.dot(x, y, 1 + math.sin(t + i), 0x92acdf90)
        end
    end
    if n >= 2 or closing then
        resonance.draw(s)
    end
    rl.begin_mode_3d(u.view)
    if n >= 3 or closing then
        if lit then
            shader.set_frame_uniforms(s.assets.shader, t, u.view.position)
        end
        for i, item in ipairs(scene.items) do
            local o = orbits[i]
            local k = o[3] * (n == 3 and ui.ease(s.age * 1.6) or 1)
            local p = ui.world(o[1] + 13 * math.cos(t * 0.55 + i), o[2] + 18 * math.sin(t + i))
            local yaw = t * 0.55 + i
            if item.use_atlas then
                yaw = 0.41 + 0.2 * math.sin(t * 0.75)
            elseif item.speaker then
                yaw = 0.5 * math.sin(t)
            end
            local rot =
                rl.matrix_multiply(rl.matrix_rotate_y(yaw), rl.matrix_rotate_z(0.18 * math.sin(t * 0.6 + i)))
            local m = rl.matrix_multiply(rl.matrix_scale(k, k, k), rot)
            draw_model(s, item, rl.matrix_multiply(m, rl.matrix_translate(p.x, p.y, p.z)), false, lit)
        end
    end
    mascot(s)
    rl.end_mode_3d()
    if closing then
        ui.text(u, "Спасибо за внимание!", 800, 91, 77, ui.paper, "display", 0.5, 875)
        ui.text(u, "Ответы на вопросы", 800, 194, 50, ui.paper, "body", 0.5)
    else
        ui.text(u, "Baursak", 800, 52, 134, ui.paper, "display", 0.5)
        ui.text(u, "+  Asset Pipeline", 800, 196, 48, ui.gold, "display", 0.5)
    end
end
return scene
