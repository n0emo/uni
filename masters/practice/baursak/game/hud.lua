local rl = require("raylib")

local audio = require("game.audio")
local scene = require("game.scene")
local sprite = require("game.sprite")

local hud = {}

local COLOR_BAR = rl.get_color(0x110e22e0)
local COLOR_CARD = rl.get_color(0x191532e8)
local COLOR_BORDER = rl.get_color(0x52458cff)
local COLOR_TITLE = rl.get_color(0x81efffff)
local COLOR_GOLD = rl.get_color(0xffc85cff)
local COLOR_CORAL = rl.get_color(0xff6b84ff)
local COLOR_WHITE = rl.get_color(0xfff4e6ff)
local COLOR_MUTED = rl.get_color(0xb7b0d6ff)
local COLOR_OK = rl.get_color(0x6ee7b7ff)

local function draw_pill(x, y, label, count)
    local text = count > 0 and string.format("%s x%d", label, count) or label
    local width = rl.measure_text(text, 15) + 20

    rl.draw_rectangle(x, y, width, 26, COLOR_CARD)
    rl.draw_rectangle_lines(x, y, width, 26, count > 0 and COLOR_OK or COLOR_BORDER)
    rl.draw_text(text, x + 10, y + 6, 15, count > 0 and COLOR_OK or COLOR_MUTED)

    return x + width + 8
end

local function draw_object_labels(camera, hovered_id, width, height)
    for _, item in ipairs(scene.items) do
        local world = rl.Vector3.new(item.position[1], item.position[2] + 1.45, item.position[3])
        local screen = rl.get_world_to_screen(world, camera)

        if screen.x > 20 and screen.x < width - 20 and screen.y > 56 and screen.y < height - 90 then
            local hovered = (hovered_id == item.id)
            local tw = rl.measure_text(item.title, 16)
            local lx = math.floor(screen.x - tw * 0.5)
            local ly = math.floor(screen.y)

            rl.draw_rectangle(lx - 8, ly - 5, tw + 16, 26, COLOR_CARD)
            rl.draw_rectangle_lines(lx - 8, ly - 5, tw + 16, 26, hovered and COLOR_GOLD or COLOR_BORDER)
            rl.draw_text(item.title, lx, ly, 16, hovered and COLOR_GOLD or COLOR_WHITE)
        end
    end
end

local function draw_sprite_preview(sp, width, height)
    if not sp or not sp.texture then
        return
    end

    local frame = sprite.current_frame(sp)
    if not frame then
        return
    end

    local card_w, card_h = 200, 128
    local cx = width - card_w - 18
    local cy = height - card_h - 52

    rl.draw_rectangle(cx, cy, card_w, card_h, COLOR_CARD)
    rl.draw_rectangle_lines(cx, cy, card_w, card_h, COLOR_BORDER)

    rl.draw_text("ASEPRITE LIVE", cx + 12, cy + 10, 14, COLOR_TITLE)

    local src = rl.Rectangle.new(frame.x, frame.y, frame.w, frame.h)
    local dst = rl.Rectangle.new(cx + 12, cy + 32, 82, 82)
    rl.draw_texture_pro(sp.texture, src, dst, rl.Vector2.new(0, 0), 0.0, rl.WHITE)

    local tag = (sp.current_anim or "default"):gsub("^[^%-]+%-", "")
    rl.draw_text(tag, cx + 104, cy + 36, 17, COLOR_GOLD)
    rl.draw_text(string.format("Frame %d/%d", frame.index, frame.count), cx + 104, cy + 60, 14, COLOR_WHITE)
    rl.draw_text(sp.direction or "forward", cx + 104, cy + 80, 14, COLOR_MUTED)
    rl.draw_text("[Tab] Next tag", cx + 104, cy + 100, 13, COLOR_TITLE)
end

local function draw_hover_tooltip(hovered, width, height)
    if not hovered then
        return
    end

    local card_w = math.min(580, width - 260)
    local card_h = 84
    local cx = 18
    local cy = height - card_h - 52

    rl.draw_rectangle(cx, cy, card_w, card_h, COLOR_CARD)
    rl.draw_rectangle_lines(cx, cy, card_w, card_h, COLOR_GOLD)

    local header = string.format("%s  ->  Click to open in %s", hovered.title, hovered.app_label)
    rl.draw_text(header, cx + 14, cy + 12, 18, COLOR_GOLD)
    rl.draw_text(hovered.source, cx + 14, cy + 36, 15, COLOR_TITLE)
    rl.draw_text(hovered.hint, cx + 14, cy + 58, 14, COLOR_WHITE)
end

function hud.draw(state, camera)
    local width = rl.get_screen_width()
    local height = rl.get_screen_height()
    local counts = state.assets.reload_counts

    draw_object_labels(camera, state.hovered and state.hovered.id or nil, width, height)

    -- Top bar.
    rl.draw_rectangle(0, 0, width, 48, COLOR_BAR)
    rl.draw_text("BAURSAK 3D LIVE DEMO", 18, 12, 22, COLOR_TITLE)

    local px = 310
    px = draw_pill(px, 11, "Blender", counts.models)
    px = draw_pill(px, 11, "Aseprite", counts.sprites)
    px = draw_pill(px, 11, "FamiStudio", counts.audio)
    draw_pill(px, 11, "GLSL", counts.shaders)

    local music_name = audio.current_music_name(state.assets.audio)
    local audio_label = state.assets.audio.muted
        and "Audio: MUTED"
        or ("Music: " .. music_name)
    local aw = rl.measure_text(audio_label, 16)
    rl.draw_text(audio_label, width - aw - 18, 16, 16, state.assets.audio.muted and COLOR_CORAL or COLOR_GOLD)

    draw_hover_tooltip(state.hovered, width, height)
    draw_sprite_preview(state.assets.sprite, width, height)

    -- Bottom controls bar.
    rl.draw_rectangle(0, height - 38, width, 38, COLOR_BAR)
    rl.draw_text(
        "LMB Open Project   |   RMB / Arrows Orbit   |   Wheel Zoom   |   Tab Tag   |   Space SFX   |   M Mute   |   R Reset   |   F5 Reload",
        18,
        height - 26,
        15,
        COLOR_MUTED
    )
end

return hud
