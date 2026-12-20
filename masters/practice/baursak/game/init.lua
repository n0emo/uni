local rl = require("raylib")

local assets = require("game.assets")
local audio = require("game.audio")
local hud = require("game.hud")
local launcher = require("game.launcher")
local scene = require("game.scene")
local sprite = require("game.sprite")

local game = {}

local COLOR_BG = rl.get_color(0x100d1eff)

function game.new()
    return {
        time = 0.0,
        camera = scene.new_camera_state(),
        assets = assets.load(),
        hovered = nil,
        status = nil,
        rmb_drag = 0.0,
    }
end

function game.sync_assets(state)
    local reloaded, errors = assets.sync(state.assets)

    if #reloaded > 0 then
        audio.play_sfx(state.assets.audio, "reload")
        state.status = "Hot-reloaded: " .. table.concat(reloaded, ", ")
    end

    return reloaded, errors
end

function game.unload(state)
    if state and state.assets then
        assets.unload(state.assets)
        state.assets = nil
    end

    launcher.cleanup()
end

local function handle_click(state, item)
    audio.play_sfx(state.assets.audio, "click")

    local ok, err = launcher.open(item.app_kind, item.source)
    if ok then
        state.status = "Opening " .. item.source .. " in " .. item.app_label
    else
        state.status = "Open failed: " .. tostring(err)
    end
end

local function handle_right_click(state, item)
    if item.id == "sprite_cube" then
        local tag = sprite.next_animation(state.assets.sprite)
        audio.play_sfx(state.assets.audio, "click")
        state.status = "Animation tag: " .. tostring(tag)
    elseif item.id == "speaker" then
        local muted = audio.toggle_mute(state.assets.audio)
        state.status = muted and "Audio muted" or "Audio playing"
    end
end

function game.update(state, dt)
    state.time = state.time + dt

    launcher.poll()
    audio.update(state.assets.audio)
    sprite.update(state.assets.sprite, dt)
    scene.update_camera(state.camera, dt)

    if rl.is_mouse_button_pressed(rl.MOUSE_BUTTON_RIGHT) then
        state.rmb_drag = 0.0
    elseif rl.is_mouse_button_down(rl.MOUSE_BUTTON_RIGHT) then
        local delta = rl.get_mouse_delta()
        state.rmb_drag = (state.rmb_drag or 0.0) + math.abs(delta.x) + math.abs(delta.y)
    end

    if rl.is_key_pressed(rl.KEY_R) then
        state.camera = scene.new_camera_state()
        state.status = "Camera reset"
    end

    if rl.is_key_pressed(rl.KEY_TAB) then
        local tag = sprite.next_animation(state.assets.sprite)
        audio.play_sfx(state.assets.audio, "click")
        state.status = "Animation tag: " .. tostring(tag)
    end

    if rl.is_key_pressed(rl.KEY_SPACE) then
        audio.play_sfx(state.assets.audio, "click")
        state.status = "Played FamiStudio SFX"
    end

    if rl.is_key_pressed(rl.KEY_M) then
        local muted = audio.toggle_mute(state.assets.audio)
        state.status = muted and "Audio muted" or "Audio playing"
    end

    if rl.is_key_pressed(rl.KEY_N) then
        local name = audio.next_music(state.assets.audio)
        state.status = "Music track: " .. tostring(name)
    end

    local camera = scene.build_camera(state.camera)
    local music_playing = not state.assets.audio.muted
    state.hovered = scene.pick(
        camera,
        state.assets,
        state.time,
        state.hovered and state.hovered.id or nil,
        music_playing
    )

    if state.hovered and rl.is_mouse_button_pressed(rl.MOUSE_BUTTON_LEFT) then
        handle_click(state, state.hovered)
    elseif state.hovered and rl.is_mouse_button_released(rl.MOUSE_BUTTON_RIGHT) and (state.rmb_drag or 0.0) < 6.0 then
        handle_right_click(state, state.hovered)
    end
end

function game.draw(state)
    rl.clear_background(COLOR_BG)

    local camera = scene.build_camera(state.camera)
    local music_playing = not state.assets.audio.muted

    scene.draw(
        camera,
        state.assets,
        state.time,
        state.hovered and state.hovered.id or nil,
        music_playing
    )

    hud.draw(state, camera)
end

return game
