local rl = require("raylib")
local assets = require("game.assets")
local audio = require("game.audio")
local ui = require("game.hud")
local launcher = require("game.launcher")
local scene = require("game.scene")
local sprite = require("game.sprite")
local chapters = require("game.chapters")
local examples = require("game.examples")

local camera = require("game.camera")
local game = {}
local last = { 4, 2, 3, 2, 1, examples.last, 0 }
local titles = {
	"",
	"Рабочее пространство",
	"Граф задач",
	"Работа с ВМ Lua",
	"Горячая перезагрузка",
	"Проекты",
	"",
}
local buttons = {
	"Загрузить спрайты",
	"Загрузить музыку",
	"Загрузить 3D-модели",
	"Включить шейдеры",
}
local pipelines = {
	blender = { "scene.blend", "assets:models", "GLB" },
	aseprite = { "mascot.aseprite", "assets:sprites", "PNG + JSON" },
	famistudio = { "demo.fms", "assets:audio", "OGG + WAV" },
	shader = { "common.glsl", "assets:shaders", "GLSL" },
}

local function music(s)
	local a = s.assets.audio
	if not a then
		return
	end
	audio.level(a, s.page ~= 1 and s.page ~= 5)
	local mute = s.muted or s.page == 1 and s.step < 2
	if a.muted ~= mute then
		audio.toggle_mute(a)
	end
end

function game.go(s, page, step)
	if page < 1 or page > 7 then
		return
	end
	local old = s.page
	s.sameExample = page == 6 and old == 6 and examples.sameProject(s.step, step)
	s.page, s.step, s.age = page, step, 0
	s.hovered, s.ui.hot = nil, nil
	if old ~= page then
		s.camera = camera.new(page)
		s.flow = nil
		s.source = "shader"
	end
	assets.ensure(s.assets, page == 1 and step or 4)
	if page == 7 then
		sprite.tag(s.assets.sprite, "Wave")
	elseif old == 7 then
		sprite.tag(s.assets.sprite, "Idle")
	end
	music(s)
	if page == 5 and step == 1 then
		s.flow = { age = 0, mode = "preview", kind = s.source }
	elseif page == 5 then
		s.flow = nil
	end
end
function game.advance(s, dir)
	local page, n = s.page, s.step + dir
	if n > last[page] then
		page, n = page + 1, 0
	elseif n < 0 then
		page, n = page - 1, last[page - 1]
	end
	game.go(s, page, n)
end

function game.new()
	local s = { time = 0, age = 0, assets = assets.load(), ui = ui.load(), rmb_drag = 0, muted = false }
	game.go(s, 1, 0)
	return s
end

function game.event(s, task, mode)
	if not s or s.page ~= 5 then
		return
	end
	for kind, p in pairs(pipelines) do
		if p[2] == task then
			local flow = s.flow
			if mode == "start" or not flow or flow.kind ~= kind then
				flow = { kind = kind, age = 0 }
				s.flow = flow
			end
			flow.mode = mode
		end
	end
end

function game.sync_assets(s)
	local reloaded, errors = assets.sync(s.assets)
	for _, kind in ipairs(reloaded) do
		game.event(s, "assets:" .. kind, "done")
		if kind == "sprites" then
			local old = s.ui.images.tree
			local tree = rl.load_texture("build/assets/sprites/tree.png")
			if rl.is_texture_valid(tree) then
				s.ui.treeFrame = ui.tree_frame()
				s.ui.images.tree = tree
				rl.unload_texture(old)
			end
		end
	end
	if #reloaded > 0 then
		music(s)
		audio.play_sfx(s.assets.audio, "reload")
	end
	return reloaded, errors
end

function game.unload(s)
	assets.unload(s.assets)
	ui.unload(s.ui)
	launcher.cleanup()
end
local function live_input(s)
	local cam = camera.view(s.camera)
	s.hovered = scene.pick(cam, s.assets, s.time, s.hovered and s.hovered.id, s.ui.mouse)
	local item = s.hovered
	if s.ui.mouse.y < 133 then
		s.hovered = nil
		item = nil
	end
	if item and rl.is_mouse_button_pressed(rl.MOUSE_BUTTON_LEFT) then
		s.source = item.app_kind
		s.flow = nil
		local ok, err = launcher.open(item.app_kind, item.source)
		if not ok then
			s.status = "Ошибка запуска  /  " .. tostring(err)
		end
	elseif item and rl.is_mouse_button_released(rl.MOUSE_BUTTON_RIGHT) and s.rmb_drag < 6 then
		if item.use_atlas then
			sprite.next_animation(s.assets.sprite)
		elseif item.speaker then
			s.muted = not s.muted
			music(s)
		end
	end
	if
		rl.is_key_pressed(rl.KEY_S)
		and (
			rl.is_key_down(rl.KEY_LEFT_CONTROL)
			or rl.is_key_down(rl.KEY_LEFT_SUPER)
			or rl.is_key_down(rl.KEY_RIGHT_CONTROL)
			or rl.is_key_down(rl.KEY_RIGHT_SUPER)
		)
	then
		game.go(s, 5, 1)
	end
end

