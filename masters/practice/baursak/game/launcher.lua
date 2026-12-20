local launcher = {}

local active_handles = {}

local function macos_command(kind, target)
    if kind == "blender" then
        return { "open", "-a", "Blender", target }
    elseif kind == "aseprite" then
        return { "open", "-a", "Aseprite", target }
    elseif kind == "famistudio" then
        return { "open", "-a", "FamiStudio", target }
    elseif kind == "shader" then
        local editor = os.getenv("VISUAL")
        if editor and editor ~= "" and has_cmd(editor) then
            return { editor, target }
        end
        return { "open", "-t", target }
    end

    return { "open", target }
end

local function linux_command(kind, target)
    if kind == "shader" then
        for _, editor in ipairs({ os.getenv("VISUAL") or "", "kate", "code", "gedit" }) do
            if editor ~= "" and has_cmd(editor) then
                return { editor, target }
            end
        end
    elseif kind == "blender" and has_cmd("blender") then
        return { "blender", target }
    elseif kind == "aseprite" then
        local path = os.getenv("ASEPRITE") or ((os.getenv("HOME") or "") .. "/AppImages/aseprite.appimage")
        if has_cmd("aseprite") then
            return { "aseprite", target }
        end
        if fs.exists(path) then
            return { path, target }
        end
    elseif kind == "famistudio" then
        local env_bin = os.getenv("FAMISTUDIO")
        if env_bin and env_bin ~= "" then
            return { env_bin, target }
        elseif has_cmd("FamiStudio") then
            return { "FamiStudio", target }
        end
    end

    return { "xdg-open", target }
end

local function build_command(kind, path)
    local target = tostring(fs.path(path):absolute())

    if is_plat("macos") then
        return macos_command(kind, target)
    elseif is_plat("windows") then
        return { "cmd", "/C", "start", "", target }
    end

    return linux_command(kind, target)
end

function launcher.poll()
    for i = #active_handles, 1, -1 do
        local handle = active_handles[i]
        if not handle:is_running() then
            pcall(handle.wait, handle)
            table.remove(active_handles, i)
        end
    end
end

function launcher.open(kind, path)
    if not fs.exists(path) then
        return false, "Missing file: " .. tostring(path)
    end

    local cmd = build_command(kind, path)
    local ok, handle = pcall(sh, cmd, {
        async = true,
        check = false,
        stdout = "null",
        stderr = "null",
    })

    if not ok then
        return false, tostring(handle)
    end

    active_handles[#active_handles + 1] = handle
    return true, nil
end

function launcher.cleanup()
    for i = #active_handles, 1, -1 do
        local handle = active_handles[i]
        if not handle:is_running() then
            pcall(handle.wait, handle)
            table.remove(active_handles, i)
        end
    end
end

return launcher
