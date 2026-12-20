local rl = require("raylib")
local ui = require("game.hud")
local shader = require("game.shader")
local kitchen = {}
local v = rl.Vector3.new
local origin = v()
local mul = rl.matrix_multiply

local function draw(state, id, model_matrix, brown, seed, heat)
    local program = state.assets.shader
    shader.set_vec4(program, program.locs.kitchen, id == "baursak" and 1 or 2, brown, seed, heat)
    local model = state.assets.models[id].model
    model.transform = model_matrix
    rl.draw_model(model, origin, 1, rl.WHITE)
end

local function transform(position, spin, tilt, scale, puff)
    local size = rl.matrix_scale(scale, scale * puff, scale)
    local rotation = mul(rl.matrix_rotate_y(spin), rl.matrix_rotate_x(tilt))
    return mul(mul(size, rotation), rl.matrix_translate(position.x, position.y, position.z))
end

function kitchen.task(state, node, index, progress)
    local cooked = node.cook
    local rise = math.sin(math.pi * cooked)
    local spin = 0.26 * index + 0.16 * math.sin(state.time * 0.65 + index)
    local tilt = 0.46 + 0.09 * math.sin(index + state.time) + math.pi * cooked
    local size = progress * (0.89 + 0.10 * rise)
    local position = rl.vector3_add(node.point, v(0, 0.27 * rise, 0))
    draw(
        state,
        "baursak",
        transform(position, spin, tilt, size, 0.6 + 0.4 * cooked),
        cooked,
        index * 3.17,
        rise
    )
    if rise > 0.03 then
        for j = 1, 14 do
            local angle = j * 2.4 + state.time * 1.7
            local radius = 0.78 + 0.30 * rise
            local offset = v(math.sin(angle) * radius, math.cos(angle) * radius, math.sin(angle * 2.1) * 0.52)
            rl.draw_sphere_ex(
                rl.vector3_add(position, offset),
                0.038 * rise,
                5,
                7,
                ui.color(j % 3 == 0 and ui.paper or ui.gold)
            )
        end
    end
end

local function draw_bubbles(pan, x, z, time, index)
    for j = 1, 22 do
        local life = (time * 1.35 + j * 0.618 + index * 0.43) % 1
        local angle = 2.4 * j
        local radius = 0.4 + 0.29 * life
        local bubble = rl.vector3_transform(
            v(x + radius * math.cos(angle), 0.03 + 0.16 * life * life, z + radius * math.sin(angle)),
            pan
        )
        rl.draw_sphere_ex(
            bubble,
            0.039 * math.sin(life * math.pi),
            4,
            6,
            ui.color(j % 3 == 0 and ui.paper or ui.gold)
        )
    end
end

-- Pan and dough share local coordinates, so the tossing arc follows the tilted pan.
function kitchen.pan(state, center, tick, selected)
    local time = state.time
    local phase = math.min(1, math.max(0, (tick - 1.6) / 1.2))
    local toss = 4 * phase * (1 - phase)
    local pan = transform(center, -1.12, 0.76 + 0.05 * math.sin(time * 1.5) - 0.12 * toss, 1.08, 1)
    draw(state, "skillet", pan, 0, 0, 0.7 + 0.3 * toss)
    for i = 1, 3 do
        local angle = (i - 1) * 2 * math.pi / 3 + 0.88 + 0.12 * math.sin(0.8 * time)
        local x, z = 0.71 * math.sin(angle), 0.69 * math.cos(angle)
        local active = i == selected
        local lift = active and 1.28 * toss or 0
        local position = v(x, 0.125 + 0.025 * math.sin(i * 2 + time * 3) + lift, z)
        local dough = transform(position, angle + time * 0.16, active and math.pi * phase or 0, 0.72, 1)
        draw(state, "baursak", mul(dough, pan), active and (0.31 + 0.69 * phase) or 0.92, 3.7 * i, 0.5)
        draw_bubbles(pan, x, z, time, i)
    end
end

return kitchen