function game.update(s, dt)
	s.time, s.age = s.time + dt, s.age + dt
	if s.flow then
		s.flow.age = s.flow.age + dt
	end
	launcher.poll()
	audio.update(s.assets.audio)
	sprite.update(s.assets.sprite, dt)
	local hot = s.ui.hot
	ui.viewport(s.ui)
	camera.update(s, dt)
	local key = rl.is_key_pressed
	if key(rl.KEY_F11) then
		rl.toggle_borderless_windowed()
	end
	if key(rl.KEY_M) then
		s.muted = not s.muted
		music(s)
	end
	if key(rl.KEY_N) then
		audio.next_music(s.assets.audio)
		music(s)
	end
	if key(rl.KEY_TAB) then
		sprite.next_animation(s.assets.sprite)
	end
	for i = 1, 7 do
		if key(rl.KEY_ONE + i - 1) then
			game.go(s, i, 0)
			return
		end
	end
	if key(rl.KEY_HOME) then
		game.go(s, 1, 0)
	elseif key(rl.KEY_END) then
		game.go(s, 7, 0)
	elseif key(rl.KEY_LEFT) or key(rl.KEY_BACKSPACE) or key(rl.KEY_PAGE_UP) then
		game.advance(s, -1)
	elseif key(rl.KEY_RIGHT) or key(rl.KEY_ENTER) or key(rl.KEY_SPACE) or key(rl.KEY_PAGE_DOWN) then
		game.advance(s, 1)
	elseif hot and rl.is_mouse_button_pressed(rl.MOUSE_BUTTON_LEFT) then
		if hot == "next" then
			game.advance(s, 1)
		elseif hot == "prev" then
			game.advance(s, -1)
		elseif hot == "mascot" then
			sprite.next_animation(s.assets.sprite)
		elseif hot == "file" then
			game.go(s, 2, 1)
		elseif hot:match("^port") then
			game.go(s, 4, tonumber(hot:sub(-1)) - 1)
		elseif hot:match("^example%d+$") then
			game.go(s, 6, tonumber(hot:sub(8)))
		elseif hot == "save" then
			game.go(s, 5, 1)
		end
	elseif s.page == 5 then
		live_input(s)
	end
end

local function flow(s)
	local u = s.ui
	local f = s.flow
	local p = pipelines[f and f.kind or s.hovered and s.hovered.app_kind or s.source]
	local stages = { "Ctrl + S", p[1], p[2], p[3], "raylib" }
	local age = f and f.age or -1
	local phase = math.min(f and f.mode == "start" and 2 or 4, age * 1.2)
	if f and f.mode == "error" then
		phase = 2
	end
	ui.line(164, 745, 1436, 745, 0x4c698cff, 3)
	if phase >= 0 then
		ui.line(164, 745, 164 + 318 * phase, 745, ui.ice, 4)
		ui.star(164 + 318 * phase, 745, 14, ui.gold)
	end
	for i, name in ipairs(stages) do
		local x = 164 + (i - 1) * 318
		local c = i <= phase + 1 and ui.ice or ui.blue
		if i == 1 and ui.hit(u, "save", 49, 722, 226, 86) then
			c = ui.gold
		end
		ui.dot(x, 745, 8, c)
		ui.text(u, name, x, 767, 27, c, "mono", 0.5)
	end
	if f and f.mode ~= "preview" then
		local msg = ({
			start = "Сборка",
			done = "Обновлено",
			cached = "Без изменений",
			error = "Ошибка",
		})[f.mode]
		ui.text(u, msg, 800, 819, 28, ui.gold, "body", 0.5)
	end
end

local function arrow(u, x, dir, id)
	local on = ui.hit(u, id, x - 32, 810, 64, 68)
	local c = on and ui.gold or ui.blue
	ui.line(x - 12 * dir, 844, x + 12 * dir, 844, c, 3)
	ui.line(x, 832, x + 12 * dir, 844, c, 3)
	ui.line(x, 856, x + 12 * dir, 844, c, 3)
end

function game.draw(s)
	local u = s.ui
	u.view = camera.view(s.camera)
	chapters.prepare(s)
	if s.page == 6 then
		examples.prepare(s)
	end
	rl.begin_texture_mode(u.canvas)
	rl.clear_background(ui.color(ui.ink))
	if s.page == 1 or s.page == 7 then
		scene.intro(s)
		if s.page == 1 and s.step < 4 then
			local y = s.step == 0 and 402 or 753
			local on = ui.hit(u, "next", 571, y, 458, 96)
			ui.box(571, y, 458, 96, on and ui.paper or ui.gold, 48)
			ui.text(u, buttons[s.step + 1], 800, y + 24, 41, ui.ink, "body", 0.5, 403)
		end
	else
		ui.sky(u, s.time, 0.48, 0.06, 0.815)
		ui.box(0, 0, 1600, 900, 0x06112465)
		if s.page == 5 then
			scene.draw(s)
			flow(s)
		elseif s.page == 6 then
			examples.draw(s)
		else
			chapters.draw(s)
		end
		-- Keep the title and mascot legible when the camera flies close to a panel.
		if s.camera.moved then
			ui.box(0, 0, 1600, 133, 0x080f22e8)
			if u.mouse.y < 133 then
				u.hot = nil
			end
		end
		ui.text(u, ("0%d"):format(s.page), 70, 58, 39, ui.gold, "mono")
		ui.text(u, titles[s.page], 154, 49, 50, ui.paper, "display")
		local sp = s.assets.sprite
		local frame = sprite.current_frame(sp)
		if frame then
			ui.hit(u, "mascot", 1298, 40, 72, 72)
			ui.image(sp.texture, 1298, 40, 72, 72, frame.x, frame.y, frame.w, frame.h)
		end
		ui.text(u, "Baursak", 1528, 61, 31, ui.blue, "display", 1)
		ui.line(70, 132, 1530, 132, 0x607a984d, 1.5)
	end
	if s.page > 1 or s.step == 4 then
		arrow(u, 88, -1, "prev")
		if s.page < 7 then
			arrow(u, 1512, 1, "next")
		end
	end
	rl.end_texture_mode()
	ui.present(u, u.dest)
	rl.set_mouse_cursor((u.hot or s.hovered) and rl.MOUSE_CURSOR_POINTING_HAND or rl.MOUSE_CURSOR_DEFAULT)
end
return game
