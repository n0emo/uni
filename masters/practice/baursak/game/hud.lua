local rl = require("raylib")
local v, v3, rect = rl.Vector2.new, rl.Vector3.new, rl.Rectangle.new
local ui = {
    ink = 0x080f22ff,
    panelFill = 0x101c32ff,
    paper = 0xfff6e5ff,
    blue = 0xa2bad5ff,
    ice = 0x75eddaff,
    gold = 0xffba66ff,
    coral = 0xff856fff,
}
local colors = {}
local function color(c)
    if not colors[c] then
        colors[c] = rl.get_color(c)
    end
    return colors[c]
end
ui.color = color
function ui.ease(x)
    x = math.max(0, math.min(1, x))
    return x * x * (3 - 2 * x)
end

function ui.mix(a, b, t)
    return a + (b - a) * t
end

local function target(w, h)
    local rt = rl.load_render_texture(w, h)
    rl.set_texture_filter(rt.texture, rl.TEXTURE_FILTER_BILINEAR)
    return rt
end

function ui.tree_frame()
    local frame = json.decode(fs.read("build/assets/sprites/tree.json")).frames["tree-0"]
    assert(frame and frame.w == 6 * frame.h, "Ожидается полоса из шести значков")
    return frame
end

function ui.reload_icons(hud)
    local texture = rl.load_texture("build/assets/sprites/tree.png")
    if rl.is_texture_valid(texture) then
        hud.treeFrame = ui.tree_frame()
        rl.unload_texture(hud.images.tree)
        hud.images.tree = texture
    end
end

