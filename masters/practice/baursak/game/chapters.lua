local rl = require("raylib")
local ui = require("game.hud")
local camera = require("game.camera")
local shader = require("game.shader")
local kitchen = require("game.kitchen")
local chapters = {}
local gold, ice, white, blue = ui.gold, ui.ice, ui.paper, ui.blue
local members = { "bachelors/thesis", "masters/practice", "masters/term-1/foreign-language" }
local tree = {
    { 1, "assets" },
    { 3, "mascot.aseprite" },
    { 4, "demo.fms" },
    { 5, "scene.blend" },
    { 1, "baursak" },
    { 2, "baursak.lua" },
    { 6, "report.typ" },
}
local single = {
    'task("report", {',
    '    tools = { "typst" },',
    "    cache = {",
    '        inputs = { "report.typ" },',
    '        outputs = { "report.pdf" },',
    "    },",
    '    run = "typst compile report.typ report.pdf",',
    "})",
}
local workspace = {
    "return {",
    "    members = {",
    '        "bachelors/*",',
    '        "masters/*",',
    '        "masters/term-*/*",',
    "    },",
    "}",
}
local diamond = {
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
local ports = {
    { "sh", '"cargo build"', "Процесс", "cargo build" },
    { "run", '"assets"', "Задача", "assets" },
    { "require", '"raylib"', "Модуль", "luaopen_raylib" },
}
-- Asset Pipeline pads the strip to a square atlas. Use its source frame, not texture.width.
local function icon(u, index, x, y, size)
    u.treeFrame = u.treeFrame or ui.tree_frame()
    local frame = u.treeFrame
    local stride = frame.h
    ui.image(u.images.tree, x, y, size, size, frame.x + (index - 1) * stride, frame.y, stride, stride)
end

local function tree_texture(s)
    local u = s.ui
    return ui.panel(u, "tree", 510, 562, function(w, h)
        ui.window(u, "PRACTICE", w, h)
        ui.line(59, 154, 59, 321, 0x354763ff)
        for i, row in ipairs(tree) do
            local x = (i >= 2 and i <= 4) and 86 or 41
            local y = 90 + 64 * (i - 1)
            if i == 6 then
                ui.box(3, y - 10, w - 6, 58, u.previousHot == "file" and 0x385c72ff or 0x253d58ff)
                ui.box(3, y - 10, 6, 58, gold)
            end
            icon(u, row[1], x, y - 2, 42)
            ui.text(u, row[2], x + 59, y, 35, i == 6 and gold or white, "mono")
        end
    end)
end

local function editor(u, id, title, lines, size, gap)
    return ui.panel(u, id, 1000, 594, function(w, h)
        ui.window(u, title, w, h)
        ui.code(u, lines, 34, 93, size, gap)
    end)
end

function chapters.prepare(s)
    local u, n = s.ui, s.step
    if s.page == 2 then
        local split = n == 2
        if not split then
            tree_texture(s)
        else
            for i, path in ipairs(members) do
                ui.panel(u, "layer" .. i, 635, 193, function(w, h)
                    ui.window(u, path, w, h)
                    icon(u, 2, 59, 97, 54)
                    ui.text(u, "baursak.lua", 138, 95, 46, gold, "mono")
                end)
            end
        end
        if n > 0 then
            editor(
                u,
                "workspace",
                split and "baursak/workspace.lua" or "baursak.lua",
                split and workspace or single,
                split and 42 or 31,
                split and 62 or 55
            )
        end
    elseif s.page == 3 then
        editor(u, "graph", "baursak.lua", diamond, 33, 40)
    elseif s.page == 4 then
        local port = ports[n + 1]
        local pc = math.floor((s.age % 5.4) / 0.56) + 1
        ui.panel(u, "vm", 656, 471, function(w, h)
            ui.window(u, "Lua 5.5", w, h)
            ui.text(u, port[1] .. "(" .. port[2] .. ")", 41, 96, 39, gold, "mono")
            ui.line(39, 171, 615, 171, 0x395577ff)
            local ops = {
                'GETTABUP   R0  _ENV  "' .. port[1] .. '"',
                "LOADK      R1  " .. port[2],
                "CALL       R0  2  1",
                "RETURN0",
            }
            for i, op in ipairs(ops) do
                local y = 204 + (i - 1) * 60
                local on = i == math.min(pc, 3) and pc < 9 or i == 4 and pc >= 9
                if on then
                    ui.box(14, y - 6, 628, 51, 0x215150ff, 8)
                end
                ui.text(u, "0" .. i, 34, y, 30, on and ice or blue, "mono")
                ui.text(u, op, 110, y, 30, on and ice or white, "mono")
            end
        end)
    end
end

local function workspace_scene(s)
    local u, n = s.ui, s.step
    local f = ui.ease(s.age * 1.8)
    local wobble = 0.025 * math.sin(s.time * 0.91)
    rl.begin_mode_3d(u.view)
    if n == 2 then
        for i = 1, 3 do
            local j = i - 2
            ui.plane(
                u,
                u.panels["layer" .. i].texture,
                345 + j * 22 * f,
                461 + j * 204 * f,
                j * 46 * f,
                562,
                171,
                0.32 * f + wobble,
                0.2 * f
            )
        end
    else
        local k = n == 0 and 0 or f
        local mx, my = ui.plane(u, u.panels.tree.texture, 800 - 465 * k, 450, 0, 510, 562, -0.16 * k, 0)
        if mx and my >= 400 and my < 458 then
            u.hot = "file"
        end
    end
    if n > 0 then
        local k = n == 1 and f or 1
        ui.plane(
            u,
            u.panels.workspace.texture,
            1090,
            448,
            -740 * (1 - k),
            900,
            535,
            0.14 + wobble + 1.3 * (1 - k),
            -0.03
        )
    end
    rl.end_mode_3d()
    if n == 2 then
        ui.text(u, "bk //masters/practice:report", 1090, 759, 33, ice, "mono", 0.5)
    end
end

local nodes = {
    { "init", 800, 218, -32, 1 },
    { "atlas", 413, 441, 18, 3 },
    { "audio", 1187, 441, 18, 6 },
    { "demo", 800, 673, 74, 9 },
}
local edges = { { 1, 2 }, { 1, 3 }, { 2, 4 }, { 3, 4 } }
local function graph(s)
    local u, n = s.ui, s.step
    local f = n == 0 and 0 or n == 1 and ui.ease(s.age * 0.87) or 1
    local clock = n >= 2 and s.age or -1
    local positions = {}
    shader.set_frame_uniforms(s.assets.shader, s.time, u.view.position)
    rl.begin_mode_3d(u.view)
    if f < 1 then
        ui.plane(u, u.panels.graph.texture, 800 - 770 * f, 467, -950 * f, 1060, 629, 0.1 + 1.42 * f, 0.02)
    end
    if f > 0 then
        for i, node in ipairs(nodes) do
            local x = ui.mix(585, node[2], f)
            local y = ui.mix(245 + (node[5] - 1) * 41, node[3], f)
            local z = (node[4] + 25 * math.sin(s.time + i)) * f
            local start = ({ 0, 1.05, 1.05, 2.1 })[i]
            local cached = n == 3 and i == 3
            local done = clock >= start + (cached and 0 or 0.81)
            local busy = not cached and clock >= start and not done
            local c = busy and gold or done and (cached and ui.coral or ice) or blue
            local label = busy and "сборка" or done and (cached and "кеш" or "готово") or ""
            local cook = (cached or n == 1) and 1 or ui.ease((clock - start) / 0.81)
            positions[i] = { c = c, label = label, point = ui.world(x, y, z), start = start, cook = cook }
        end
        for _, e in ipairs(edges) do
            local a, b = positions[e[1]], positions[e[2]]
            local on = clock >= b.start - 0.35
            rl.draw_cylinder_ex(a.point, b.point, 0.019, 0.019, 8, ui.color(on and ice or 0x5c7696ff))
            local p = on and math.min(1, (clock - b.start + 0.35) / 0.35) or (s.time * 0.48) % 1
            rl.draw_sphere_ex(rl.vector3_lerp(a.point, b.point, p), 0.072, 8, 12, ui.color(gold))
        end
        for i, p in ipairs(positions) do
            kitchen.task(s, p, i, f)
        end
    end
    rl.end_mode_3d()
    for i, p in ipairs(positions) do
        local x, y, k = camera.project(u.view, p.point)
        if x and y > 140 and y < 790 then
            local offset = math.min(260, 94 * k + 12) * f
            local left = (i == 2 and x > 330) or x > 1270
            local tx = x + (left and -offset or offset)
            ui.text(u, nodes[i][1], tx, y - 20, 42, p.c, "mono", left and 1 or 0)
            ui.text(u, p.label, tx, y + 28, 29, p.c, "body", left and 1 or 0)
        end
    end
    if n >= 2 then
        ui.text(u, n == 2 and "bk demo" or "mascot.aseprite   →   bk demo", 800, 795, 31, gold, "mono", 0.5)
    end
end

local function vm(s)
    local u = s.ui
    local tick = s.age % 5.4
    local index = s.step + 1
    rl.begin_mode_3d(u.view)
    ui.plane(u, u.panels.vm.texture, 392, 450, 0, 639, 459, -0.16, 0.02)
    shader.set_frame_uniforms(s.assets.shader, s.time, u.view.position)
    local center = ui.world(911, 460, -50)
    local junction = ui.world(911, 460, -230)
    for i = 1, 3 do
        local active = i == index
        local dest = ui.world(1218, 217 + (i - 1) * 226, 0)
        local c = active and ice or 0x45607fff
        rl.draw_cylinder_ex(junction, dest, 0.018, 0.018, 8, ui.color(c))
        if active and tick >= 2 and tick < 3.65 then
            local t = ui.ease((tick - 2) / 0.825)
            if tick > 2.825 then
                t = ui.ease((3.65 - tick) / 0.825)
            end
            rl.draw_sphere_ex(rl.vector3_lerp(junction, dest, t), 0.095, 10, 16, ui.color(gold))
        end
    end
    local start = ui.world(687, 450, 0)
    rl.draw_cylinder_ex(start, junction, 0.026, 0.026, 8, ui.color(ice))
    if tick >= 1.12 and tick < 4.48 then
        local t = ui.ease((tick - 1.12) / 0.88) * ui.ease((4.48 - tick) / 0.83)
        rl.draw_sphere_ex(rl.vector3_lerp(start, junction, t), 0.092, 10, 16, ui.color(gold))
    end
    kitchen.pan(s, center, tick, index)
    rl.end_mode_3d()
    local x, y, k = camera.project(u.view, center)
    if x and y > 155 and y < 835 then
        ui.text(u, "Rust", x, math.max(144, y - 278 * k), 41, gold, "display", 0.5)
    end
    for i, port in ipairs(ports) do
        local px, py = camera.project(u.view, ui.world(1218, 217 + (i - 1) * 226, 0))
        if px and py > 150 and py < 810 then
            local left = px > 1320
            local tx = px + (left and -42 or 42)
            local on = ui.hit(u, "port" .. i, px - (left and 335 or 36), py - 60, 372, 124) or i == index
            ui.dot(px, py, 11, on and ice or blue)
            ui.ring(px, py, 21, on and ice or blue)
            ui.text(u, port[3], tx, py - 48, 32, on and ice or blue, "display", left and 1 or 0)
            ui.text(u, port[4], tx, py + 7, 27, on and white or blue, "mono", left and 1 or 0)
        end
    end
end

function chapters.draw(s)
    if s.page == 2 then
        workspace_scene(s)
    elseif s.page == 3 then
        graph(s)
    elseif s.page == 4 then
        vm(s)
    end
end
return chapters
