#let notes = (
  (
    title: [Title],
    time: [0:00–0:20],
    body: [
      Have you ever opened a new project, tried to run the tests, and spent twenty minutes just
      figuring out *which commands to type*?
      Good afternoon, everyone. My name is Albert, and today I want to show you *Baursak* — a
      *Lua-powered task runner* written in Rust that I am presenting for my *university internship*.
    ],
  ),
  (
    title: [Meet Baursak],
    time: [0:20–0:55],
    body: [
      First, yes — the name really comes from *Kazakh bauyrsaks*, those warm, golden fried dough
      puffs. That is where our motto comes from: *"Tasty tasks written in Lua."*
      And I made this image so you remember the stack in one second: *bauyrsaks* floating over
      *Rust gears*, lit by a *Lua moon*.
      Under the hood, Baursak is a *single Rust binary* called `bk`, with *Lua 5.5 built right in*
      — no external runtime to install, open source under MIT, built to replace fragile shell scripts
      with clean, readable code.
    ],
  ),
  (
    title: [Why Lua? The task runner dilemma],
    time: [0:55–1:30],
    body: [
      So why build *another* task runner? Because right now, developers are stuck between *two
      bad extremes*.
      On the left, tools like *mise* and *just* use their own small DSL. They feel great for
      one-liners — until you need a loop, error handling, or shared logic, and you *hit a wall*.
      On the right, tools like *Grunt*, Node, or Python give you a full language — *but* every
      teammate and CI server has to install that runtime and match versions.
      *Lua sits right in the sweet spot*: a real scripting language in a *tiny embedded VM*, zero
      extra dependencies, instant startup, and clean modules with `require`.
    ],
  ),
  (
    title: [Why Rust, mlua, and Tokio?],
    time: [1:30–2:05],
    body: [
      If Lua is the face of Baursak, *Rust* is the engine — and three pieces make it shine.
      First, *Rust* compiles to *one fast static binary*, and its strict compiler catches memory and
      concurrency bugs before users ever see them.
      Second, *`mlua`* gives us *safe, ergonomic Rust-to-Lua bindings* with Lua 5.5 vendored right
      inside the build — no system Lua needed.
      Third, *Tokio* brings *true async execution*, so independent tasks run in parallel and
      subprocesses never block each other.
    ],
  ),
  (
    title: [Defining tasks],
    time: [2:05–2:45],
    body: [
      Here is what a real `baursak.lua` looks like — notice how it *scales from simple to powerful*.
      Need a quick command? Pass a *shell string* with `${mode:--release}` defaults, and a
      triple-dash comment automatically becomes its description.
      Need real logic? Write a *Lua function* with `sh`, `run`, and platform checks like `is_plat`.
      Need orchestration? Pass a *table* with *parallel `depends`*.
      And developer experience comes built in: *`bk --list`* prints your task catalog,
      *`bk --definitions`* generates *editor autocomplete stubs*, and Baursak finds your taskfile
      automatically from any subfolder.
    ],
  ),
  (
    title: [Content-addressed task caching],
    time: [2:45–3:25],
    body: [
      Now think about the slowest part of daily development: *rebuilding code that did not even
      change*.
      Baursak solves this with *content-addressed caching*. On any task, you list its *`inputs`*,
      *`outputs`*, and tracked *`env`* variables.
      Before running, Baursak expands those globs, hashes the actual file contents with *BLAKE3*,
      and checks `.baursak/cache/`.
      On a *cache hit*, the task is *skipped in zero milliseconds*. On a *cache miss*, it runs and
      records the new digest.
      Because it hashes *content instead of timestamps*, switching Git branches never triggers
      pointless rebuilds.
    ],
  ),
  (
    title: [Internals I: embedding Lua & TaskMap],
    time: [3:25–4:00],
    body: [
      Let's pop the hood and see how a single `bk` command flows through the codebase.
      *`workspace.rs`* walks upward from your current folder, discovers taskfiles, and wires up
      `package.path` for shared Lua modules.
      *`taskfile.rs`* spins up a *sandboxed Lua 5.5 VM* per file using only safe standard
      libraries, injects builtins like `task`, `sh`, and `run`, and even *inspects the Lua stack* to
      grab those doc comments.
      Everything lands in *`TaskMap`* — a thread-safe, *order-preserving task registry* where the
      first public task automatically becomes the default.
    ],
  ),
  (
    title: [Internals II: coroutines & stdlib],
    time: [4:00–4:45],
    body: [
      Here is my favorite engineering trick in the whole project.
      When two tasks run *in parallel* inside one process, you *cannot* just call `chdir` — they
      would fight over the same working directory!
      Instead, every Lua function task runs in its *own Lua coroutine*, bridged into an *async Rust
      future* so `depends` execute side by side with `try_join_all`.
      Baursak tracks which coroutine is active, and *wraps Lua's `io` and `os` libraries* so
      relative file paths, `os.execute`, and async `io.popen` always use *that task's own working
      directory* — plus smart shell detection from Unix shells to *Git Bash on Windows*.
    ],
  ),
  (
    title: [Baursak in practice],
    time: [4:45–5:15],
    body: [
      And this isn't just a classroom prototype — *I already use Baursak every day*.
      Baursak *builds and tests itself* in CI.
      Our *PGUPS Typst template* uses it for a `doctor` check, linting, documentation, and Docker
      runner builds.
      I also rely on it for a *C++20 and WebAssembly game* with cross-platform CMake presets, and
      for *automated Docker and Restic server backups* with Lua's `pcall` handling failures safely.
    ],
  ),
  (
    title: [What's next: roadmap],
    time: [5:15–5:45],
    body: [
      So where is Baursak heading next?
      In the *near term*, I am focusing on everyday polish: *strict argument validation*, built-in
      *`.env` loading*, *multi-package workspaces*, and complete user and API documentation.
      Looking *further ahead*, the roadmap adds *watch mode* to rerun tasks on file saves, a
      *`--dry-run`* preview, an *interactive fuzzy task picker*, and *shell completions* — making
      `bk` even faster to use from the terminal.
    ],
  ),
  (
    title: [Closing & Q&A],
    time: [5:45–6:00],
    body: [
      To leave you with three words: Baursak is *scriptable*, *concurrent*, and *zero-dependency*
      — tasty tasks written in Lua, powered by Rust.
      The full source code is open on GitHub at `jedragons/baursak`.
      *Thank you for listening* — I would be glad to answer your questions!
    ],
  ),
)
