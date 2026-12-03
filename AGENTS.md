# AGENTS.md

## Repository purpose

This is a personal archive of university coursework (Albert Shefner), organized by degree and
then by term: `bachelors/term-1` … `bachelors/term-8`, with `masters/` alongside it for later
work. Inside a term, each course gets its own kebab-case directory (e.g.
`bachelors/term-7/os`, `bachelors/term-5/programming-java`) and each lab/practice/course
project its own subdirectory. `bachelors/thesis` and `bachelors/pre-graduation-practice` are
the bachelor's thesis and pre-graduation practice report, both written in Typst.

Because subdirectories are independent (C via CMake, Rust via Cargo workspaces, Java/Clojure,
Qt, assembly, etc.), always check for a local `mise.toml`, `CMakeLists.txt`, `Cargo.toml`,
`project.clj`, `justfile`, or `README.md` inside the specific lab directory you're working in
rather than assuming a repo-wide convention.

## Repository skills

- Use [migrate-lab](.agents/skills/migrate-lab/SKILL.md) for one lab, practice, or course project.
- Use [migrate-discipline](.agents/skills/migrate-discipline/SKILL.md) for a whole course.

## Toolchain and tasks (mise)

The repo root is a mise monorepo root (`monorepo_root = true` in `mise.toml`). The root config:

- pins the shared toolchain under `[tools]` — `cmake`, `ninja`, `typst`, `typstyle`;
- lists the projects with their own config under `[monorepo].config_roots`;
- defines reusable `[task_templates]` that per-project tasks `extends`: `mkdir`,
  `cmake:configure`, `cmake:build`, `typst:compile`, `dotnet:build`, `dotnet:run`, `dotnet:watch`,
  `dotnet:publish`.

Run tasks from inside the project directory (`mise tasks` lists what is available there, `mise
run <task>` runs one). Registered config roots and their tasks:

