local rl = require("raylib")
local ui = require("game.hud")
local examples = {}
local projects = {
    {
        title = "Glint",
        file = "glint/baursak.lua",
    },
    {
        title = "Typst  /  ПГУПС",
        file = "pgups/baursak.lua",
        cmd = "bk ci:docs",
        lines = {
            'task("ci:docs", function()',
            '    run("install")',
            '    run("docs:build")',
            "end)",
            "",
            'task("docs:build", function()',
            '    run("docs:api")',
            '    sh("mdbook build docs")',
            "end)",
        },
    },
    {
        title = "Catsmith",
        file = "assets/sprites",
        cmd = "bk run",
    },
    {
        title = "Contabo  /  VPS",
        file = "nikolay-server-stack/baursak.lua",
        cmd = "bk backup",
        lines = {
            "docker compose stop",
            "restic backup /data",
            "docker compose start",
            "",
            "restic forget --prune",
            "    --keep-daily 7",
            "    --keep-weekly 4",
            "    --keep-monthly 6",
        },
    },
}
local projectAt = { [0] = 1, 1, 2, 3, 3, 4 }
examples.last = #projectAt
for step = 0, examples.last do
    local project = projects[projectAt[step]]
    project.first = project.first or step
end

function examples.sameProject(a, b)
    return projectAt[a] == projectAt[b]
end

-- These two tasks are a proposal. Draw the command lines without invoking Glint.
local builds = {
    {
        name = "desktop",
        lines = {
            'task("desktop", function()',
            '    sh("cmake --preset default")',
            '    sh("cmake --build --preset default")',
            "end)",
        },
        label = "Десктоп",
        output = "Нативная сборка",
    },
    {
        name = "web",
        lines = {
            'task("web", function()',
            '    sh("emcmake cmake -G Ninja --preset emscripten")',
            '    sh("cmake --build --preset emscripten")',
            "end)",
        },
        label = "Браузер",
        output = "WebAssembly",
    },
}

-- Cubic with horizontal tangents at both ends. The two inputs meet before the
-- active target lights up, so each pass represents a single target toolchain.
local function path(x1, y1, x2, y2, tint, t)
    local x, y = x1, y1
    for i = 1, 36 do
        local k = i / 36
        local nx, ny = ui.mix(x1, x2, k), ui.mix(y1, y2, ui.ease(k))
        ui.line(x, y, nx, ny, tint, 3)
        x, y = nx, ny
    end
    if t >= 0 and t <= 1 then
        for i = 8, 0, -1 do
            local k = math.max(0, t - i * 0.016)
            ui.dot(ui.mix(x1, x2, k), ui.mix(y1, y2, ui.ease(k)), 7 - i * 0.7, i == 0 and ui.paper or tint)
        end
    end
end

local function output(u, i, y, active, pulse)
    local c = active and ui.ice or 0x526d8aff
    local x = 570
    ui.box(x, y - 33, 99, 65, c, 9)
    ui.box(x + 4, y - 29, 91, 57, ui.panelFill, 6)
    if i == 1 then
        ui.box(x + 45, y + 31, 9, 10, c)
        ui.box(x + 22, y + 40, 55, 4, c, 2)
        ui.text(u, ">_", x + 49, y - 20, 36, c, "mono", 0.5)
    else
        ui.line(x + 4, y - 16, x + 95, y - 16, c, 3)
        for j = 1, 3 do
            ui.dot(x + j * 10 + 3, y - 24, 2.5, c)
        end
        ui.text(u, ".wasm", x + 49, y - 10, 28, c, "mono", 0.5)
    end
    if active and pulse > 0 then
        ui.star(x + 96, y - 29, 18 * pulse, ui.gold)
    end
    ui.text(u, builds[i].label, 693, y - 39, 34, active and ui.paper or ui.blue, "display", 0, 246)
    ui.text(u, builds[i].output, 693, y + 5, 31, active and c or ui.blue, "body", 0, 246)
end

