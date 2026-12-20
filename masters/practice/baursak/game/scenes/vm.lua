local rl = require("raylib")
local camera = require("game.camera")
local kitchen = require("game.kitchen")
local shader = require("game.shader")
local ui = require("game.hud")

local vm = {}
local ports = {
    { fn = "sh", argument = '"cargo build"', title = "Процесс", target = "cargo build" },
    { fn = "run", argument = '"assets"', title = "Задача", target = "assets" },
    { fn = "require", argument = '"raylib"', title = "Модуль", target = "luaopen_raylib" },
}

-- The bytecode highlight and the round trip through Rust share one clock.
local CYCLE = 5.4
local INSTRUCTION = 0.56
local CALL = 1.12
local DISPATCH = 2
local REPLY = 3.65
local RETURN = 4.48

local function instruction_at(time)
    if time >= RETURN then
        return 4
    elseif time >= CALL then
        return 3
    elseif time >= INSTRUCTION then
        return 2
    end
    return 1
end

function vm.prepare(state)
    local hud = state.ui
    local port = ports[state.step + 1]
    local active = instruction_at(state.age % CYCLE)
    local instructions = {
        'GETTABUP   R0  _ENV  "' .. port.fn .. '"',
        "LOADK      R1  " .. port.argument,
        "CALL       R0  2  1",
        "RETURN0",
    }
    ui.panel(hud, "vm", 656, 471, function(width, height)
        ui.window(hud, "Lua 5.5", width, height)
        ui.text(hud, port.fn .. "(" .. port.argument .. ")", 41, 96, 39, ui.gold, "mono")
        ui.line(39, 171, 615, 171, 0x395577ff)
        for index, instruction in ipairs(instructions) do
            local y = 204 + (index - 1) * 60
            local selected = index == active
            if selected then
                ui.box(14, y - 6, 628, 51, 0x215150ff, 8)
            end
            ui.text(hud, "0" .. index, 34, y, 30, selected and ui.ice or ui.blue, "mono")
            ui.text(hud, instruction, 110, y, 30, selected and ui.ice or ui.paper, "mono")
        end
    end)
end

local function port_position(index)
    return ui.world(1218, 217 + (index - 1) * 226, 0)
end

local function draw_connections(time, selected)
    local junction = ui.world(911, 460, -230)
    for index = 1, #ports do
        local destination = port_position(index)
        local active = index == selected
        local color = active and ui.ice or 0x45607fff
        rl.draw_cylinder_ex(junction, destination, 0.018, 0.018, 8, ui.color(color))
        if active and time >= DISPATCH and time < REPLY then
            local one_way = (REPLY - DISPATCH) / 2
            local progress = ui.ease(math.min(time - DISPATCH, REPLY - time) / one_way)
            local signal = rl.vector3_lerp(junction, destination, progress)
            rl.draw_sphere_ex(signal, 0.095, 10, 16, ui.color(ui.gold))
        end
    end

    local source = ui.world(687, 450, 0)
    rl.draw_cylinder_ex(source, junction, 0.026, 0.026, 8, ui.color(ui.ice))
    if time >= CALL and time < RETURN then
        local outbound = ui.ease((time - CALL) / (DISPATCH - CALL))
        local inbound = ui.ease((RETURN - time) / (RETURN - REPLY))
        local signal = rl.vector3_lerp(source, junction, outbound * inbound)
        rl.draw_sphere_ex(signal, 0.092, 10, 16, ui.color(ui.gold))
    end
end

local function draw_port(hud, index, port, selected)
    local x, y = camera.project(hud.view, port_position(index))
    if not x or y <= 150 or y >= 810 then
        return
    end
    local left = x > 1320
    local label_x = x + (left and -42 or 42)
    local anchor = left and 1 or 0
    local hovered = ui.hit(hud, "port" .. index, x - (left and 335 or 36), y - 60, 372, 124)
    local active = hovered or selected
    local color = active and ui.ice or ui.blue
    ui.dot(x, y, 11, color)
    ui.ring(x, y, 21, color)
    ui.text(hud, port.title, label_x, y - 48, 32, color, "display", anchor)
    ui.text(hud, port.target, label_x, y + 7, 27, active and ui.paper or ui.blue, "mono", anchor)
end

function vm.draw(state)
    local hud = state.ui
    local time = state.age % CYCLE
    local selected = state.step + 1
    local center = ui.world(911, 460, -50)

    rl.begin_mode_3d(hud.view)
    ui.plane(hud, hud.panels.vm.texture, 392, 450, 0, 639, 459, -0.16, 0.02)
    shader.set_frame_uniforms(state.assets.shader, state.time, hud.view.position)
    draw_connections(time, selected)
    kitchen.pan(state, center, time, selected)
    rl.end_mode_3d()

    local x, y, scale = camera.project(hud.view, center)
    if x and y > 155 and y < 835 then
        ui.text(hud, "Rust", x, math.max(144, y - 278 * scale), 41, ui.gold, "display", 0.5)
    end
    for index, port in ipairs(ports) do
        draw_port(hud, index, port, index == selected)
    end
end

return vm
