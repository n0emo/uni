#let notes = (
  (
    title: [Title],
    time: [0:00–0:20],
    body: [
      Good afternoon. My name is Albert, and today I will present Baursak, a task runner powered by
      Lua. It is the software engineering project I built during my university internship, written
      in Rust with an embedded Lua five-point-five interpreter, and driven from the command line by
      a tool called bk.
    ],
  ),
  (
    title: [Meet Baursak],
    time: [0:20–0:50],
    body: [
      Baursak is named after the Kazakh fried dough balls, and its motto is "Tasty tasks written in
      Lua". The picture shows the idea: baursaks floating above Rust gears, under a Lua moon. It is
      a single Rust binary with no dependencies, and Lua is built into it. It replaces brittle
      build scripts with real code. It is open source under the MIT license, and the repository is
      github dot com slash jedragons slash baursak.
    ],
  ),
  (
    title: [Why Lua? The task runner dilemma],
    time: [0:50–1:25],
    body: [
      Why another task runner? Existing tools sit at two extremes. Runners such as mise and just
      use their own small languages. They are concise for simple commands, but as soon as you need
      conditionals, loops, error handling or shared helpers, you hit the walls of the DSL. On the
      other side, Grunt, Node and Python scripts are real programming languages, but every machine
      needs the runtime, a package manager, a lockfile and matching versions. Baursak takes the
      middle road: a real scriptable language, with a tiny virtual machine of a few hundred
      kilobytes, fast startup, no external dependencies, and modules through require.
    ],
  ),
  (
    title: [Why Rust, mlua and Tokio?],
    time: [1:25–2:00],
    body: [
      Three technology choices make this possible. Rust, in edition 2024, gives a single static
      binary, and its ownership model prevents whole classes of bugs. Errors are reported with
      structured diagnostics through thiserror. The mlua crate, version zero-point-twelve, binds
      Rust and Lua safely. We enable Lua five-point-five, the vendored build, async and serde, so
      values are converted automatically and no system Lua is needed. Finally, Tokio runs
      dependencies concurrently and gives us non-blocking process input and output.
    ],
  ),
  (
    title: [Defining tasks],
    time: [2:00–2:40],
    body: [
      A task can be defined in three ways. A shell string is the shortest form, with substitution
      such as variable-colon-default, and a triple-dash comment becomes its description. A Lua
      function receives its arguments and can call sh, run another task, check the platform with
      is_plat, or test for a command with has_cmd. A table task adds parallel depends, arguments, a
      working directory, and can be marked private for helpers. For comfort, bk dash dash list shows
      the descriptions, and bk dash dash definitions generates type stubs for the Lua language
      server. Baursak finds its file in ancestor directories and loads modules from the baursak
      folder.
    ],
  ),
  (
    title: [Content-addressed caching],
    time: [2:40–3:20],
    body: [
      Baursak caches tasks by content. On a build task you declare inputs, outputs and environment
      variables. When the task runs, Baursak expands the input globs, adds the arguments, the
      selected environment and the platform context, and computes a deterministic BLAKE3 digest.
      Then it checks the manifest in the dot-baursak cache directory. On a hit, the task is skipped
      in zero milliseconds and the outputs are verified. On a miss, it runs the task and saves the
      new digest. Because we hash content and not modification times, a git checkout or clock drift
      never causes a false rebuild, and it works well with parallel dependencies.
    ],
  ),
  (
    title: [Internals I: embedding Lua and TaskMap],
    time: [3:20–3:55],
    body: [
      Now a look inside. The workspace module walks ancestor directories to build a task tree and
      sets package path for local modules. The taskfile module creates a sandboxed Lua five-point-five
      virtual machine for each taskfile, using the safe standard libraries, stores the taskfile in
      the app data, and registers the builtins: task, sh, run, is_plat, has_cmd and assert_cmd. It
      even reads triple-dash doc comments by inspecting the Lua stack. The task module keeps tasks
      in a TaskMap, a shared, locked vector that preserves definition order, so the first public
      task becomes the default. Each task is a shell command, a function or nothing.
    ],
  ),
  (
    title: [Internals II: coroutines and stdlib],
    time: [3:55–4:40],
    body: [
      A function task runs as a Lua coroutine converted into an async Rust future. That lets sh,
      run and io.popen call async Rust while the Lua code looks synchronous. Parallel dependencies
      run together with try_join_all. A tricky problem is the working directory: changing the
      process directory would cause races. Instead, a registry maps each running coroutine to its
      task, and the standard library wrappers for io.open, io.lines, os.remove and os.rename resolve
      relative paths against that directory. The process module implements async os.execute and an
      async popen file object. Finally, the shell module picks the right shell: from SHELL or
      BAURSAK_SHELL, or a POSIX shell on Unix, and on Windows it prefers Git Bash, MSYS2 or Cygwin
      before PowerShell or cmd.
    ],
  ),
  (
    title: [Baursak in practice],
    time: [4:40–5:15],
    body: [
      Baursak already builds real projects. It builds itself: build, test, lint, pre-commit and CI
      tasks live in its own taskfile. The PGUPS Typst template uses it for a doctor task that
      verifies the toolchain, linting with tinymist, formatting with typstyle, mdbook docs, and
      building and pushing a Docker CI image. A C++20 modules game and a server stack show
      multi-target builds: CMake presets for clang, MinGW under Wine and Emscripten for the web,
      itch.io packaging, and Docker with Restic backup and restore scripts that use pcall for error
      handling.
    ],
  ),
  (
    title: [What's next: roadmap],
    time: [5:15–5:45],
    body: [
      The roadmap has two phases. In the near term: argument validation with defaults, loading dot-env
      files, more ergonomic sh, quiet tasks, workspace support, and user guides with API docs for
      the Lua language server. Further ahead: watch mode, dry run, an interactive fuzzy task picker,
      shell completions, running several tasks in one command, prefixed parallel output, a
      configurable shell, builtin filesystem helpers, and task aliases and globs.
    ],
  ),
  (
    title: [Closing and Q&A],
    time: [5:45–6:00],
    body: [
      To sum up, Baursak is scriptable, concurrent and dependency-free. The code is on GitHub at
      jedragons slash baursak. Thank you for your attention. I am happy to answer your questions.
    ],
  ),
)
