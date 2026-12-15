#import "@preview/touying:0.7.4": *
#import themes.university: *
#import "config.typ": author, student, teacher, title
#import "notes.typ": notes

#set document(title: title, author: author)
#set text(lang: "en", size: 22pt)
#show: university-theme.with(
  aspect-ratio: "16-9",
  config-info(
    title: title,
    subtitle: [University Internship Project · Rust + Lua 5.5 · CLI: `bk`],
    author: author,
    short-title: [Baursak],
    date: none,
    institution: [
      Emperor Alexander I St. Petersburg State Transport University
    ],
    logo: image("assets/pgups.png", height: 42pt),
  ),
  footer-c: self => context [#here().page() / #notes.len()],
  progress-bar: true,
)

#let navy = rgb("#1d1f5c")
#let rust = rgb("#d9480f")
#let gold = rgb("#e8a317")
#let dark = rgb("#14152e")
#let surface = rgb("#f4f5fb")

#let logo(name, h: 30pt) = box(image("assets/logos/" + name + ".svg", height: h))
#let badge(label, fill: navy, w: 64pt, h: 30pt) = box(
  width: w,
  height: h,
  radius: 6pt,
  fill: fill,
  align(center + horizon, text(fill: white, weight: "bold", size: 15pt, label)),
)
#let card(body, fill: surface, stroke: luma(215), inset: 14pt) = block(
  width: 100%,
  height: 100%,
  fill: fill,
  stroke: 1pt + stroke,
  radius: 10pt,
  inset: inset,
  body,
)
#let code(body, size: 12.5pt) = block(
  width: 100%,
  fill: white,
  stroke: 1pt + luma(205),
  radius: 8pt,
  inset: 12pt,
  {
    set raw(theme: auto)
    set text(fill: rgb("#1f2328"), size: size)
    body
  },
)
#let chip(body, fill: navy) = box(
  fill: fill,
  radius: 5pt,
  inset: (x: 7pt, y: 4pt),
  text(fill: white, size: 14pt, weight: "bold", body),
)
#let layer(label, body, fill) = block(
  width: 100%,
  fill: fill,
  radius: 8pt,
  inset: 10pt,
  grid(
    columns: (130pt, 1fr),
    gutter: 8pt,
    text(fill: white, weight: "bold", size: 19pt, label),
    text(fill: white, size: 17pt, body),
  ),
)

#title-slide(
  authors: (
    [Student #student.group \ #author],
    [Teacher: #teacher.name \ #text(size: 0.85em)[#teacher.post]],
  ),
)
#speaker-note(notes.at(0).body)

#show: touying-set-config.with(config-page(margin: (top: 4.3em, bottom: 2.2em, x: 1.6em)))
// 2
== Meet Baursak
#grid(
  columns: (1.25fr, 1fr),
  gutter: 18pt,
  box(radius: 12pt, clip: true, stroke: 3pt + gold, image("assets/baursak-epic.jpg", width: 100%)),
  [
    #text(size: 42.6pt, weight: "bold", fill: navy)[Baursak] \
    #text(size: 24.6pt, style: "italic", fill: rust)["Tasty tasks written in Lua"]
    #v(6pt)
    - CLI: #raw("bk") · MIT
    - One Rust binary, embedded Lua 5.5
    - Real code, not brittle scripts
    #v(4pt)
    #chip(fill: rust)[Internship project] \
    #v(2pt)
    #text(size: 17.9pt)[github.com/jedragons/baursak]
  ],
)
#speaker-note(notes.at(1).body)

// 3
== Why Lua? The task runner dilemma
#grid(
  columns: (1fr, 1fr, 1.1fr),
  gutter: 14pt,
  card[
    #align(center, grid(columns: (auto, auto), align: horizon, column-gutter: 8pt, logo("mise", h: 36pt), badge("just", fill: rgb("#6b7280"), h: 36pt)))
    #align(center)[#text(weight: "bold", size: 26.9pt, fill: navy)[DSL runners]]
    #set text(size: 23.5pt)
    - Concise
    - Hit DSL walls
  ],
  card[
    #align(center)[#logo("grunt", h: 40.3pt)#h(6pt)#logo("nodejs", h: 40.3pt)#h(6pt)#logo("python", h: 40.3pt)]
    #align(center)[#text(weight: "bold", size: 26.9pt, fill: navy)[Heavy runtimes]]
    #set text(size: 23.5pt)
    - Real languages
    - Runtimes, lockfiles
  ],
  card(fill: rgb("#fff4d6"), stroke: gold)[
    #align(center)[#logo("lua", h: 40.3pt)]
    #align(center)[#text(weight: "bold", size: 26.9pt, fill: rust)[Baursak + Lua]]
    #set text(size: 23.5pt)
    - Real language
    - Tiny VM, zero deps
    - `require()` modules
  ],
)
#speaker-note(notes.at(2).body)

