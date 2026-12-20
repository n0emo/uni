local rl = require("raylib")
local watcher = require("game.watcher")

local live = {}

local hotkeys = {
    [rl.KEY_F6] = "check",
    [rl.KEY_F7] = "report",
}

local function clear_game()
    local old = {}
    for name in pairs(package.loaded) do
        if name == "game" or (name:match("^game%.") and name ~= "game.watcher") then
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

local function reload_game()
    local old = clear_game()
    local ok, result = pcall(load_game)
    if ok then
        return result
    end

    -- Restore previous modules when a live edit has a syntax or load error.
    clear_game()
    for name, module in pairs(old) do
        package.loaded[name] = module
    end

    return nil, tostring(result)
end

-- Comparing the small Lua sources catches saves within the same clock tick.
local function lua_sources()
    local files = {}
    for path in fs.glob("baursak/game/**/*.lua") do
        files[#files + 1] = tostring(path)
        files[#files + 1] = path:read()
    end

    return table.concat(files, "\0")
end

local function extract_error(label, err)
    local text = tostring(err)
    local useful = text:match("ERROR:[^\n]+")
        or text:match("error:[^\n]+")
        or text:match("[^\n]+")
        or "build failed"

    return label .. ": " .. useful
end

local function has_running_asset_jobs(jobs)
    for name in pairs(jobs) do
        if name:match("^assets") then
            return true
        end
    end

    return false
end

local function draw_banner(message, is_error)
    local width = rl.get_screen_width()
    local line = message:match("game/([^\n]+%.lua:%d+:[^\n]*)")
        or message:match("[^\n]+")
        or "Error"

    local y = 48
    rl.draw_rectangle(0, y, width, 30, rl.get_color(0x0b0918e6))
    rl.draw_text(line:sub(1, 130), 18, y + 6, 17, is_error and rl.PINK or rl.SKYBLUE)
end

local function loop(startup)
    local jobs = {}
    local watch_state = watcher.new()
    local game, state, previous_lua
    local next_poll = 0
    local notice, expires = "", 0
    local problem = nil

    local function status(message, duration)
        print(message)
        notice = message
        expires = rl.get_time() + (duration or 3.0)
    end

    local function start_task(name, label)
        if jobs[name] then
            return
        end

        local ok, handle = pcall(run, name, {}, { async = true })
        if ok then
            jobs[name] = { handle = handle, label = label or name }
            status("Building " .. (label or name) .. "...")
        else
            problem = tostring(handle)
            print(problem)
        end
    end

    for name in (startup or ""):gmatch("[^, ]+") do
        assert(name ~= "demo", "demo cannot launch itself")
        start_task(name, name)
    end

    while not rl.window_should_close() do
        local now = rl.get_time()
        local force = rl.is_key_pressed(rl.KEY_F5)

        if force or now >= next_poll then
            next_poll = now + 0.2

            -- Poll Lua game code changes.
            local readable, current_lua = pcall(lua_sources)
            if not readable then
                problem = tostring(current_lua)
                previous_lua = nil
            elseif force or previous_lua ~= current_lua then
                previous_lua = current_lua
                local candidate, err = reload_game()
                if candidate then
                    game, problem = candidate, nil
                    status("Lua game code reloaded")
                else
                    problem = err
                    print(problem)
                end
            end

            -- Poll source asset changes and launch async baursak coroutines.
            if force then
                for _, spec in ipairs(watcher.pipelines) do
                    start_task(spec.task, spec.label)
                end
            else
                local ready = watcher.poll(watch_state, jobs)
                for _, spec in ipairs(ready) do
                    start_task(spec.task, spec.label)
                end
            end

            -- Pick up external asset rebuilds when no in-process asset job is running.
            if game and state and game.sync_assets and not has_running_asset_jobs(jobs) then
                local ok, reloaded, errs = pcall(game.sync_assets, state)
                if ok then
                    if errs and #errs > 0 then
                        problem = table.concat(errs, "; ")
                        print(problem)
                    elseif reloaded and #reloaded > 0 then
                        problem = nil
                        status("Hot-reloaded: " .. table.concat(reloaded, ", "))
                    end
                else
                    problem = tostring(reloaded)
                    print(problem)
                end
            end
        end

        for key, name in pairs(hotkeys) do
            if rl.is_key_pressed(key) then
                start_task(name, name)
            end
        end

        for name, job in pairs(jobs) do
            if not job.handle:is_running() then
                local ok, err = pcall(job.handle.wait, job.handle)
                jobs[name] = nil

                if ok then
                    problem = nil
                    if game and state and game.sync_assets then
                        local sync_ok, reloaded, errs = pcall(game.sync_assets, state)
                        if sync_ok and errs and #errs > 0 then
                            problem = table.concat(errs, "; ")
                            print(problem)
                        elseif sync_ok and reloaded and #reloaded > 0 then
                            status("Hot-reloaded: " .. table.concat(reloaded, ", "))
                        else
                            status(job.label .. " ready")
                        end
                    else
                        status(job.label .. " finished")
                    end
                else
                    problem = extract_error(job.label, err)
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

        if state and state.status then
            status(state.status)
            state.status = nil
        end

        if problem then
            draw_banner(problem, true)
        elseif now < expires then
            draw_banner(notice, false)
        end

        rl.end_drawing()

        -- Give bk a turn to poll sibling async tasks every frame.
        coroutine.yield()
    end

    for _, job in pairs(jobs) do
        job.handle:stop()
    end

    if game and state and game.unload then
        pcall(game.unload, state)
    end
end

function live.run(startup)
    rl.set_trace_log_level(rl.LOG_WARNING)
    rl.set_config_flags(rl.FLAG_MSAA_4X_HINT | rl.FLAG_WINDOW_RESIZABLE)
    rl.init_window(1280, 720, "Baursak 3D Live Demo")
    rl.set_target_fps(60)
    rl.init_audio_device()

    local ok, err = pcall(loop, startup)

    rl.close_audio_device()
    rl.close_window()

    if not ok then
        error(err)
    end
end

return live
