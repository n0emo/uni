local rl = require("raylib")
local camera = require("game.camera")
local launcher = require("game.launcher")
local scene = require("game.scenes.stage")
local sprite = require("game.sprite")
local ui = require("game.hud")

local reload = {}
local pipelines = {
    blender = { file = "scene.blend", task = "assets:models", output = "GLB" },
    aseprite = { file = "mascot.aseprite", task = "assets:sprites", output = "PNG + JSON" },
    famistudio = { file = "demo.fms", task = "assets:audio", output = "OGG + WAV" },
    shader = { file = "common.glsl", task = "assets:shaders", output = "GLSL" },
}
local messages = {
    start = "Сборка",
    done = "Обновлено",
    cached = "Без изменений",
    error = "Ошибка",
}

function reload.preview(state)
    state.flow = { age = 0, mode = "preview", kind = state.source }
end

-- Real build events resume the animation at its current position.
function reload.event(state, task, mode)
    for kind, pipeline in pairs(pipelines) do
        if pipeline.task == task then
            local flow = state.flow
            if mode == "start" or not flow or flow.kind ~= kind then
                state.flow = { kind = kind, age = 0, mode = mode }
            else
                flow.mode = mode
            end
            return
        end
    end
end

local function pick_item(state)
    if state.ui.mouse.y < 133 then
        return nil
    end
    local previous = state.hovered and state.hovered.id
    return scene.pick(camera.view(state.camera), state.assets, state.time, previous, state.ui.mouse)
end

function reload.input(state)
    local item = pick_item(state)
    state.hovered = item
    if item and rl.is_mouse_button_pressed(rl.MOUSE_BUTTON_LEFT) then
        state.source = item.app_kind
        state.flow = nil
        local ok, err = launcher.open(item.app_kind, item.source)
        if not ok then
            state.status = "Ошибка запуска  /  " .. tostring(err)
        end
    elseif item and rl.is_mouse_button_released(rl.MOUSE_BUTTON_RIGHT) and state.rmb_drag < 6 then
        -- A longer drag belongs to the camera.
        if item.use_atlas then
            sprite.next_animation(state.assets.sprite)
        elseif item.speaker then
            return "mute"
        end
    end
end

local function pipeline_progress(flow)
    if not flow then
        return -1
    elseif flow.mode == "error" then
        return 2
    end
    -- Wait at the bk task until the exporter returns.
    local limit = flow.mode == "start" and 2 or 4
    return math.min(limit, flow.age * 1.2)
end

function reload.draw(state)
    scene.draw(state)
    local hud, flow = state.ui, state.flow
    local kind = flow and flow.kind or state.hovered and state.hovered.app_kind or state.source
    local pipeline = pipelines[kind]
    local stages = { "Ctrl + S", pipeline.file, pipeline.task, pipeline.output, "raylib" }
    local progress = pipeline_progress(flow)
    local start_x, spacing, y = 164, 318, 745

    ui.line(start_x, y, start_x + spacing * (#stages - 1), y, 0x4c698cff, 3)
    if progress >= 0 then
        local current_x = start_x + spacing * progress
        ui.line(start_x, y, current_x, y, ui.ice, 4)
        ui.star(current_x, y, 14, ui.gold)
    end
    for index, name in ipairs(stages) do
        local x = start_x + (index - 1) * spacing
        local color = index <= progress + 1 and ui.ice or ui.blue
        if index == 1 and ui.hit(hud, "save", 49, 722, 226, 86) then
            color = ui.gold
        end
        ui.dot(x, y, 8, color)
        ui.text(hud, name, x, 767, 27, color, "mono", 0.5)
    end
    local message = flow and messages[flow.mode]
    if message then
        ui.text(hud, message, 800, 819, 28, ui.gold, "body", 0.5)
    end
end

return reload
