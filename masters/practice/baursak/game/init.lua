local rl = require("raylib")
local assets = require("game.assets")
local audio = require("game.audio")
local camera = require("game.camera")
local chapters = require("game.scenes")
local examples = require("game.scenes.examples")
local launcher = require("game.launcher")
local reload = require("game.scenes.reload")
local sprite = require("game.sprite")
local ui = require("game.hud")

local game = {}
local INTRO, WORKSPACE, VM, RELOAD, PROJECTS, CLOSING = 1, 2, 4, 5, 6, 7
local buttons = {
    "Загрузить спрайты",
    "Загрузить музыку",
    "Загрузить 3D-модели",
    "Включить шейдеры",
}

local function update_music(state)
    local player = state.assets.audio
    if not player then
        return
    end
    audio.level(player, state.page ~= INTRO and state.page ~= RELOAD)
    local muted = state.muted or (state.page == INTRO and state.step < 2)
    if player.muted ~= muted then
        audio.toggle_mute(player)
    end
end

local function toggle_mute(state)
    state.muted = not state.muted
    update_music(state)
end

function game.go(state, page, step)
    if not chapters[page] then
        return
    end
    local previous = state.page
    state.sameExample = page == PROJECTS and previous == PROJECTS and examples.same_project(state.step, step)
    state.page, state.step, state.age = page, step, 0
    state.hovered, state.ui.hot = nil, nil

    -- Keep the camera between steps, but reset it on chapter changes.
    if previous ~= page then
        state.camera = camera.new(page)
        state.source = "shader"
    end
    state.flow = nil
    if page == RELOAD and step == 1 then
        reload.preview(state)
    end

    assets.ensure(state.assets, page == INTRO and step or chapters[INTRO].last)
    if page == CLOSING then
        sprite.tag(state.assets.sprite, "Wave")
    elseif previous == CLOSING then
        sprite.tag(state.assets.sprite, "Idle")
    end
    update_music(state)
end

function game.advance(state, direction)
    local page = state.page
    local step = state.step + direction
    if step > chapters[page].last then
        game.go(state, page + 1, 0)
    elseif step >= 0 then
        game.go(state, page, step)
    elseif page > INTRO then
        game.go(state, page - 1, chapters[page - 1].last)
    end
end

function game.new()
    local state = {
        time = 0,
        age = 0,
        assets = assets.load(),
        ui = ui.load(),
        rmb_drag = 0,
        muted = false,
    }
    game.go(state, INTRO, 0)
    return state
end

function game.event(state, task, mode)
    if state and state.page == RELOAD then
        reload.event(state, task, mode)
    end
end

function game.sync_assets(state)
    local reloaded, errors = assets.sync(state.assets)
    for _, kind in ipairs(reloaded) do
        game.event(state, "assets:" .. kind, "done")
        if kind == "sprites" then
            ui.reload_icons(state.ui)
        end
    end
    if #reloaded > 0 then
        update_music(state)
        audio.play_sfx(state.assets.audio, "reload")
    end
    return reloaded, errors
end

function game.unload(state)
    assets.unload(state.assets)
    ui.unload(state.ui)
    launcher.cleanup()
end

local function click(state, target)
    local port = target:match("^port(%d+)$")
    local example = target:match("^example(%d+)$")
    if target == "next" then
        game.advance(state, 1)
    elseif target == "prev" then
        game.advance(state, -1)
    elseif target == "mascot" then
        sprite.next_animation(state.assets.sprite)
    elseif target == "file" then
        game.go(state, WORKSPACE, 1)
    elseif port then
        game.go(state, VM, tonumber(port) - 1)
    elseif example then
        game.go(state, PROJECTS, tonumber(example))
    elseif target == "save" then
        game.go(state, RELOAD, 1)
    end
end

local function shortcuts(state)
    local key = rl.is_key_pressed
    if key(rl.KEY_F11) then
        rl.toggle_borderless_windowed()
    end
    if key(rl.KEY_M) then
        toggle_mute(state)
    end
    if key(rl.KEY_N) then
        audio.next_music(state.assets.audio)
        update_music(state)
    end
    if key(rl.KEY_TAB) then
        sprite.next_animation(state.assets.sprite)
    end
end

