local rl = require("raylib")
local assets = require("assets")

-- 619 raylib, 146 raymath, 163 rlgl, 61 raygui functions in the pinned headers.
local count = 0
for name, value in pairs(rl) do
    if type(value) == "function" and name ~= "string" and name ~= "baursak_meta" then
        count = count + 1
    end
end
assert(count == 989, "unexpected native API size: " .. count)

local point = rl.Vector2.new(3, 4)
assert(rl.vector2_length(point) == 5)
assert(rl.vector2_add(point, point).x == 6)

local collision = rl.Vector2.new()
assert(
    rl.check_collision_lines(
        point,
        rl.Vector2.new(),
        rl.Vector2.new(0, 4),
        rl.Vector2.new(3, 0),
        collision
    )
)
assert(collision.x == 1.5 and collision.y == 2)

local image = rl.gen_image_color(2, 2, rl.RED)
rl.image_resize(image, 5, 6)
assert(image.width == 5 and image.height == 6)
assert(rl.get_image_color(image, 1, 1).r == rl.RED.r)
rl.unload_image(image)

local bytes = rl.byte.array(3)
for i = 1, 3 do
    bytes:set(i, i)
end
assert(rl.compute_crc32(bytes, 3) == rl.compute_crc32("\1\2\3", 3))
assert(not pcall(bytes.get, bytes, 4))
assert(rl.matrix_to_float_v(rl.matrix_identity()).v[6] == 1)

-- Verify raymath MatrixMultiply(scale * rotate, translate) puts translation in m12..m14.
local sr = rl.matrix_multiply(rl.matrix_scale(2, 2, 2), rl.matrix_rotate_y(0))
local m = rl.matrix_multiply(sr, rl.matrix_translate(3, 4, 5))
local p = rl.vector3_transform(rl.Vector3.new(1, 0, 0), m)
assert(math.abs(p.x - 5) < 1e-4 and math.abs(p.y - 4) < 1e-4 and math.abs(p.z - 5) < 1e-4)

local length = rl.int.new()
local data = assert(rl.load_codepoints("Lua", length))
assert(length:get(1) == 3 and rl.int.read(data, 2) == string.byte("u"))
rl.unload_codepoints(data)

assert(rl.gui_get_state() ~= nil)
assert(rl.rl_get_version() > 0)
assert(rl.text_format("%s %d", "test", 42) == "test 42")

-- Check the generated API against the module actually loaded by this build.
local definitions = rl.baursak_meta()
assert(definitions:find("---@meta raylib", 1, true) == 1)
local fields = {}
for name in definitions:match("@class raylib%.Module\n(.*)"):gmatch("@field ([%w_]+) ") do
    fields[name] = true
end
for name in pairs(rl) do
    assert(fields[name], "missing raylib definition: " .. name)
end
assert(assets.baursak_meta():find("---@meta assets", 1, true) == 1)

-- Verify asset-pipeline Lua module bindings are exported.
assert(type(assets.aseprite) == "table" and type(assets.aseprite.atlas) == "function")
assert(type(assets.blender) == "table" and type(assets.blender.glb) == "function")
assert(type(assets.famistudio) == "table" and type(assets.famistudio.inspect) == "function")
assert(type(assets.famistudio.export) == "function")
assert(type(assets.glsl) == "table" and type(assets.glsl.validate) == "function")

-- Verify all game Lua modules load cleanly without opening a window.
for _, name in ipairs({
    "game",
    "game.assets",
    "game.audio",
    "game.scenes",
    "game.camera",
    "game.kitchen",
    "game.resonance",
    "game.scenes.examples",
    "game.hud",
    "game.launcher",
    "game.models",
    "game.scenes.stage",
    "game.shader",
    "game.sprite",
    "game.watcher",
}) do
    local mod = require(name)
    assert(type(mod) == "table", "Failed to load module: " .. name)
end

print("raylib, asset-pipeline and game modules passed")
