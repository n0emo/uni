local rl = require("raylib")
local camera = {}
local v = rl.Vector3.new
local up = v(0, 1, 0)

function camera.new(page)
    local stage = page == 5
    return {
        yaw = 0,
        pitch = stage and 0.34 or 0,
        distance = stage and 9.4 or 14,
        target = v(0, stage and 1.25 or 0, 0),
        fovy = stage and 42 or math.deg(2 * math.atan(450 / 1400)),
    }
end

local function back(c)
    return v(math.cos(c.pitch) * math.sin(c.yaw), math.sin(c.pitch), math.cos(c.pitch) * math.cos(c.yaw))
end
function camera.view(c)
    local eye = rl.vector3_add(c.target, rl.vector3_scale(back(c), c.distance))
    return rl.Camera3D.new(eye, c.target, up, c.fovy, rl.CAMERA_PERSPECTIVE)
end

function camera.update(s, dt)
    local c = s.camera
    if not c.fovy or rl.is_key_pressed(rl.KEY_R) then
        s.camera = camera.new(s.page)
        return
    end
    local down = rl.is_key_down
    local function axis(positive, negative)
        return (down(positive) and 1 or 0) - (down(negative) and 1 or 0)
    end
    local delta = rl.get_mouse_delta()
    local drag = rl.is_mouse_button_down(rl.MOUSE_BUTTON_RIGHT)
    if rl.is_mouse_button_pressed(rl.MOUSE_BUTTON_RIGHT) then
        s.rmb_drag = 0
    end
    local eye = camera.view(c).position
    local wheel = rl.get_mouse_wheel_move()
    if drag then
        s.rmb_drag = s.rmb_drag + math.abs(delta.x) + math.abs(delta.y)
        c.yaw = c.yaw - delta.x * 0.005
        c.pitch = c.pitch + delta.y * 0.005
    end
    c.pitch = math.max(-1.54, math.min(1.54, c.pitch + axis(rl.KEY_UP, rl.KEY_DOWN) * dt * 1.35))
    local z = back(c)
    local x = rl.vector3_normalize(rl.vector3_cross_product(up, z))
    local y = rl.vector3_cross_product(z, x)
    -- Normally orbit the pivot. Shift keeps the eye fixed for free look.
    if drag and (down(rl.KEY_LEFT_SHIFT) or down(rl.KEY_RIGHT_SHIFT)) then
        c.target = rl.vector3_subtract(eye, rl.vector3_scale(z, c.distance))
    end
    local speed = dt * 5
    local sideways = axis(rl.KEY_D, rl.KEY_A) * speed
    local vertical = axis(rl.KEY_E, rl.KEY_Q) * speed
    if rl.is_mouse_button_down(rl.MOUSE_BUTTON_MIDDLE) then
        sideways = sideways - delta.x * c.distance * 0.00085
        vertical = vertical + delta.y * c.distance * 0.00085
    end
    local shortcut = down(rl.KEY_LEFT_CONTROL)
        or down(rl.KEY_RIGHT_CONTROL)
        or down(rl.KEY_LEFT_SUPER)
        or down(rl.KEY_RIGHT_SUPER)
    local forward = shortcut and 0 or axis(rl.KEY_W, rl.KEY_S) * speed
    c.target = rl.vector3_add(c.target, rl.vector3_scale(x, sideways))
    c.target = rl.vector3_add(c.target, rl.vector3_scale(y, vertical))
    c.target = rl.vector3_subtract(c.target, rl.vector3_scale(z, forward))
    if
        (drag and (delta.x ~= 0 or delta.y ~= 0))
        or wheel ~= 0
        or sideways ~= 0
        or vertical ~= 0
        or forward ~= 0
        or down(rl.KEY_UP)
        or down(rl.KEY_DOWN)
    then
        c.moved = true
    end
    c.distance = math.max(0.6, math.min(65, c.distance * math.exp(-wheel * 0.095)))
end

-- Reject points behind the eye before projecting labels or mouse targets.
function camera.project(view, point)
    local axis = rl.vector3_normalize(rl.vector3_subtract(view.target, view.position))
    local depth = rl.vector_3dot_product(axis, rl.vector3_subtract(point, view.position))
    if depth < 0.05 then
        return nil
    end
    local screen = rl.get_world_to_screen_ex(point, view, 1600, 900)
    return screen.x, screen.y, 4.5 / (math.tan(math.rad(view.fovy) * 0.5) * depth)
end
return camera