local function navigate(state)
    local key = rl.is_key_pressed
    for page = 1, #chapters do
        if key(rl.KEY_ONE + page - 1) then
            game.go(state, page, 0)
            return
        end
    end

    -- Click the target from the last rendered frame, before rebuilding hit regions.
    local target = state.ui.previousHot
    if key(rl.KEY_HOME) then
        game.go(state, INTRO, 0)
    elseif key(rl.KEY_END) then
        game.go(state, CLOSING, 0)
    elseif key(rl.KEY_LEFT) or key(rl.KEY_BACKSPACE) or key(rl.KEY_PAGE_UP) then
        game.advance(state, -1)
    elseif key(rl.KEY_RIGHT) or key(rl.KEY_ENTER) or key(rl.KEY_SPACE) or key(rl.KEY_PAGE_DOWN) then
        game.advance(state, 1)
    elseif target and rl.is_mouse_button_pressed(rl.MOUSE_BUTTON_LEFT) then
        click(state, target)
    elseif state.page == RELOAD then
        if reload.input(state) == "mute" then
            toggle_mute(state)
        end
        if key(rl.KEY_S) and camera.shortcut_down() then
            game.go(state, RELOAD, 1)
        end
    end
end

function game.update(state, dt)
    state.time = state.time + dt
    state.age = state.age + dt
    if state.flow then
        state.flow.age = state.flow.age + dt
    end
    launcher.poll()
    audio.update(state.assets.audio)
    sprite.update(state.assets.sprite, dt)
    ui.viewport(state.ui)
    camera.update(state, dt)
    shortcuts(state)
    navigate(state)
end

local function draw_header(state, title)
    local hud = state.ui
    -- Keep the title and mascot legible when the camera flies close to a panel.
    if state.camera.moved then
        ui.box(0, 0, 1600, 133, 0x080f22e8)
        if hud.mouse.y < 133 then
            hud.hot = nil
        end
    end
    ui.text(hud, ("0%d"):format(state.page), 70, 58, 39, ui.gold, "mono")
    ui.text(hud, title, 154, 49, 50, ui.paper, "display")
    local mascot = state.assets.sprite
    local frame = sprite.current_frame(mascot)
    if frame then
        ui.hit(hud, "mascot", 1298, 40, 72, 72)
        ui.image(mascot.texture, 1298, 40, 72, 72, frame.x, frame.y, frame.w, frame.h)
    end
    ui.text(hud, "Baursak", 1528, 61, 31, ui.blue, "display", 1)
    ui.line(70, 132, 1530, 132, 0x607a984d, 1.5)
end

local function arrow(hud, x, direction, id)
    local hovered = ui.hit(hud, id, x - 32, 810, 64, 68)
    local color = hovered and ui.gold or ui.blue
    local tip = x + 12 * direction
    ui.line(x - 12 * direction, 844, tip, 844, color, 3)
    ui.line(x, 832, tip, 844, color, 3)
    ui.line(x, 856, tip, 844, color, 3)
end

local function draw_controls(state)
    local hud = state.ui
    if state.page == INTRO and state.step < #buttons then
        local y = state.step == 0 and 402 or 753
        local hovered = ui.hit(hud, "next", 571, y, 458, 96)
        ui.box(571, y, 458, 96, hovered and ui.paper or ui.gold, 48)
        ui.text(hud, buttons[state.step + 1], 800, y + 24, 41, ui.ink, "body", 0.5, 403)
        return
    end
    arrow(hud, 88, -1, "prev")
    if state.page < CLOSING then
        arrow(hud, 1512, 1, "next")
    end
end

function game.draw(state)
    local hud = state.ui
    local chapter = chapters[state.page]
    hud.view = camera.view(state.camera)
    if chapter.prepare then
        chapter.prepare(state)
    end

    rl.begin_texture_mode(hud.canvas)
    rl.clear_background(ui.color(ui.ink))
    if chapter.title then
        ui.sky(hud, state.time, 0.48, 0.06, 0.815)
        ui.box(0, 0, 1600, 900, 0x06112465)
    end
    chapter.draw(state)
    if chapter.title then
        draw_header(state, chapter.title)
    end
    draw_controls(state)
    rl.end_texture_mode()

    ui.present(hud, hud.dest)
    local interactive = hud.hot or state.hovered
    rl.set_mouse_cursor(interactive and rl.MOUSE_CURSOR_POINTING_HAND or rl.MOUSE_CURSOR_DEFAULT)
end

return game