// 4
== Why Rust + mlua + Tokio?
#grid(
  columns: (1fr, 1fr, 1fr),
  gutter: 14pt,
  card[
    #align(center)[#logo("rust", h: 51.5pt)]
    #text(weight: "bold", size: 26.9pt, fill: rust)[Rust 2024]
    #set text(size: 23.5pt)
    - Single static binary
    - Memory safety
  ],
  card[
    #align(center)[#logo("lua", h: 51.5pt)]
    #text(weight: "bold", size: 26.9pt, fill: navy)[#raw("mlua") 0.12]
    #set text(size: 23.5pt)
    - Safe Rust↔Lua FFI
    - Vendored Lua 5.5
  ],
  card[
    #align(center)[#logo("tokio", h: 51.5pt)]
    #text(weight: "bold", size: 26.9pt, fill: navy)[Tokio]
    #set text(size: 23.5pt)
    - Parallel `depends`
    - Async process I/O
  ],
)
#speaker-note(notes.at(3).body)

// 5
== Defining tasks
#grid(
  columns: (1.4fr, 1fr),
  gutter: 16pt,
  code(size: 16.8pt)[
    ```lua
    --- Build the project
    task("build", "cargo build ${mode:--release}")

    task("test", function(args)
      sh({ "cargo", "test" })
      run("build")
      if is_plat("macos", "linux") then
        sh("echo ok")
      end
    end)

    task("ci", {
      depends = { "lint", "test" },
      private = false,
    })
    ```
  ],
  card[
    #set text(size: 23.5pt)
    #text(weight: "bold", fill: navy, size: 26.9pt)[Ergonomics]
    - #raw("bk --list")
    - #raw("bk --definitions")
    - Ancestor discovery
    - #raw("require()") modules
  ],
)
#speaker-note(notes.at(4).body)

// 6
== Content-addressed task caching
#grid(
  columns: (1fr, 1.1fr),
  gutter: 16pt,
  [
    #code(size: 16.2pt)[
      ```lua
      task("build", {
        run = "cargo build --release",
        inputs = { "src/**/*.rs",
          "Cargo.toml", "Cargo.lock" },
        outputs = { "target/release/bk" },
        env = { "RUSTFLAGS" },
      })
      ```
    ]
    #v(6pt)
    #block(fill: rgb("#fff4d6"), radius: 8pt, inset: 10pt, text(size: 20.2pt)[Content hashes, not mtimes: no false rebuilds after `git checkout`.])
  ],
  [
    #set text(size: 19.5pt)
    #set block(spacing: 6pt)
    #show strong: it => text(fill: white, weight: "bold", it.body)
    #block(fill: navy, radius: 8pt, inset: 8pt, width: 100%, text(fill: white)[*1.* Expand `inputs`, `args`, `env`])
    #align(center, text(size: 14pt, fill: navy)[▼])
    #block(fill: navy, radius: 8pt, inset: 8pt, width: 100%, text(fill: white)[*2.* *BLAKE3* digest])
    #align(center, text(size: 14pt, fill: navy)[▼])
    #block(fill: navy, radius: 8pt, inset: 8pt, width: 100%, text(fill: white)[*3.* Check `.baursak/cache/`])
    #v(4pt)
    #grid(
      columns: (1fr, 1fr),
      gutter: 8pt,
      block(width: 100%, fill: rgb("#2f9e44"), radius: 8pt, inset: 8pt, text(fill: white)[*HIT* \ skip · 0 ms]),
      block(width: 100%, fill: rust, radius: 8pt, inset: 8pt, text(fill: white)[*MISS* \ run + save]),
    )
  ],
)
#speaker-note(notes.at(5).body)

