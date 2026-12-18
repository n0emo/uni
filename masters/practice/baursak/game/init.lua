local rl = require("raylib")

local game = {}
local width = 960
local speed = 300

local ink = rl.get_color(0x100e2bff)
local violet = rl.get_color(0x392966ff)
local mauve = rl.get_color(0x775399ff)
local coral = rl.get_color(0xff627aff)
local gold = rl.get_color(0xffc457ff)
local ice = rl.get_color(0x81efffff)
local white = rl.get_color(0xfff4e3ff)

function game.new()
	return {
		x = 170,
		y = 266,
		time = 0,
		lives = 3,
		score = 0,
		shield = 0,
		objects = {
			{ x = 410, y = 266, star = true },
			{ x = 610, y = 155 },
			{ x = 775, y = 330, star = true },
			{ x = 945, y = 375 },
		},
	}
end

local function axis(negative, positive)
	return (rl.is_key_down(positive) and 1 or 0) - (rl.is_key_down(negative) and 1 or 0)
end

function game.update(s, dt)
	if rl.is_key_pressed(rl.KEY_R) then
		for k, v in pairs(game.new()) do
			s[k] = v
		end
	end
	if s.lives == 0 then
		return
	end

	s.time = s.time + dt
	s.shield = math.max(0, s.shield - dt)
	local dx = axis(rl.KEY_LEFT, rl.KEY_RIGHT)
	local dy = axis(rl.KEY_UP, rl.KEY_DOWN)
	local step = speed * dt / math.max(1, math.sqrt(dx * dx + dy * dy))
	s.x = math.max(35, math.min(width - 35, s.x + dx * step))
	s.y = math.max(88, math.min(462, s.y + dy * step))

	for _, item in ipairs(s.objects) do
		item.x = item.x - dt * math.min(410, 165 + s.score * 5)

		local radius = item.star and 30 or 37
		if (s.x - item.x) ^ 2 + (s.y - item.y) ^ 2 < radius ^ 2 then
			if item.star then
				s.score = s.score + 1
			elseif s.shield == 0 then
				s.lives = s.lives - 1
				s.shield = 1.3
			end
			item.x = -50
		end

		if item.x < -40 then
			item.x = width + 35
			for _, other in ipairs(s.objects) do
				if other ~= item then
					item.x = math.max(item.x, other.x + 185)
				end
			end
			item.y = math.random(100, 440)
			item.star = math.random() < 0.5
		end
	end
end

local function sky(t)
	rl.draw_rectangle_gradient_v(0, 0, width, 495, ink, violet)

	for i = 1, 95 do
		local size = 1 + i % 3
		local x = (i * 137 + i * i * 19 - t * size * 17) % width
		local y = 58 + i * i * 31 % 424
		rl.draw_rectangle(math.floor(x), y, size, size, size == 3 and white or mauve)
	end

	-- A ringed planet behind the flight path.
	rl.draw_circle(770, 202, 105, mauve)
	rl.draw_circle(770, 202, 101, violet)
	rl.draw_circle(750, 187, 80, mauve)
	rl.draw_circle(724, 160, 16, violet)
	rl.draw_circle(777, 138, 8, violet)
	rl.draw_circle(751, 221, 12, violet)
	rl.draw_line_ex(rl.Vector2.new(628, 250), rl.Vector2.new(917, 155), 8, mauve)
	rl.draw_line_ex(rl.Vector2.new(628, 242), rl.Vector2.new(917, 147), 3, violet)

	for i = 0, 16 do
		local x = (i * 68 - t * 38) % 1156 - 90
		rl.draw_circle(math.floor(x), 512 + i % 4 * 13, 78, ink)
	end
end

local function ship(x, y, t)
	local flame = 17 + math.floor(6 * math.sin(t * 27))
	rl.draw_rectangle(x - 20 - flame, y - 4, flame, 8, coral)
	rl.draw_rectangle(x - 29, y - 2, 12, 4, gold)
	rl.draw_rectangle(x - 20, y - 17, 9, 34, coral)
	rl.draw_rectangle(x - 12, y - 13, 11, 26, coral)
	rl.draw_rectangle(x - 19, y - 8, 36, 16, white)
	rl.draw_rectangle(x + 17, y - 5, 7, 10, white)
	rl.draw_rectangle(x - 5, y - 11, 16, 11, ink)
	rl.draw_rectangle(x - 2, y - 9, 11, 7, ice)
	rl.draw_rectangle(x - 13, y + 5, 18, 4, mauve)
end

local function pickup(x, y, t)
	local size = 16 + math.floor(2 * math.sin(5 * t))
	rl.draw_rectangle(x - 3, y - size, 6, size * 2, gold)
	rl.draw_rectangle(x - size, y - 3, size * 2, 6, gold)
	rl.draw_poly(rl.Vector2.new(x, y), 4, 12, 0, gold)
	rl.draw_poly(rl.Vector2.new(x, y), 4, 7, 0, white)
end

local function rock(x, y, t)
	local pos = rl.Vector2.new(x, y)
	rl.draw_poly(pos, 7, 28, t * 40, coral)
	rl.draw_poly(pos, 7, 24, t * 40, ink)
	rl.draw_circle(x - 6, y - 7, 7, mauve)
	rl.draw_circle(x + 9, y + 5, 5, mauve)
	rl.draw_circle(x - 7, y + 12, 3, mauve)
end

function game.draw(s)
	sky(s.time)
	for _, item in ipairs(s.objects) do
		local draw = item.star and pickup or rock
		draw(math.floor(item.x), item.y, s.time)
	end

	if math.floor(s.shield * 10) % 2 == 0 then
		ship(math.floor(s.x), math.floor(s.y), s.time)
	end

	rl.draw_rectangle(0, 0, width, 58, ink)
	rl.draw_text("STAR SKIFF", 24, 15, 30, ice)
	rl.draw_text("CATCH THE STARS    /    DODGE THE ROCKS", 250, 22, 16, white)
	rl.draw_text(("STARS  %03d"):format(s.score), 665, 20, 20, gold)
	for i = 1, 3 do
		rl.draw_rectangle(821 + i * 26, 22, 20, 14, i <= s.lives and coral or violet)
	end

	rl.draw_rectangle(0, 495, width, 45, ink)
	rl.draw_text("ARROWS  Move      R  Restart", 24, 510, 16, white)
	rl.draw_text("F5  Reload      F6  Check      F7  Report      ESC  Exit", 433, 510, 16, ice)

	if s.lives == 0 then
		rl.draw_rectangle(275, 205, 410, 125, ink)
		rl.draw_text("FLIGHT OVER", 353, 223, 40, coral)
		rl.draw_text("Press R to fly again", 379, 282, 20, white)
	end
end

return game