local function glint(u, step, age)
    local tick = age % 3.2
    ui.text(u, "В ПЛАНАХ", 921, 17, 24, ui.gold, "body", 1)
    ui.code(u, builds[step + 1].lines, 29, 89, 32, 46)
    ui.line(33, 290, 933, 290, 0x304564ff)
    for i, tint in ipairs({ 0x85bcffff, 0xff977aff }) do
        local y = i == 1 and 383 or 519
        path(133, y, 309, 451, tint, (tick - 0.35) / 0.88)
        local on = i == step + 1
        path(391, 451, 570, y, on and ui.ice or 0x354966ff, on and (tick - 1.35) / 0.95 or -1)
        local center = rl.Vector2.new(92, y)
        rl.draw_poly(center, 6, 55, 30, ui.color(tint))
        rl.draw_poly(center, 6, 50, 30, ui.color(ui.panelFill))
        ui.text(u, i == 1 and "C" or "C3", 92, y - 21, 40, tint, "display", 0.5, 73)
        output(u, i, y, on, math.max(0, 1 - math.abs(tick - 2.36) * 2.2))
    end
    local bounce = math.max(0, 1 - math.abs(tick - 1.28) * 3.7)
    local size = 111 + bounce * 15
    local frame = u.treeFrame or ui.tree_frame()
    ui.image(
        u.images.tree,
        350 - size / 2,
        451 - size / 2,
        size,
        size,
        frame.x + frame.h,
        frame.y,
        frame.h,
        frame.h
    )
    ui.text(u, "Baursak", 350, 522, 32, ui.gold, "display", 0.5)
end

local function shop(u, t, forged)
    local imgs = u.images
    local k = 3
    ui.image(imgs.background, 3, 62, k * 320, k * 180, 0, 0, 320, 180)
    ui.image(imgs["client-elf"], 153, 182 + 4 * math.sin(3 * t), 216, 324)
    ui.image(imgs["counter-table"], 3, 389, 729, 213)
    local sword = forged and "sword-forged" or "sword-heated"
    ui.image(imgs[sword], 260, 444, 288, 72)
    if not forged then
        for i = 1, 16 do
            local progress = (t * 0.7 + i * 0.37) % 1
            ui.dot(293 + i * 15 + 10 * math.sin(i + t * 2), 467 - progress * 75, 3 * (1 - progress), ui.gold)
        end
    end
end
function examples.prepare(s)
    local u, n = s.ui, s.step
    local i = projectAt[n]
    local example = projects[i]
    ui.panel(u, "sample", 966, 625, function(w, h)
        ui.window(u, i == 4 and "restic  /  backup" or example.file, w, h)
        if i == 1 then
            glint(u, n, s.age)
        elseif i == 3 then
            shop(u, s.time, n ~= example.first)
        else
            ui.code(u, example.lines, 37, 106, 38, 53)
        end
    end)
end

function examples.draw(s)
    local u, n = s.ui, s.step
    local i = projectAt[n]
    local p = projects[i]
    local f = s.sameExample and 1 or ui.ease(s.age * 1.65)
    rl.begin_mode_3d(u.view)
    local mx, my = ui.plane(
        u,
        u.panels.sample.texture,
        1024,
        451,
        -420 * (1 - f),
        901,
        583,
        0.19 + 0.035 * math.sin(s.time) + 1.15 * (1 - f),
        0.025
    )
    rl.end_mode_3d()
    for j, item in ipairs(projects) do
        local y = 201 + 100 * (j - 1)
        local on = ui.hit(u, "example" .. item.first, 67, y - 9, 467, 85)
        local c = on and ui.ice or j == i and ui.gold or ui.blue
        ui.text(u, ("0%d"):format(j), 74, y + 12, 27, c, "mono")
        ui.text(u, item.title, 140, y, 39, c, "display", 0, 390)
        if i == j then
            ui.line(76, y + 70, 500, y + 70, c)
        end
    end
    if i == 1 then
        for k, build in ipairs(builds) do
            local y = 618 + (k - 1) * 75
            local hover = ui.hit(u, "example" .. (k - 1), 74, y, 310, 63)
            local active = n == k - 1
            if active or hover then
                ui.box(74, y, 310, 63, hover and 0x23415aff or 0x122836ff, 12)
            end
            ui.text(u, ">", 92, y + 10, 35, active and ui.gold or ui.blue, "mono")
            ui.text(u, "bk " .. build.name, 131, y + 10, 35, (active or hover) and ui.ice or ui.blue, "mono")
        end
    else
        ui.text(u, p.cmd, 75, 653, 34, ui.ice, "mono", 0, 440)
    end
    if i == 3 then
        if mx and mx > 238 and mx < 570 and my > 420 and my < 540 then
            u.hot = "example" .. (n == p.first and p.first + 1 or p.first)
        end
        ui.text(u, n == p.first and "sword-heated.png" or "sword-forged.png", 75, 715, 29, ui.paper, "mono")
    end
end
return examples
