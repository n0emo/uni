# Build tools per language

Every migrated lab gets one real build tool for its language, and that tool is declared via
`tools.use(...)` (from root `baursak/tools.lua`) so `bk --doctor` inside the course directory
verifies every dependency and prints install hints for anything missing.

Check available shared tools in `baursak/tools.lua`. If a new tool is needed, add it to
`baursak/tools.lua` with OS install hints and SemVer check (when `--version` outputs strict
3-part SemVer), then run `bk --doctor` in the course directory to confirm it resolves.

## C / C++ — CMake + Ninja

`recipes.cmake()` automatically declares `"cmake"` and `"ninja"`. Course root `CMakeLists.txt`:

```cmake
cmake_minimum_required(VERSION 3.14)

project(programming-c)

add_subdirectory(lab-1)
add_subdirectory(lab-2)
```

`lab-1/CMakeLists.txt`:

```cmake
add_executable(lab-1 src/main.c)
target_link_libraries(lab-1 m)       # only when the lab uses <math.h>
```

For C++ set the standard per target: `target_compile_features(lab-1 PRIVATE cxx_std_17)`.
Qt labs additionally need `find_package(Qt6 REQUIRED COMPONENTS Widgets)`, `set(CMAKE_AUTOUIC
ON)` / `AUTOMOC` / `AUTORCC`, and a Qt6 tool entry in `baursak/tools.lua`.

Tasks (reuse the shared helper from root `baursak/recipes.lua`):

```lua
local recipes = require("recipes")

recipes.cmake()
```

`.gitignore`: `build/`, `reports/`.

## Rust — Cargo

```lua
local tools = require("tools")

tools.use("cargo")
```

Course root `Cargo.toml` as a workspace, one member per lab (the term-5 computer-graphics
pattern):

```toml
[workspace]
members = ["lab-1", "lab-2"]
resolver = "2"

[workspace.dependencies]
anyhow = "1"
```

`lab-1/Cargo.toml` uses `anyhow = { workspace = true }` for anything shared.

```lua
task("build", {
    description = "Build every lab",
    tools = { "cargo" },
    run = "cargo build --workspace",
})

task("run", {
    description = "Run one lab",
    args = { "num" },
    tools = { "cargo" },
    run = function(args)
        sh({ "cargo", "run", "-p", "lab-" .. args.num })
    end,
})
```

`.gitignore`: `target/`, `reports/`. Commit `Cargo.lock`.

## Python — uv

```lua
local tools = require("tools")

tools.use("uv")
```

`pyproject.toml` at the course root, labs as packages or plain scripts under `lab-N/`:

```toml
[project]
name = "computer-science"
version = "0.1.0"
requires-python = ">=3.13"
dependencies = ["numpy>=2.2", "matplotlib>=3.10"]

[dependency-groups]
dev = ["ipykernel>=6.29"]
```

```lua
task("sync", {
    description = "Install the Python environment",
    tools = { "uv" },
    cache = {
        inputs = { "pyproject.toml", "uv.lock" },
        outputs = { ".venv/pyvenv.cfg" },
    },
    run = "uv sync",
})

task("run", {
    description = "Run one lab",
    args = { "num" },
    depends = { "sync" },
    tools = { "uv" },
    run = function(args)
        sh({ "uv", "run", "lab-" .. args.num .. "/main.py" })
    end,
})
```

`.gitignore`: `.venv/`, `__pycache__/`, `reports/`. Commit `uv.lock`.

## Java — Maven

```lua
local tools = require("tools")

tools.use("java", "mvn")
```

Maven needs a JDK on `PATH`, so `java` is checked alongside `mvn` (add `"mvn"` to
`baursak/tools.lua` when introducing the first Maven course).

Multi-module build: a parent `pom.xml` at the course root listing one module per lab.

```xml
<project xmlns="http://maven.apache.org/POM/4.0.0">
  <modelVersion>4.0.0</modelVersion>

  <groupId>ru.pgups.uni</groupId>
  <artifactId>programming-java</artifactId>
  <version>1.0-SNAPSHOT</version>
  <packaging>pom</packaging>

  <modules>
    <module>lab-1</module>
    <module>lab-2</module>
  </modules>

  <properties>
    <maven.compiler.release>21</maven.compiler.release>
    <project.build.sourceEncoding>UTF-8</project.build.sourceEncoding>
  </properties>
</project>
```

`lab-1/pom.xml`, with the exec plugin configured so `mvn -pl lab-1 exec:java` needs no
`-Dexec.mainClass` on the command line:

