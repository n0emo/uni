local rl = require("raylib")

-- 619 raylib, 146 raymath, 163 rlgl, 61 raygui functions in the pinned headers.
local count = 0
for name, value in pairs(rl) do
    if type(value) == "function" and name ~= "string" then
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

local length = rl.int.new()
local data = rl.load_codepoints("Lua", length)
assert(length:get(1) == 3 and rl.int.read(data, 2) == string.byte("u"))
rl.unload_codepoints(data)

assert(rl.gui_get_state() ~= nil)
assert(rl.rl_get_version() > 0)
assert(rl.text_format("%s %d", "test", 42) == "test 42")
print("raylib, raymath, raygui and rlgl passed")