// 7
== Internals I: embedding Lua & TaskMap
#grid(
  columns: (1fr, 1fr),
  gutter: 16pt,
  [
    #layer("workspace.rs", [ancestor walk, `package.path`], navy)
    #v(4pt)
    #layer("taskfile.rs", [sandboxed Lua 5.5 VM, builtins], rgb("#3b3d9e"))
    #v(4pt)
    #layer("task.rs", [`TaskMap`, `TaskAction`], rust)
    #v(4pt)
    #layer("mlua · Tokio", [Rust ↔ Lua, async], dark)
  ],
  card[
    #set text(size: 22.4pt)
    - *workspace*: finds taskfiles upward
    - *taskfile*: one VM per file, `task`, `sh`, `run`
    - *task*: ordered `TaskMap`; first public = default
  ],
)
#speaker-note(notes.at(6).body)

// 8
== Internals II: coroutines & stdlib
#grid(
  columns: (1fr, 1fr),
  gutter: 16pt,
  card[
    #text(weight: "bold", fill: navy, size: 26.9pt)[Coroutines]
    #set text(size: 22.4pt)
    - Task function = Lua coroutine → async future
    - `depends` via `try_join_all`
    - Per-task `working_dir`, no `cwd` races
  ],
  card[
    #text(weight: "bold", fill: rust, size: 26.9pt)[Stdlib & shells]
    #set text(size: 22.4pt)
    - `io.*` / `os.*` wrapped for `working_dir`
    - Async `os.execute`, `io.popen`
    - Unix shells; Git Bash on Windows
  ],
)
#speaker-note(notes.at(7).body)

// 9
== Baursak in practice
#grid(
  columns: (1fr, 1fr, 1fr),
  gutter: 14pt,
  card[
    #align(center)[#logo("rust", h: 44.8pt)]
    #text(weight: "bold", size: 24.6pt, fill: navy)[Self-hosting]
    #set text(size: 22.4pt)
    `build`, `test`, `lint`, `ci`
  ],
  card[
    #align(center)[#logo("typst", h: 44.8pt)#h(8pt)#logo("docker", h: 44.8pt)]
    #text(weight: "bold", size: 24.6pt, fill: navy)[Typst template]
    #set text(size: 22.4pt)
    `doctor`, lint, Docker CI
  ],
  card[
    #align(center)[#logo("cplusplus", h: 44.8pt)#h(8pt)#logo("wasm", h: 44.8pt)#h(8pt)#logo("docker", h: 44.8pt)]
    #text(weight: "bold", size: 24.6pt, fill: navy)[C++20 & infra]
    #set text(size: 22.4pt)
    CMake presets, web, backups
  ],
)
#speaker-note(notes.at(8).body)

// 10
== What's next: roadmap
#grid(
  columns: (1fr, 0.5fr),
  gutter: 16pt,
  [
    #block(width: 100%, fill: surface, stroke: 1pt + luma(215), radius: 10pt, inset: 14pt)[
      #text(weight: "bold", fill: navy, size: 26.9pt)[Near-term] \
      #text(size: 23.5pt)[Arg validation · `.env` · workspaces · docs]
    ]
    #v(6pt)
    #block(width: 100%, fill: rgb("#fff4d6"), stroke: 1pt + gold, radius: 10pt, inset: 14pt)[
      #text(weight: "bold", fill: rust, size: 26.9pt)[Future] \
      #text(size: 23.5pt)[Watch mode · `--dry-run` · fuzzy picker · completions]
    ]
  ],
  align(center, box(radius: 10pt, clip: true, stroke: 3pt + gold, image("assets/baursak-roadmap.jpg", height: 290pt))),
)
#speaker-note(notes.at(9).body)

// 11
== Closing & Q&A
#align(center)[
  #v(10pt)
  #text(size: 30pt, weight: "bold", fill: navy)[Scriptable · Concurrent · Zero-Dependency]
  #v(8pt)
  #logo("github", h: 40pt)
  #v(4pt)
  #text(size: 26.9pt)[github.com/jedragons/baursak]
  #v(8pt)
  #text(size: 47.0pt, weight: "bold", fill: rust)[Thank you! Questions?]
]
#speaker-note(notes.at(10).body)
