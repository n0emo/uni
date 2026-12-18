local rl = require("raylib")

local live = {}
local hotkeys = {
    [rl.KEY_F6] = "check",
    [rl.KEY_F7] = "report",
}

local function clear_game()
    local old = {}
    for name in pairs(package.loaded) do
        if name == "game" or name:match("^game%.") then
            old[name] = package.loaded[name]
            package.loaded[name] = nil
        end
    end
    return old
end

local function load_game()
    local game = require("game")
    for _, method in ipairs({ "new", "update", "draw" }) do
        assert(type(game[method]) == "function", "Missing game." .. method)
    end
    return game
end

local function reload()
    local old = clear_game()
    local ok, result = pcall(load_game)
    if ok then
        return result
    end

    -- A failed import may already have populated some submodules.
    clear_game()
    for name, module in pairs(old) do
        package.loaded[name] = module
    end
    return nil, tostring(result)
end

-- Comparing the small Lua sources also catches saves within one clock tick.
local function sources()
    local files = {}
    for path in fs.glob("baursak/game/**/*.lua") do
        files[#files + 1] = tostring(path)
        files[#files + 1] = path:read()
    end
    return table.concat(files, "\0")
end

local function loop(startup)
    local jobs = {}
    local game, state, previous
    local next_poll = 0
    local notice, expires = "", 0
    local problem

    local function status(message)
        print(message)
        notice = message
        expires = rl.get_time() + 2
    end

    local function start(name)
        if jobs[name] then
            return
        end

        local ok, handle = pcall(run, name, {}, { async = true })
        if ok then
            jobs[name] = handle
            status(name .. " started")
        else
            status(tostring(handle))
        end
    end

    for name in startup:gmatch("[^, ]+") do
        assert(name ~= "demo", "demo cannot launch itself")
        start(name)
    end

    while not rl.window_should_close() do
        local now = rl.get_time()
        local force = rl.is_key_pressed(rl.KEY_F5)
        if force or now >= next_poll then
            next_poll = now + 0.2
            local readable, current = pcall(sources)
            if not readable then
                problem = tostring(current)
                previous = nil
            elseif force or previous ~= current then
                previous = current
                local candidate, err = reload()
                if candidate then
                    game, problem = candidate, nil
                    status("Game loaded")
                else
                    problem = err
                    print(problem)
                end
            end
        end

        for key, name in pairs(hotkeys) do
            if rl.is_key_pressed(key) then
                start(name)
            end
        end
        for name, handle in pairs(jobs) do
            if not handle:is_running() then
                local ok, err = pcall(handle.wait, handle)
                jobs[name] = nil
                status(ok and (name .. " finished") or (name .. " failed"))
                if not ok then
                    print(err)
                end
            end
        end

        rl.begin_drawing()
        rl.clear_background(rl.BLACK)
        if game then
            local ok, err = pcall(function()
                state = state or game.new()
                game.update(state, math.min(rl.get_frame_time(), 0.05))
                game.draw(state)
            end)
            if not ok then
                game, problem = nil, tostring(err)
                print(problem)
            end
        end

        if problem or now < expires then
            local message = problem or notice
            local line = message:match("game/([^\n]+%.lua:%d+:[^\n]*)")
                or message:match("[^\n]+")
                or "Lua error"
            rl.draw_rectangle(0, 463, 960, 32, rl.BLACK)
            rl.draw_text(line:sub(1, 90), 18, 470, 18, problem and rl.PINK or rl.SKYBLUE)
        end
        rl.end_drawing()

        -- Give bk a turn to poll sibling tasks, even when no keys were pressed.
        coroutine.yield()
    end

    for _, handle in pairs(jobs) do
        handle:stop()
    end
end

function live.run(startup)
    rl.init_window(960, 540, "Star Skiff  /  Baursak")
    rl.set_target_fps(60)

    local ok, err = pcall(loop, startup)
    rl.close_window()
    if not ok then
        error(err)
    end
end

return live
