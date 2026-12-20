local rl = require("raylib")
local ui = require("game.hud")

local workspace = {}
local TREE, EDITOR, SPLIT = 0, 1, 2
local ROW_TOP, ROW_HEIGHT = 90, 64
local TASKFILE = "baursak.lua"
local members = { "bachelors/thesis", "masters/practice", "masters/term-1/foreign-language" }
local tree = {
    { icon = "folder", name = "assets" },
    { icon = "aseprite", name = "mascot.aseprite", nested = true },
    { icon = "famistudio", name = "demo.fms", nested = true },
    { icon = "blender", name = "scene.blend", nested = true },
    { icon = "folder", name = "baursak" },
    { icon = "baursak", name = TASKFILE },
    { icon = "typst", name = "report.typ" },
}
local report_task = {
    'task("report", {',
    '    tools = { "typst" },',
    "    cache = {",
    '        inputs = { "report.typ" },',
    '        outputs = { "report.pdf" },',
    "    },",
    '    run = "typst compile report.typ report.pdf",',
    "})",
}
local workspace_config = {
    "return {",
    "    members = {",
    '        "bachelors/*",',
    '        "masters/*",',
    '        "masters/term-*/*",',
    "    },",
    "}",
}

local function row_top(index)
    return ROW_TOP + ROW_HEIGHT * (index - 1)
end

local function prepare_tree(hud)
    ui.panel(hud, "tree", 510, 562, function(width, height)
        ui.window(hud, "PRACTICE", width, height)
        ui.line(59, 154, 59, 321, 0x354763ff)
        for index, row in ipairs(tree) do
            local x = row.nested and 86 or 41
            local y = row_top(index)
            local selected = row.name == TASKFILE
            if selected then
                local highlight = hud.previousHot == "file" and 0x385c72ff or 0x253d58ff
                ui.box(3, y - 10, width - 6, 58, highlight)
                ui.box(3, y - 10, 6, 58, ui.gold)
            end
            ui.icon(hud, row.icon, x, y - 2, 42)
            ui.text(hud, row.name, x + 59, y, 35, selected and ui.gold or ui.paper, "mono")
        end
    end)
end

function workspace.prepare(state)
    local hud = state.ui
    if state.step == SPLIT then
        for index, path in ipairs(members) do
            ui.panel(hud, "layer" .. index, 635, 193, function(width, height)
                ui.window(hud, path, width, height)
                ui.icon(hud, "baursak", 59, 97, 54)
                ui.text(hud, TASKFILE, 138, 95, 46, ui.gold, "mono")
            end)
        end
        ui.editor(hud, "workspace", "baursak/workspace.lua", workspace_config, 42, 62)
    else
        prepare_tree(hud)
        if state.step == EDITOR then
            ui.editor(hud, "workspace", TASKFILE, report_task, 31, 55)
        end
    end
end

local function draw_tree(hud, slide)
    local x = 800 - 465 * slide
    local _, mouse_y = ui.plane(hud, hud.panels.tree.texture, x, 450, 0, 510, 562, -0.16 * slide, 0)
    if mouse_y then
        local row = math.floor((mouse_y + 10 - ROW_TOP) / ROW_HEIGHT) + 1
        if tree[row] and tree[row].name == TASKFILE and mouse_y < row_top(row) + 48 then
            hud.hot = "file"
        end
    end
end

local function draw_layers(hud, progress, wobble)
    for index = 1, #members do
        local offset = (index - 2) * progress
        local texture = hud.panels["layer" .. index].texture
        local x, y = 345 + 22 * offset, 461 + 204 * offset
        ui.plane(hud, texture, x, y, 46 * offset, 562, 171, 0.32 * progress + wobble, 0.2 * progress)
    end
end

function workspace.draw(state)
    local hud = state.ui
    local progress = ui.ease(state.age * 1.8)
    local wobble = 0.025 * math.sin(state.time * 0.91)
    rl.begin_mode_3d(hud.view)
    if state.step == SPLIT then
        draw_layers(hud, progress, wobble)
    else
        draw_tree(hud, state.step == TREE and 0 or progress)
    end
    if state.step ~= TREE then
        local remaining = state.step == EDITOR and 1 - progress or 0
        local yaw = 0.14 + wobble + 1.3 * remaining
        ui.plane(hud, hud.panels.workspace.texture, 1090, 448, -740 * remaining, 900, 535, yaw, -0.03)
    end
    rl.end_mode_3d()
    if state.step == SPLIT then
        ui.text(hud, "bk //masters/practice:report", 1090, 759, 33, ui.ice, "mono", 0.5)
    end
end

return workspace
