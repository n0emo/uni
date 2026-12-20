local watcher = {}

watcher.pipelines = {
    { task = "assets:models", label = "Blender models", patterns = { "assets/models/*.blend" } },
    { task = "assets:sprites", label = "Aseprite sprites", patterns = { "assets/sprites/*.aseprite", "assets/sprites/*.ase" } },
    { task = "assets:shaders", label = "GLSL shaders", patterns = { "assets/shaders/*.vs", "assets/shaders/*.fs", "assets/shaders/*.glsl" }, read_content = true },
    { task = "assets:audio", label = "FamiStudio audio", patterns = { "assets/audio/*.fms" } },
}

local function snapshot(spec)
    local entries = {}

    for path in fs.glob(spec.patterns) do
        local name = path.name
        if not name:match("^%.") and not name:match("^~") and not name:match("%.tmp$") then
            if spec.read_content then
                local ok, content = pcall(fs.read, path)
                if ok then
                    entries[#entries + 1] = tostring(path) .. ":" .. content
                end
            else
                local ok, info = pcall(fs.stat, path)
                if ok and info.is_file then
                    entries[#entries + 1] = string.format("%s:%.6f:%d", tostring(path), info.modified, info.size)
                end
            end
        end
    end

    table.sort(entries)
    return table.concat(entries, "\0")
end

function watcher.new()
    local state = {}

    for _, spec in ipairs(watcher.pipelines) do
        state[spec.task] = {
            spec = spec,
            applied = snapshot(spec),
            pending = nil,
            queued = false,
        }
    end

    return state
end

function watcher.poll(state, running_jobs)
    local ready = {}

    for _, spec in ipairs(watcher.pipelines) do
        local entry = state[spec.task]
        local current = snapshot(spec)

        if current ~= entry.applied then
            if entry.pending == current then
                entry.applied = current
                entry.pending = nil
                entry.queued = true
            else
                -- Wait one poll tick so external apps finish writing before export starts.
                entry.pending = current
            end
        else
            entry.pending = nil
        end

        if entry.queued and not running_jobs[spec.task] then
            entry.queued = false
            ready[#ready + 1] = spec
        end
    end

    return ready
end

return watcher
