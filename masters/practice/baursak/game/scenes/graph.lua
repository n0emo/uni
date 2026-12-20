local rl = require("raylib")
local camera = require("game.camera")
local kitchen = require("game.kitchen")
local shader = require("game.shader")
local ui = require("game.hud")

local graph = {}
local CODE, EXPAND, BUILD, REBUILD = 0, 1, 2, 3
local BUILD_TIME = 0.81
local SIGNAL_TIME = 0.35

local taskfile = {
    'task("init", init)',
    "",
    'task("atlas", { depends = { "init" },',
    "    cache = atlas_cache, run = pack })",
    "",
    'task("audio", { depends = { "init" },',
    "    cache = audio_cache, run = export })",
    "",
    'task("demo", {',
    '    depends = { "atlas", "audio" },',
    "    run = start,",
    "})",
}

-- Tasks emerge from their source lines. Start times are seconds into the build.
local tasks = {
    { name = "init", line = 1, x = 800, y = 218, z = -32, start = 0 },
    { name = "atlas", line = 3, x = 413, y = 441, z = 18, start = 1.05 },
    { name = "audio", line = 6, x = 1187, y = 441, z = 18, start = 1.05 },
    { name = "demo", line = 9, x = 800, y = 673, z = 74, start = 2.1 },
}
local edges = { { "init", "atlas" }, { "init", "audio" }, { "atlas", "demo" }, { "audio", "demo" } }

function graph.prepare(state)
    ui.editor(state.ui, "graph", "baursak.lua", taskfile, 33, 40)
end

local function expansion(state)
    if state.step == CODE then
        return 0
    elseif state.step == EXPAND then
        return ui.ease(state.age * 0.87)
    end
    return 1
end

local function task_status(task, step, elapsed)
    -- Only the sprite changed on the second run, so audio stays cooked.
    local cached = step == REBUILD and task.name == "audio"
    if elapsed < task.start then
        local cooked = cached or step == EXPAND
        return ui.blue, "", cooked and 1 or 0
    elseif cached then
        return ui.coral, "кеш", 1
    elseif elapsed < task.start + BUILD_TIME then
        return ui.gold, "сборка", ui.ease((elapsed - task.start) / BUILD_TIME)
    end
    return ui.ice, "готово", 1
end

local function layout(state, progress, elapsed)
    local nodes = {}
    for index, task in ipairs(tasks) do
        local x = ui.mix(585, task.x, progress)
        local y = ui.mix(245 + (task.line - 1) * 41, task.y, progress)
        local z = (task.z + 25 * math.sin(state.time + index)) * progress
        local color, label, cooked = task_status(task, state.step, elapsed)
        nodes[task.name] = {
            point = ui.world(x, y, z),
            start = task.start,
            color = color,
            label = label,
            cook = cooked,
        }
    end
    return nodes
end

local function draw_edge(source, target, elapsed, time)
    local departure = target.start - SIGNAL_TIME
    local active = elapsed >= departure
    local color = active and ui.ice or 0x5c7696ff
    rl.draw_cylinder_ex(source.point, target.point, 0.019, 0.019, 8, ui.color(color))

    local progress = active and math.min(1, (elapsed - departure) / SIGNAL_TIME) or (time * 0.48) % 1
    local signal = rl.vector3_lerp(source.point, target.point, progress)
    rl.draw_sphere_ex(signal, 0.072, 8, 12, ui.color(ui.gold))
end

local function draw_label(hud, name, node, progress)
    local x, y, scale = camera.project(hud.view, node.point)
    if not x or y <= 140 or y >= 790 then
        return
    end
    local offset = math.min(260, 94 * scale + 12) * progress
    local left = (name == "atlas" and x > 330) or x > 1270
    local label_x = x + (left and -offset or offset)
    local anchor = left and 1 or 0
    ui.text(hud, name, label_x, y - 20, 42, node.color, "mono", anchor)
    ui.text(hud, node.label, label_x, y + 28, 29, node.color, "body", anchor)
end

function graph.draw(state)
    local hud = state.ui
    local progress = expansion(state)
    local elapsed = state.step >= BUILD and state.age or -1
    shader.set_frame_uniforms(state.assets.shader, state.time, hud.view.position)
    rl.begin_mode_3d(hud.view)
    if progress < 1 then
        local x = 800 - 770 * progress
        local yaw = 0.1 + 1.42 * progress
        ui.plane(hud, hud.panels.graph.texture, x, 467, -950 * progress, 1060, 629, yaw, 0.02)
    end
    if progress == 0 then
        rl.end_mode_3d()
        return
    end

    local nodes = layout(state, progress, elapsed)
    for _, edge in ipairs(edges) do
        draw_edge(nodes[edge[1]], nodes[edge[2]], elapsed, state.time)
    end
    for index, task in ipairs(tasks) do
        kitchen.task(state, nodes[task.name], index, progress)
    end
    rl.end_mode_3d()

    for _, task in ipairs(tasks) do
        draw_label(hud, task.name, nodes[task.name], progress)
    end
    if state.step >= BUILD then
        local command = state.step == BUILD and "bk demo" or "mascot.aseprite   →   bk demo"
        ui.text(hud, command, 800, 795, 31, ui.gold, "mono", 0.5)
    end
end

return graph
