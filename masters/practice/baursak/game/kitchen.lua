local rl = require("raylib")
local ui = require("game.hud")
local shader = require("game.shader")
local kitchen = {}
local v = rl.Vector3.new
local origin = v()
local mul = rl.matrix_multiply

local function draw(s, id, modelMatrix, brown, seed, heat)
    local sh = s.assets.shader
    shader.set_vec4(sh, sh.locs.kitchen, id == "baursak" and 1 or 2, brown, seed, heat)
    local model = s.assets.models[id].model
    model.transform = modelMatrix
    rl.draw_model(model, origin, 1, rl.WHITE)
end

local function transform(position, spin, tilt, scale, puff)
    local size = rl.matrix_scale(scale, scale * puff, scale)
    local rotation = mul(rl.matrix_rotate_y(spin), rl.matrix_rotate_x(tilt))
    return mul(mul(size, rotation), rl.matrix_translate(position.x, position.y, position.z))
end

function kitchen.task(s, p, i, f)
    local k = p.cook
    local rise = math.sin(math.pi * k)
    local spin = 0.26 * i + 0.16 * math.sin(s.time * 0.65 + i)
    local tilt = 0.46 + 0.09 * math.sin(i + s.time) + math.pi * k
    local size = f * (0.89 + 0.10 * rise)
    local pos = rl.vector3_add(p.point, v(0, 0.27 * rise, 0))
    draw(s, "baursak", transform(pos, spin, tilt, size, 0.6 + 0.4 * k), k, i * 3.17, rise)
    if rise > 0.03 then
        for j = 1, 14 do
            local a = j * 2.4 + s.time * 1.7
            local r = 0.78 + 0.30 * rise
            local offset = v(math.sin(a) * r, math.cos(a) * r, math.sin(a * 2.1) * 0.52)
            rl.draw_sphere_ex(
                rl.vector3_add(pos, offset),
                0.038 * rise,
                5,
                7,
                ui.color(j % 3 == 0 and ui.paper or ui.gold)
            )
        end
    end
end

-- Pan and dough share local coordinates, so the tossing arc follows the tilted pan.
function kitchen.pan(s, center, tick, index)
    local t = s.time
    local phase = math.min(1, math.max(0, (tick - 1.6) / 1.2))
    local toss = 4 * phase * (1 - phase)
    local pan = transform(center, -1.12, 0.76 + 0.05 * math.sin(t * 1.5) - 0.12 * toss, 1.08, 1)
    draw(s, "skillet", pan, 0, 0, 0.7 + 0.3 * toss)
    for i = 1, 3 do
        local a = (i - 1) * 2 * math.pi / 3 + 0.88 + 0.12 * math.sin(0.8 * t)
        local x, z = 0.71 * math.sin(a), 0.69 * math.cos(a)
        local active = i == index
        local lift = active and 1.28 * toss or 0
        local pos = v(x, 0.125 + 0.025 * math.sin(i * 2 + t * 3) + lift, z)
        local dough = transform(pos, a + t * 0.16, active and math.pi * phase or 0, 0.72, 1)
        draw(s, "baursak", mul(dough, pan), active and (0.31 + 0.69 * phase) or 0.92, 3.7 * i, 0.5)
        for j = 1, 22 do
            local f = (t * 1.35 + j * 0.618 + i * 0.43) % 1
            local angle = 2.4 * j
            local r = 0.4 + 0.29 * f
            local bubble =
                rl.vector3_transform(v(x + r * math.cos(angle), 0.03 + 0.16 * f * f, z + r * math.sin(angle)), pan)
            rl.draw_sphere_ex(
                bubble,
                0.039 * math.sin(f * math.pi),
                4,
                6,
                ui.color(j % 3 == 0 and ui.paper or ui.gold)
            )
        end
    end
end
return kitchen