function ui.load()
    local chars = {}
    for i = 32, 126 do
        chars[#chars + 1] = i
    end
    for i = 1040, 1103 do
        chars[#chars + 1] = i
    end
    for _, i in utf8.codes("ёЁ«»—–·×→") do
        chars[#chars + 1] = i
    end
    local points = rl.int.array(#chars)
    for i, n in ipairs(chars) do
        points:set(i, n)
    end
    local function font(name, size)
        local f = rl.load_font_ex("assets/fonts/" .. name .. ".ttf", size, points, #chars)
        assert(f.glyph_count == #chars, name)
        rl.set_texture_filter(f.texture, rl.TEXTURE_FILTER_BILINEAR)
        return f
    end
    local resolve = rl.load_shader(nil, "assets/stage/resolve.fs")
    assert(resolve.id ~= rl.rl_get_shader_id_default(), "FXAA")
    local sky = rl.load_shader(nil, "assets/stage/dusk.fs")
    local cutout = rl.load_shader(nil, "assets/stage/mascot.fs")
    assert(
        sky.id ~= rl.rl_get_shader_id_default() and cutout.id ~= rl.rl_get_shader_id_default(),
        "Ошибка компиляции GLSL"
    )
    local images = {}
    images.tree = rl.load_texture("build/assets/sprites/tree.png")
    for _, name in ipairs({ "background", "client-elf", "counter-table", "sword-forged", "sword-heated" }) do
        images[name] = rl.load_texture("assets/examples/" .. name .. ".png")
        assert(rl.is_texture_valid(images[name]), name)
    end
    return {
        canvas = target(1600, 900),
        panels = {},
        images = images,
        treeFrame = ui.tree_frame(),
        fonts = {
            display = font("Unbounded", 102),
            body = font("GolosText", 46),
            mono = font("JetBrainsMono", 42),
        },
        cutout = cutout,
        alphaCutout = true,
        resolve = resolve,
        sky = sky,
        phase = rl.get_shader_location(sky, "phase"),
    }
end

function ui.unload(u)
    for _, f in pairs(u.fonts) do
        rl.unload_font(f)
    end
    for _, tex in pairs(u.images) do
        rl.unload_texture(tex)
    end
    for _, rt in pairs(u.panels) do
        rl.unload_render_texture(rt)
    end
    rl.unload_render_texture(u.canvas)
    rl.unload_shader(u.sky)
    rl.unload_shader(u.resolve)
    rl.unload_shader(u.cutout)
end

function ui.present(u, dest)
    local tex = u.canvas.texture
    rl.begin_shader_mode(u.resolve)
    ui.image(tex, dest.x, dest.y, dest.width, dest.height, 0, 0, tex.width, -tex.height)
    rl.end_shader_mode()
end

function ui.viewport(u)
    local w, h = rl.get_screen_width(), rl.get_screen_height()
    local k = math.max(0.001, math.min(w / 1600, h / 900))
    u.dest = rect((w - 1600 * k) * 0.5, (h - 900 * k) * 0.5, 1600 * k, 900 * k)
    local m = rl.get_mouse_position()
    u.mouse = v((m.x - u.dest.x) / k, (m.y - u.dest.y) / k)
    u.previousHot = u.hot
    u.hot = nil
end

function ui.hit(u, id, x, y, w, h)
    if rl.check_collision_point_rec(u.mouse, rect(x, y, w, h)) then
        u.hot = id
        return true
    end
    return false
end

function ui.box(x, y, w, h, c, r)
    if r then
        rl.draw_rectangle_rounded(rect(x, y, w, h), math.min(1, 2 * r / math.min(w, h)), 10, color(c))
    else
        rl.draw_rectangle_rec(rect(x, y, w, h), color(c))
    end
end

function ui.line(x, y, x2, y2, c, w)
    rl.draw_line_ex(v(x, y), v(x2, y2), w or 2, color(c))
end

function ui.dot(x, y, r, c)
    rl.draw_circle_v(v(x, y), r, color(c))
end

function ui.ring(x, y, r, c)
    rl.draw_circle_lines_v(v(x, y), r, color(c))
end

function ui.star(x, y, r, c)
    ui.line(x - r, y, x + r, y, c, 1.5)
    ui.line(x, y - r, x, y + r, c, 1.5)
    ui.dot(x, y, r * 0.28, c)
end

function ui.text(u, s, x, y, size, c, font, anchor, maxWidth)
    local f = u.fonts[font or "body"]
    local w = rl.measure_text_ex(f, s, size, 0).x
    if maxWidth and w > maxWidth then
        size = size * maxWidth / w
        w = maxWidth
    end
    rl.draw_text_ex(f, s, v(x - w * (anchor or 0), y), size, 0, color(c or ui.paper))
    return w
end

function ui.image(tex, x, y, w, h, sx, sy, sw, sh)
    rl.draw_texture_pro(
        tex,
        rect(sx or 0, sy or 0, sw or tex.width, sh or tex.height),
        rect(x, y, w, h),
        v(),
        0,
        rl.WHITE
    )
end

function ui.sky(u, time, light, horizon, x)
    rl.set_shader_value(u.sky, u.phase, string.pack("ffff", time, light, horizon, x), rl.SHADER_UNIFORM_VEC4)
    rl.begin_shader_mode(u.sky)
    rl.draw_rectangle(0, 0, 1600, 900, rl.WHITE)
    rl.end_shader_mode()
end

function ui.window(u, title, w, h)
    ui.box(0, 0, w, h, 0x7093afef, 19)
    ui.box(2, 2, w - 4, h - 4, ui.ink, 18)
    ui.box(2, 2, w - 4, 60, 0x1b2c47ff, 18)
    ui.box(2, 42, w - 4, 20, 0x1b2c47ff)
    for i, c in ipairs({ ui.coral, ui.gold, ui.ice }) do
        ui.dot(i * 23 + 10, 31, 6, c)
    end
    ui.text(u, title, w / 2, 15, 28, ui.paper, "mono", 0.5, w - 212)
end

-- Render the editor at its native resolution before entering the main framebuffer.
function ui.panel(u, id, w, h, draw)
    local rt = u.panels[id]
    if not rt then
        rt = target(w, h)
        u.panels[id] = rt
    end
    rl.begin_texture_mode(rt)
    rl.clear_background(rl.BLANK)
    draw(w, h)
    rl.end_texture_mode()
    return rt.texture
end

function ui.editor(hud, id, title, lines, size, gap)
    return ui.panel(hud, id, 1000, 594, function(width, height)
        ui.window(hud, title, width, height)
        ui.code(hud, lines, 34, 93, size, gap)
    end)
end

-- The six square icons share one strip inside a padded atlas.
local icon_index = { folder = 1, baursak = 2, aseprite = 3, famistudio = 4, blender = 5, typst = 6 }

function ui.icon(hud, name, x, y, size)
    local frame = hud.treeFrame
    local stride = frame.h
    local source_x = frame.x + (icon_index[name] - 1) * stride
    ui.image(hud.images.tree, x, y, size, size, source_x, frame.y, stride, stride)
end

-- At z=0 the default camera maps 100 logical pixels to one world unit.
function ui.world(x, y, z)
    return v3((x - 800) / 100, (450 - y) / 100, (z or 0) / 100)
end

-- Use the same four vertices for rendering and ray picking, including during transitions.
function ui.plane(u, tex, x, y, z, w, h, yaw, pitch)
    local sin_yaw, cos_yaw = math.sin(yaw), math.cos(yaw)
    local sin_pitch, cos_pitch = math.sin(pitch), math.cos(pitch)
    local function corner(i, j)
        local dx, dy = (i - 0.5) * w, (j - 0.5) * h
        return ui.world(
            x + dx * cos_yaw + dy * sin_pitch * sin_yaw,
            y + dy * cos_pitch,
            z - dx * sin_yaw + dy * sin_pitch * cos_yaw
        )
    end
    local tl, bl, br, tr = corner(0, 0), corner(0, 1), corner(1, 1), corner(1, 0)
    local right, down = rl.vector3_subtract(tr, tl), rl.vector3_subtract(bl, tl)
    local normal = rl.vector3_cross_product(down, right)
    -- Reverse the winding and the picking axis when viewing a panel from behind.
    if rl.vector_3dot_product(normal, rl.vector3_subtract(u.view.position, tl)) < 0 then
        tl, bl, br, tr = tr, br, bl, tl
        right = rl.vector3_negate(right)
    end
    local function vertex(p, i, j)
        rl.rl_tex_coord2f(i, j)
        rl.rl_vertex3f(p.x, p.y, p.z)
    end
    rl.rl_set_texture(tex.id)
    rl.rl_begin(rl.RL_QUADS)
    rl.rl_color4ub(255, 255, 255, 255)
    vertex(tl, 0, 1)
    vertex(bl, 0, 0)
    vertex(br, 1, 0)
    vertex(tr, 1, 1)
    rl.rl_end()
    rl.rl_set_texture(0)
    local ray = rl.get_screen_to_world_ray_ex(u.mouse, u.view, 1600, 900)
    local hit = rl.get_ray_collision_quad(ray, tl, bl, br, tr)
    if hit.hit then
        local delta = rl.vector3_subtract(hit.point, tl)
        return rl.vector_3dot_product(delta, right) * tex.width / rl.vector_3dot_product(right, right),
            rl.vector_3dot_product(delta, down) * tex.height / rl.vector_3dot_product(down, down)
    end
end

function ui.code(u, lines, x, y, size, gap, active)
    for i, line in ipairs(lines) do
        local top = y + (i - 1) * gap
        if active == i then
            ui.box(x - 8, top - 4, 690, gap, 0x244660ff, 6)
        end
        ui.text(u, tostring(i), x + 27, top, size * 0.83, 0x71879fff, "mono", 1)
        local left = x + 55
        while #line > 0 do
            local token = line:match('^"[^"]*"')
                or line:match("^[%w_]+")
                or line:match("^ +")
                or line:sub(1, 1)
            local tint = ui.paper
            if token:sub(1, 1) == '"' then
                tint = ui.gold
            elseif token == "local" or token == "function" or token == "end" or token == "return" then
                tint = ui.coral
            elseif token:match("^%a") then
                tint = ui.ice
            end
            left = left + ui.text(u, token, left, top, size, tint, "mono")
            line = line:sub(#token + 1)
        end
    end
end

return ui
