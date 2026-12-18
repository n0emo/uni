---Shared repository tool catalog and deduplicated registration helpers.
local M = {}

local declared = {}

---Create a custom doctor probe checking whether a Rust target is installed via rustup.
---@param target string
---@return fun(): boolean
local function rust_target_check(target)
    return function()
        local result = sh({ "rustup", "target", "list", "--installed" }, { capture = true, check = false })
        if not result.ok or not result.stdout then
            return false
        end

        local normalized = "\n" .. result.stdout:gsub("\r\n", "\n") .. "\n"
        return normalized:find("\n" .. target .. "\n", 1, true) ~= nil
    end
end

---Known tools with optional SemVer checks, custom probes, and OS install hints.
---@type table<string, ToolOptions>
M.catalog = {
    cmake = {
        version = ">=3.14.0",
        install = {
            linux = "sudo pacman -S cmake  # or see https://cmake.org/download/",
            macos = "brew install cmake",
            windows = "winget install Kitware.CMake",
        },
    },

    ninja = {
        version = ">=1.11.0",
        install = {
            linux = "sudo pacman -S ninja",
            macos = "brew install ninja",
            windows = "winget install Ninja-build.Ninja",
        },
    },

    typst = {
        version = ">=0.15.0",
        install = {
            linux = "sudo pacman -S typst  # or: cargo install --locked typst-cli",
            macos = "brew install typst",
            windows = "winget install Typst.Typst",
        },
    },

    typstyle = {
        version = ">=0.15.0",
        install = {
            linux = "sudo pacman -S typstyle  # or: cargo install --locked typstyle",
            macos = "brew install typstyle",
            windows = "cargo install --locked typstyle",
        },
    },

    tinymist = {
        version = ">=0.15.0",
        install = {
            linux = "sudo pacman -S tinymist  # or: cargo install --locked tinymist-cli",
            macos = "brew install tinymist",
            windows = "winget install Myriad-Dreamin.Tinymist",
        },
    },

    uv = {
        version = ">=0.9.0",
        install = {
            linux = "sudo pacman -S uv  # or: curl -LsSf https://astral.sh/uv/install.sh | sh",
            macos = "brew install uv",
            windows = "winget install astral-sh.uv",
        },
    },

    dotnet = {
        version = ">=10.0.0",
        install = {
            linux = "sudo pacman -S dotnet-sdk",
            macos = "brew install --cask dotnet-sdk",
            windows = "winget install Microsoft.DotNet.SDK.10",
        },
    },

    pandoc = {
        install = {
            linux = "sudo pacman -S pandoc",
            macos = "brew install pandoc",
            windows = "winget install JohnMacFarlane.Pandoc",
        },
    },

    miniserve = {
        version = ">=0.28.0",
        install = {
            linux = "sudo pacman -S miniserve  # or: cargo install miniserve",
            macos = "brew install miniserve",
            windows = "cargo install miniserve",
        },
    },

    gleam = {
        install = {
            linux = "sudo pacman -S gleam",
            macos = "brew install gleam",
            windows = "scoop install gleam",
        },
    },

    watchexec = {
        version = ">=2.0.0",
        install = {
            linux = "sudo pacman -S watchexec  # or: cargo install watchexec-cli",
            macos = "brew install watchexec",
            windows = "winget install watchexec.watchexec",
        },
    },

    latexmk = {
        install = {
            linux = "sudo pacman -S texlive-xetex texlive-latexextra texlive-fontsextra texlive-binextra",
            macos = "brew install --cask mactex-no-gui",
            windows = "Install TeX Live from https://tug.org/texlive/windows.html",
        },
    },

    xelatex = {
        install = {
            linux = "sudo pacman -S texlive-xetex texlive-latexextra texlive-fontsextra",
            macos = "brew install --cask mactex-no-gui",
            windows = "Install TeX Live from https://tug.org/texlive/windows.html",
        },
    },

    cargo = {
        version = ">=1.80.0",
        install = {
            linux = "curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh",
            macos = "curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh",
            windows = "winget install Rustlang.Rustup",
        },
    },

    rustup = {
        install = {
            linux = "curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh",
            macos = "curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh",
            windows = "winget install Rustlang.Rustup",
        },
    },

    ["wasm32-unknown-unknown"] = {
        check = rust_target_check("wasm32-unknown-unknown"),
        install = "rustup target add wasm32-unknown-unknown",
    },

    ["x86_64-pc-windows-gnu"] = {
        check = rust_target_check("x86_64-pc-windows-gnu"),
        install = "rustup target add x86_64-pc-windows-gnu",
    },

    trunk = {
        install = "cargo install --locked trunk",
    },

    stylance = {
        install = "cargo install --locked stylance-cli",
    },

    java = {
        install = {
            linux = "sudo pacman -S jdk21-openjdk",
            macos = "brew install --cask temurin@21",
            windows = "winget install EclipseAdoptium.Temurin.21.JDK",
        },
    },

    javac = {
        install = {
            linux = "sudo pacman -S jdk21-openjdk",
            macos = "brew install --cask temurin@21",
            windows = "winget install EclipseAdoptium.Temurin.21.JDK",
        },
    },

    jar = {
        install = {
            linux = "sudo pacman -S jdk21-openjdk",
            macos = "brew install --cask temurin@21",
            windows = "winget install EclipseAdoptium.Temurin.21.JDK",
        },
    },

    lein = {
        install = {
            linux = "sudo pacman -S leiningen",
            macos = "brew install leiningen",
            windows = "scoop install leiningen",
        },
    },

    plantuml = {
        install = {
            linux = "sudo pacman -S plantuml",
            macos = "brew install plantuml",
            windows = "winget install PlantUML.PlantUML",
        },
    },

    go = {
        install = {
            linux = "sudo pacman -S go",
            macos = "brew install go",
            windows = "winget install GoLang.Go",
        },
    },

    docker = {
        install = {
            linux = "sudo pacman -S docker docker-compose",
            macos = "brew install --cask docker",
            windows = "winget install Docker.DockerDesktop",
        },
    },

    julia = {
        version = ">=1.11.0",
        install = {
            linux = "curl -fsSL https://install.julialang.org | sh",
            macos = "curl -fsSL https://install.julialang.org | sh",
            windows = "winget install Julialang.Juliaup",
        },
    },

    ngspice = {
        install = {
            linux = "sudo pacman -S ngspice",
            macos = "brew install ngspice",
            windows = "https://ngspice.sourceforge.io/download.html",
        },
    },

    ["c++"] = {
        install = {
            linux = "sudo pacman -S gcc",
            macos = "xcode-select --install",
            windows = "Install Visual Studio C++ Build Tools",
        },
    },

    ["x86_64-w64-mingw32-gcc"] = {
        install = {
            linux = "sudo pacman -S mingw-w64-gcc",
            macos = "brew install mingw-w64",
            windows = "Not required on Windows",
        },
    },

    wine = {
        install = {
            linux = "sudo pacman -S wine",
            macos = "brew install --cask wine-stable",
            windows = "Not required on Windows",
        },
    },

    cl = {
        install = "Install Visual Studio C++ Build Tools and run from a Developer Command Prompt",
    },
}

---Declare one or more catalog tools for `bk --doctor`, ignoring duplicates.
---@param ... string
function M.use(...)
    for i = 1, select("#", ...) do
        local name = select(i, ...)

        if not declared[name] then
            local spec = M.catalog[name]
            assert(spec, "unknown tool: " .. tostring(name))
            tool(name, spec)
            declared[name] = true
        end
    end
end

return M
