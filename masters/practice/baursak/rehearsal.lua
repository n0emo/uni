local rl = require("raylib")
local game = require("game")
local camera = require("game.camera")
local scene = require("game.scenes.stage")
local ui = require("game.hud")
fs.mkdir("build/rehearsal", { parents = true, exist_ok = true })
rl.set_trace_log_level(rl.LOG_WARNING)
rl.set_config_flags(rl.FLAG_WINDOW_HIDDEN | rl.FLAG_MSAA_4X_HINT)
rl.init_window(1280, 720, "Baursak")
rl.init_audio_device()
local s = game.new()
s.muted = true
local resolved = rl.load_render_texture(1600, 900)
local function frame(age)
    s.time, s.age = 2.7, age
    if s.flow then
        s.flow.age = age
    end
    game.update(s, 0)
    rl.begin_drawing()
    game.draw(s)
    rl.end_drawing()
end
for cue = 1, 24 do
    local name = string.format("build/rehearsal/%d-%d.png", s.page, s.step)
    print(name)
    frame(0.27)
    if s.page == 5 and s.step == 0 then
        local cam = camera.view(s.camera)
        for _, item in ipairs(scene.items) do
            local mouse = rl.get_world_to_screen_ex(rl.Vector3.new(table.unpack(item.position)), cam, 1600, 900)
            assert(scene.pick(cam, s.assets, s.time, nil, mouse) == item, item.id)
        end
    end
    if s.page == 5 and s.step == 1 then
        frame(1.7)
    end
    frame(s.page == 4 and 2.2 or 4.3)
    rl.begin_texture_mode(resolved)
    ui.present(s.ui, rl.Rectangle.new(0, 0, 1600, 900))
    rl.end_texture_mode()
    local image = rl.load_image_from_texture(resolved.texture)
    rl.image_flip_vertical(image)
    assert(rl.export_image(image, name))
    rl.unload_image(image)
    if s.page == 7 then
        break
    end
    local pressed = rl.is_key_pressed
    rl.is_key_pressed = function(key)
        return key == rl.KEY_SPACE
    end
    game.update(s, 0)
    rl.is_key_pressed = pressed
end
assert(s.page == 7)
for i = 1, 23 do
    game.advance(s, -1)
end
assert(s.page == 1 and s.step == 0 and not s.assets.shader)
game.go(s, 1, 3)
frame(2)
game.go(s, 1, 4)
frame(2)
-- Exercise pan, dolly, orbit and reset from every chapter in the same window.
local down, button, delta, wheel, key =
    rl.is_key_down, rl.is_mouse_button_down, rl.get_mouse_delta, rl.get_mouse_wheel_move, rl.is_key_pressed
for page, step in ipairs({ 4, 2, 3, 1, 0, 3, 0 }) do
    game.go(s, page, step)
    local home = camera.new(page)
    rl.is_key_down = function(k)
        return k == rl.KEY_D or k == rl.KEY_E or k == rl.KEY_W
    end
    rl.is_mouse_button_down = function(b)
        return b == rl.MOUSE_BUTTON_RIGHT
    end
    rl.get_mouse_delta = function()
        return rl.Vector2.new(-93, 45)
    end
    rl.get_mouse_wheel_move = function()
        return 1
    end
    game.update(s, 0.05)
    assert(s.camera.yaw > 0 and s.camera.distance < home.distance)
    assert(s.camera.target.x > 0 and s.camera.target.y > home.target.y and s.camera.target.z < 0)
    rl.is_key_down, rl.is_mouse_button_down, rl.get_mouse_delta, rl.get_mouse_wheel_move =
        down, button, delta, wheel
    frame(2.2)
    rl.is_key_pressed = function(k)
        return k == rl.KEY_R
    end
    game.update(s, 0)
    rl.is_key_pressed = key
    assert(s.camera.yaw == 0 and s.camera.distance == home.distance and s.camera.target.x == 0)
end
game.go(s, 2, 0)
s.camera.yaw = 0.59
s.camera.pitch = 0.25
s.camera.target.x = 1.5
local file = rl.get_world_to_screen_ex(ui.world(800, 598), camera.view(s.camera), 1280, 720)
local mouse, pressed = rl.get_mouse_position, rl.is_mouse_button_pressed
rl.get_mouse_position = function()
    return file
end
frame(1)
assert(s.ui.hot == "file")
rl.is_mouse_button_pressed = function(key)
    return key == rl.MOUSE_BUTTON_LEFT
end
game.update(s, 0)
assert(s.page == 2 and s.step == 1)
rl.get_mouse_position, rl.is_mouse_button_pressed = mouse, pressed
-- Exercise both Glint targets and project shortcuts independently of Space.
game.go(s, 6, 0)
local function selectExample(x, y, step)
    rl.get_mouse_position = function()
        return rl.Vector2.new(x * 0.8, y * 0.8)
    end
    frame(1.9)
    assert(s.ui.hot == "example" .. step)
    rl.is_mouse_button_pressed = function(button)
        return button == rl.MOUSE_BUTTON_LEFT
    end
    game.update(s, 0)
    rl.get_mouse_position, rl.is_mouse_button_pressed = mouse, pressed
    assert(s.page == 6 and s.step == step)
end
selectExample(165, 720, 1)
frame(2.36)
selectExample(165, 645, 0)
selectExample(160, 320, 2)
selectExample(160, 420, 3)
selectExample(160, 520, 5)
selectExample(160, 220, 0)
-- Check both model shortcuts after orbit/reset. Keep playback muted during the test.
game.go(s, 5, 0)
local released = rl.is_mouse_button_released
for _, item in ipairs(scene.items) do
    if item.id == "sprite_cube" or item.id == "speaker" then
        local pos = rl.Vector3.new(table.unpack(item.position))
        rl.get_mouse_position = function()
            return rl.get_world_to_screen_ex(pos, camera.view(s.camera), 1280, 720)
        end
        local previous = s.assets.sprite.current_anim
        rl.is_mouse_button_pressed = function(button)
            return button == rl.MOUSE_BUTTON_RIGHT
        end
        game.update(s, 0)
        rl.is_mouse_button_pressed = pressed
        rl.is_mouse_button_released = function(button)
            return button == rl.MOUSE_BUTTON_RIGHT
        end
        s.muted = false
        game.update(s, 0)
        rl.is_mouse_button_released = released
        assert(s.hovered == item)
        if item.id == "sprite_cube" then
            assert(s.assets.sprite.current_anim ~= previous)
        else
            assert(s.muted)
        end
    end
end
rl.get_mouse_position = mouse
rl.unload_render_texture(resolved)
game.unload(s)
rl.close_audio_device()
rl.close_window()
