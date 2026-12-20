local rl = require("raylib")
local ui = require("game.hud")
local examples = {}
local projects = {
    {
        id = "glint",
        steps = 2,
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
        id = "catsmith",
        steps = 2,
        title = "Catsmith",
        file = "assets/sprites",
        cmd = "bk run",
    },
    {
        title = "Contabo  /  VPS",
        file = "restic  /  backup",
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

-- One shortcut per project, even when it spans several consecutive steps.
local project_at = {}
local next_step = 0
for _, project in ipairs(projects) do
    project.first = next_step
    for _ = 1, project.steps or 1 do
        project_at[next_step] = project
        next_step = next_step + 1
    end
end
examples.last = next_step - 1

function examples.same_project(a, b)
    return project_at[a] == project_at[b]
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

local function draw_output(hud, i, y, active, pulse)
    local color = active and ui.ice or 0x526d8aff
    local x = 570
    ui.box(x, y - 33, 99, 65, color, 9)
    ui.box(x + 4, y - 29, 91, 57, ui.panelFill, 6)
    if i == 1 then
        ui.box(x + 45, y + 31, 9, 10, color)
        ui.box(x + 22, y + 40, 55, 4, color, 2)
        ui.text(hud, ">_", x + 49, y - 20, 36, color, "mono", 0.5)
    else
        ui.line(x + 4, y - 16, x + 95, y - 16, color, 3)
        for j = 1, 3 do
            ui.dot(x + j * 10 + 3, y - 24, 2.5, color)
        end
        ui.text(hud, ".wasm", x + 49, y - 10, 28, color, "mono", 0.5)
    end
    if active and pulse > 0 then
        ui.star(x + 96, y - 29, 18 * pulse, ui.gold)
    end
    ui.text(hud, builds[i].label, 693, y - 39, 34, active and ui.paper or ui.blue, "display", 0, 246)
    ui.text(hud, builds[i].output, 693, y + 5, 31, active and color or ui.blue, "body", 0, 246)
end

local function glint(hud, step, age)
    local tick = age % 3.2
    ui.text(hud, "В ПЛАНАХ", 921, 17, 24, ui.gold, "body", 1)
    ui.code(hud, builds[step + 1].lines, 29, 89, 32, 46)
    ui.line(33, 290, 933, 290, 0x304564ff)
    for i, tint in ipairs({ 0x85bcffff, 0xff977aff }) do
        local y = i == 1 and 383 or 519
        path(133, y, 309, 451, tint, (tick - 0.35) / 0.88)
        local active = i == step + 1
        path(391, 451, 570, y, active and ui.ice or 0x354966ff, active and (tick - 1.35) / 0.95 or -1)
        local center = rl.Vector2.new(92, y)
        rl.draw_poly(center, 6, 55, 30, ui.color(tint))
        rl.draw_poly(center, 6, 50, 30, ui.color(ui.panelFill))
        ui.text(hud, i == 1 and "C" or "C3", 92, y - 21, 40, tint, "display", 0.5, 73)
        draw_output(hud, i, y, active, math.max(0, 1 - math.abs(tick - 2.36) * 2.2))
    end
    local bounce = math.max(0, 1 - math.abs(tick - 1.28) * 3.7)
    local size = 111 + bounce * 15
    ui.icon(hud, "baursak", 350 - size / 2, 451 - size / 2, size)
    ui.text(hud, "Baursak", 350, 522, 32, ui.gold, "display", 0.5)
end

local function shop(hud, time, forged)
    local images = hud.images
    local k = 3
    ui.image(images.background, 3, 62, k * 320, k * 180, 0, 0, 320, 180)
    ui.image(images["client-elf"], 153, 182 + 4 * math.sin(3 * time), 216, 324)
    ui.image(images["counter-table"], 3, 389, 729, 213)
    local sword = forged and "sword-forged" or "sword-heated"
    ui.image(images[sword], 260, 444, 288, 72)
    if not forged then
        for i = 1, 16 do
            local progress = (time * 0.7 + i * 0.37) % 1
            ui.dot(
                293 + i * 15 + 10 * math.sin(i + time * 2),
                467 - progress * 75,
                3 * (1 - progress),
                ui.gold
            )
        end
    end
end

function examples.prepare(state)
    local hud = state.ui
    local project = project_at[state.step]
    local offset = state.step - project.first
    ui.panel(hud, "sample", 966, 625, function(width, height)
        ui.window(hud, project.file, width, height)
        if project.id == "glint" then
            glint(hud, offset, state.age)
        elseif project.id == "catsmith" then
            shop(hud, state.time, offset == 1)
        else
            ui.code(hud, project.lines, 37, 106, 38, 53)
        end
    end)
end

local function draw_menu(hud, selected)
    for index, project in ipairs(projects) do
        local y = 201 + 100 * (index - 1)
        local hovered = ui.hit(hud, "example" .. project.first, 67, y - 9, 467, 85)
        local color = hovered and ui.ice or project == selected and ui.gold or ui.blue
        ui.text(hud, ("0%d"):format(index), 74, y + 12, 27, color, "mono")
        ui.text(hud, project.title, 140, y, 39, color, "display", 0, 390)
        if project == selected then
            ui.line(76, y + 70, 500, y + 70, color)
        end
    end
end

local function draw_targets(hud, project, step)
    for index, build in ipairs(builds) do
        local y = 618 + (index - 1) * 75
        local target = project.first + index - 1
        local hovered = ui.hit(hud, "example" .. target, 74, y, 310, 63)
        local active = step == target
        if active or hovered then
            ui.box(74, y, 310, 63, hovered and 0x23415aff or 0x122836ff, 12)
        end
        local color = (active or hovered) and ui.ice or ui.blue
        ui.text(hud, ">", 92, y + 10, 35, active and ui.gold or ui.blue, "mono")
        ui.text(hud, "bk " .. build.name, 131, y + 10, 35, color, "mono")
    end
end

function examples.draw(state)
    local hud = state.ui
    local project = project_at[state.step]
    local remaining = state.sameExample and 0 or 1 - ui.ease(state.age * 1.65)
    local yaw = 0.19 + 0.035 * math.sin(state.time) + 1.15 * remaining
    rl.begin_mode_3d(hud.view)
    local x, y = ui.plane(hud, hud.panels.sample.texture, 1024, 451, -420 * remaining, 901, 583, yaw, 0.025)
    rl.end_mode_3d()

    draw_menu(hud, project)
    if project.id == "glint" then
        draw_targets(hud, project, state.step)
    else
        ui.text(hud, project.cmd, 75, 653, 34, ui.ice, "mono", 0, 440)
    end
    if project.id == "catsmith" then
        local heated = state.step == project.first
        if x and x > 238 and x < 570 and y > 420 and y < 540 then
            hud.hot = "example" .. (heated and project.first + 1 or project.first)
        end
        local filename = heated and "sword-heated.png" or "sword-forged.png"
        ui.text(hud, filename, 75, 715, 29, ui.paper, "mono")
    end
end

return examples