```xml
<project xmlns="http://maven.apache.org/POM/4.0.0">
  <modelVersion>4.0.0</modelVersion>

  <parent>
    <groupId>ru.pgups.uni</groupId>
    <artifactId>programming-java</artifactId>
    <version>1.0-SNAPSHOT</version>
  </parent>

  <artifactId>lab-1</artifactId>

  <build>
    <plugins>
      <plugin>
        <groupId>org.codehaus.mojo</groupId>
        <artifactId>exec-maven-plugin</artifactId>
        <version>3.5.0</version>
        <configuration>
          <mainClass>ru.pgups.lab1.Main</mainClass>
        </configuration>
      </plugin>
    </plugins>
  </build>
</project>
```

Maven's standard layout applies: sources go to `lab-1/src/main/java/<package>/`, tests to
`lab-1/src/test/java/`, resources to `lab-1/src/main/resources/`. This is the one place the
repo's plain `lab-N/src/` convention gives way — listings in the report then read from the
full path:

```typ
#code-file(read("./src/main/java/ru/pgups/lab1/Main.java"), name: "Main.java")
```

```lua
task("build", {
    description = "Compile every lab",
    tools = { "java", "mvn" },
    run = "mvn -q compile",
})

task("test", {
    description = "Run every lab's tests",
    tools = { "java", "mvn" },
    run = "mvn -q test",
})

task("run", {
    description = "Run one lab",
    args = { "num" },
    tools = { "java", "mvn" },
    run = function(args)
        sh({ "mvn", "-q", "-pl", "lab-" .. args.num, "exec:java" })
    end,
})
```

`.gitignore`: `target/`, `reports/`. Maven writes a `target/` per module, so the single
top-level entry covers `lab-*/target/` too only if it is written `target/` without a leading
slash — keep it that way.

## Clojure — Leiningen

```lua
local recipes = require("recipes")
local tools = require("tools")

tools.use("java", "lein")
```

Leiningen has no workspace concept, so each lab keeps its own `project.clj` (this is how
`bachelors/term-5/programming-java` is laid out) and tasks use `{ cwd = "lab-" .. args.num }`
in `sh(...)`:

```lua
task("build-lab", {
    description = "Compile one lab",
    args = { "num" },
    tools = { "java", "lein" },
    run = function(args)
        sh({ "lein", "compile" }, { cwd = "lab-" .. args.num })
    end,
})

task("run", {
    description = "Run one lab",
    args = recipes.extra_arg_specs({ "num" }),
    tools = { "java", "lein" },
    run = function(args)
        local extra = recipes.collect_extra_args(args)

        if #extra > 0 then
            sh({ "lein", "run", "--", table.unpack(extra) }, { cwd = "lab-" .. args.num })
        else
            sh({ "lein", "run" }, { cwd = "lab-" .. args.num })
        end
    end,
})
```

A lab whose `project.clj` has `:main ^:skip-aot` compiles nothing under `lein compile`, so
that task only proves the project resolves; `lein run` or `lein test` actually loads the code.

`.gitignore`: `target/`, `reports/`.

## Other languages

| Language | Tool | `baursak/tools.lua` key |
| --- | --- | --- |
| Go | go modules | `"go"` |
| C# / .NET | `dotnet` | `"dotnet"` (or `recipes.dotnet()`) |
| Kotlin | Gradle | `"java"`, add `"gradle"` to `tools.lua` |
| Scala | sbt | `"java"`, add `"sbt"` to `tools.lua` |
| Zig | `zig build` | add `"zig"` to `tools.lua` |
| R | Rscript | add `"Rscript"` to `tools.lua` |
| Haskell | Cabal | add `"ghc"` / `"cabal"` to `tools.lua` |
| Node / web | npm or pnpm | add `"node"` / `"npm"` to `tools.lua` |

Pattern for any of them: one config file at the course root or per lab, a `build` task and a
`run <num>` task, `cache = { inputs = ..., outputs = ... }` where outputs are explicit, outputs
gitignored.

## When there is no viable build tool

WinAsm `.wap` projects, MASM-only assembly, .NET Framework `.sln`, MathCAD worksheets, Delphi
— these cannot be built on this machine. Do not fabricate a build:

- migrate the report only;
- leave the sources in place under `lab-N/src/` (still kebab-cased);
- add no build tool declaration and no build task for that course;
- note it in the commit body and in what you report back to the user.

The report still references the sources with `#code-file(read("./src/lab_1.asm"), name:
"lab_1.asm")` — listings work regardless of whether anything can compile them.