| Project | Tasks |
| --- | --- |
| `bachelors/thesis` | `thesis`, `presentation`, `build`, `fmt` |
| `bachelors/pre-graduation-practice` | `build`, `fmt` |
| `bachelors/term-1/intro-to-c` | `configure`, `build`, `report <num>`, `report-all` |
| `bachelors/term-1/maths` | `deps`, `report <num>`, `report-all` |
| `bachelors/term-2/computer-science` | `report <num>`, `report-all` |
| `bachelors/term-2/practice` | `report` |
| `bachelors/term-2/programming` | `report <num>`, `report-all` |
| `bachelors/term-2/programming-assembly` | `report <num>`, `report-all` |
| `bachelors/term-2/programming-c` | `configure`, `build`, `report <num>`, `report-all` |
| `bachelors/term-2/programming-cpp` | `configure`, `build`, `report <num>`, `report-all` |
| `bachelors/term-3/programming` | `build <num>`, `build-all`, `run <num> [args]` |
| `bachelors/term-3/programming-python` | `report <num>`, `report-all` |
| `bachelors/term-3/quantum-informatics` | `sync`, `lab`, `run` |
| `bachelors/term-3/structures-and-algorithms` | `report <num>`, `report-all` |
| `bachelors/term-4/automata-theory` | `report <num>`, `report-all` |
| `bachelors/term-4/circuit-design` | `report <num>`, `report-all` |
| `bachelors/term-4/databases` | `report <num>`, `report-all` |
| `bachelors/term-4/philosophy` | `report <num>`, `essay`, `report-all` |
| `bachelors/term-4/structures-and-algorithms` | `configure`, `build` |
| `bachelors/term-5/computer-graphics` | `build`, `run <num>`, `run-course-project`, `web`, `web-serve`, `report <num>`, `course-work`, `report-all` |
| `bachelors/term-5/databases` | `build`, `run-practice-2`, `run-practice-4`, `run-practice-6`, `s3:up`, `s3:down`, `report <work>`, `report-all` |
| `bachelors/term-5/programming-java` | `build`, `build-lab <num>`, `test`, `run <num> [args]`, `deanery:migrate`, `deanery:rollback`, `deanery:serve`, `report <work>`, `course-work`, `report-all` |
| `bachelors/term-5/system-modelling` | `run-lab-4`, `diagram`, `report <work>`, `course-work`, `report-all` |
| `bachelors/term-6/ai-systems` | `lab`, `execute <num>`, `notebook-pdf <num>`, `notebook-pdf-all`, `report <num>`, `report-all` |
| `bachelors/term-6/corporate-information-systems` | `report <num>`, `report-all` |
| `bachelors/term-7/information-security` | `build`, `build-lab <num>`, `run <num> [args]`, `chat-server <num>`, `chat-client <num>`, `report <num>`, `report-all` |
| `bachelors/term-7/networking` | `report <num>`, `report-all`, `course-work` |
| `bachelors/term-7/os` | `course-work`, `report-all` |
| `bachelors/term-7/programming-language-theory` | `course-work`, `report-all` |
| `bachelors/term-7/programming-technologies` | `course-work`, `report-all` |
| `bachelors/term-8/human-machine-interaction` | `report <num>`, `report-all` |
| `bachelors/term-8/metrology-standardization-certification` | `report <num>`, `report-all` |
| `masters/term-1/data-and-application-integration-models` | `report <num>`, `review`, `report-all`, `solve <num>`, `expert`, `test` |
| `masters/term-1/information-society-problems` | `abstract`, `presentation`, `speaker-notes`, `build`, `report-all`, `fmt` |
| `masters/term-1/information-system-security` | `report <num>`, `report-all` (DB tasks live in `baursak.lua`: `up`, `down`, `migrate [version]`, `reset [version]`, `sql <file-or-query> [output]`) |
| `masters/term-1/intelligent-information-systems` | `report <num>`, `abstract`, `presentation`, `speaker-notes`, `build`, `report-all`, `fmt`, `execute <num>`, `execute-all`, `lab` |
| `masters/term-1/logic-and-methodology-of-science` | `abstract`, `presentation`, `speaker-notes`, `build`, `fmt` |
| `masters/term-1/mathematical-modelling` | `simulate <num>` (ngspice batch run), `report <num>`, `report-all` |
| `masters/term-1/microelectronic-control-systems` | `report <num>`, `report-all` |
| `masters/term-1/modern-programming-methods` | `report <num>`, `report-all` |
| `masters/term-1/modern-programming-methods/practice-1` | `build`, `serve`, `publish`, `image`, `db:up`, `db:down` |
| `masters/term-1/modern-programming-methods/practice-2` | `build`, `run` |
| `masters/term-1/modern-programming-methods/practice-3` | `build`, `run [text \| -f <file> \| -]` |
| `masters/term-1/modern-programming-methods/practice-4` | `build`, `run`, `test` |
| `masters/term-1/modern-programming-methods/practice-6` | `build`, `run` |
| `masters/term-1/modern-programming-methods/practice-7` | `build`, `run` |

When adding a course, add its directory to `config_roots` in the root `mise.toml` and give it
a local `mise.toml`; prefer `extends` on a root task template over repeating a raw `typst
compile` or `cmake` invocation. Declare `sources`/`outputs` on a task so mise can skip it when
nothing changed.

Lab reports compile to a gitignored `reports/` inside their course directory.

In new reports, use 1-level headings (`=`) for the top-level sections (Цель работы, Задачи, Ход
работы, Выводы); `@local/pgups` no longer forces a page break before them.

### Thesis layout

`thesis.typ` includes `chapters/*.typ` and `appendixes.typ` (which includes `appendixes/*.typ`);
`presentation.typ` includes `presentation/*.typ` slide sections and compiles to
`presentation.pdf`; `style.typ` and `bibliography.yaml` are shared across both. Format Typst
sources with the project's `fmt` task (`typstyle --inplace --line-width 100 --wrap-text .`).

### Legacy justfiles

The root `justfile` and its generator under `scripts/recipes/` predate the mise migration and
still reference the pre-move `Term<N>/` paths, so their recipes no longer resolve — use mise
instead. One lab (`bachelors/term-7/reliability`) keeps its own unrelated `justfile` for
building that lab.

## Other conventions

- C/C++ code is formatted per `.clang-format` (BasedOnStyle: Microsoft) at the repo root.
- Binary/office formats (`*.pdf`, `*.docx`, `*.odt`, `*.png`, `*.jpg`) are tracked via Git LFS
  (see `.gitattributes`); `*.ipynb` is excluded from GitHub language detection.
- Course report directories often contain a `Шаблон отчёта.docx`/`.odt` — the department's
  report template — alongside the actual lab write-ups; these are reference material, not
  generated output.
