# AGENTS.md

<!-- BEGIN common -->

## Common

### Shared conventions

- **Source of truth.** Live source, tests and executed results outrank dated
  prose. Follow the repository's planning entry point where it has one.
- **Simple, reusable primitives.** Keep primitives small, clear, and composable.
  Put each in the layer that owns it and reuse it across libraries and
  consumers. Prefer direct APIs and abstractions that add no runtime cost where
  practical. Avoid parallel implementations; generalize when it simplifies the
  design or gives a likely extension a clean path without adding needless
  complexity.
- **Performance without maintenance debt.** Favor a simple, intuitive
  high-performance design when one exists. Take easy wins in allocations,
  copies, or dispatch where they matter. Otherwise choose the simplest correct
  design and optimize measured hot paths without making the rest harder to
  maintain.
- **Batch checks for substantial changes.** Assemble related changes, including
  parallel contributions, before running the combined gates. Use a small set of
  meaningful behavior, numerical, and lifetime regressions as applicable; reuse
  existing tests and fixtures. Run narrow checks during implementation for
  concrete blockers or risks, not a separate build, test, review, evidence, or
  acceptance cycle for every binding, reader, helper, layer, or commit. After
  fixes, rerun affected coverage; repeat broad checks when the change or a
  required gate calls for it.
- **Don’t overengineer tests, checks, pins, or evidence.** Prefer simple, direct
  tests that exercise real behavior. Reuse existing end-to-end checks, fixtures,
  and results where they still apply. Add coverage for a concrete bug, changed
  behavior, or uncovered contract; don’t build new harnesses, fixture matrices,
  or per-helper proofs unless simpler checks can’t cover a real gap. Record what
  ran, what passed, and what remains unverified. Don’t create snapshots, hashes,
  pins, or receipts just to document progress; pin exact identities when
  correctness, reproducibility, or a fair comparison depends on them.
- **XDG paths.** Where the project owns user config, data, cache or state,
  resolve it under `$XDG_*_HOME/abird/<project>` — an absolute XDG base, falling
  back to `HOME` when unset. No legacy or alternate root.
- **Shared `.gitignore`.** Keep shared blocks mechanical; place repo-specific
  entries after them.
- **Preserve other work.** Never revert or overwrite changes you did not make.
- **Owned changes only.** Commit only the paths you changed for the request.
  Before committing, inspect `git diff --cached --stat`; if it lists files you
  did not touch, stop and ask — unless the user explicitly asked you to include
  them.
- **Ownership.** Do not edit another owner's plan or worktree unless the user
  explicitly asks. Follow the repository's rules for reconciling shared plans.
- **Clean pushes.** Do not push from a dirty worktree unless the user explicitly
  asked to include those changes; otherwise commit/stash your own change first,
  or push from a clean temporary worktree.
- **Terse writing.** Keep code comments and docs succinct. Comments need not be
  full sentences; prefer symbols and fragments unless the user asked for an
  explanation or the topic is design-level or otherwise complex. Prefer bullets
  and engineering focus over prose in other docs.
- **Terse output.** Keep replies short and on point, preferably bulleted; avoid
  prose unless the user asked for an explanation. Be terse without dropping
  detail.
- **Git safety.** Commits are signed; never disable signing. Never push,
  force-push, tag, publish, deploy, or run destructive operations — history
  rewrite, `reset --hard`, branch deletion, or touching another agent's staged
  or uncommitted work — without explicit user confirmation for each action. A
  request to "commit" or "apply" is not authorization to push.

### Worktrees and scratch

- Add a linked worktree only when isolation is needed and repository rules allow
  it.
- Scratch: gitignored `.cache/` in either checkout; a short real temp path only
  when required. Budget 100 GB per repo across checkouts, check host headroom,
  and measure by free-space delta (`du` overcounts shared extents).
- Own your space: keep needed results, clear disposable scratch at closeout even
  below budget, and when retiring a handed-off worktree with no unique work
  delete its dedicated scratch/build tree under repo rules. Keep the primary
  checkout's normal build outputs.
- Any agent may delete a whole named `.cache/` tree idle >7 days after verifying
  path and inactivity (mtime alone isn't proof); never prune single files or
  `.cache/` itself, and leave active, retained or project-managed state. If
  nothing is safe, stop adding scratch and report it.

### Common language and tooling

#### Store hygiene (Nix)

- Refs: use `.#attr`, `/abs/repo#attr`, `git+file:///abs/repo` (pin `rev` for
  exact snapshots) or the flake's `self`. Never pass a live checkout to
  `builtins.getFlake` (`"/abs/repo"`, `"path:/abs/repo"`, `(toString ./.)`) or
  use CLI `path:` on one: the path fetcher copies the entire tree, including
  ignored files and generated output, even offline or in a dry run. Use `path:`
  only for prepared inputs and `--no-link` when nothing is retained. No result
  links inside build or cache directories: they pin store paths.

### Plans and parallel work

- Follow the [TODO spec](.agents/plans/README.md#todo-spec). Use
  `.agents/plans/TODO.md` for the index and `<plan>/TODO.md` for live work and
  verification. Only the coordinator reconciles shared plan state.

### Agent material

- Keep current repo-wide architecture, design, UX, contracts and runbooks in
  `.agents/docs/`. Keep useful working notes in `.agents/docs/notes/`, organized
  by subject or owner; promote durable conclusions into the owning doc.
- Keep plan-specific design, research and verification with the plan in
  `.agents/plans/`. Use `.agents/runs/` for scratch and coordination and
  `.agents/skills/` for reusable agent instructions. Create optional directories
  only when needed; do not sweep runs or skills into the archive.

### Archive consolidation

- `.agents/archive/` is the only archive root. Keep the archive tracked in Git.
  Consolidate only on explicit user request, not at closeout or on a schedule.
  Keep legacy paths readable until an authorized migration; do not add other
  archive roots.
- Verify the actual checklist, required gates and owning design before moving a
  plan. A Closed label or an accepted checkpoint is not proof of full
  completion. Do not archive an incomplete, blocked or paused plan without
  explicit user authorization for that plan. Keep current guidance and evidence
  with its owner. Archive a completed checkpoint or superseded snapshot from
  unfinished work only when the remaining scope stays visible with the live
  owner.
- Use `.agents/archive/<year>-q<n>/{plans,docs,notes}/` (e.g. `2026-q4`). File
  by plan closure, document supersession or the events a note records, not by
  the move date. Create only populated buckets: `plans/` for plan records and
  standalone checkpoints, `docs/` for superseded standalone docs, and `notes/`
  for retired notes and handoffs.
- Preserve stable plan IDs, multi-file plan directories, provenance and exact
  verification. Update Closed index links and other references in the same
  change. When reopening an archived plan, restore it to the live layout and
  repair references.

<!-- END common -->

<!-- BEGIN repo-specific -->

## Repository

Opcode is a static, no-libc coding agent written in hand-written x86-64 assembly
(GNU `as`, Intel syntax) targeting Linux first. The core is assembly; the only C
linked in is vendored freestanding mbedTLS and freestanding plugin code.

- **XDG project:** `abird/opcode`.

### Repository language and tooling

#### Build and test

| Command                     | Result                                            |
| --------------------------- | ------------------------------------------------- |
| `make`                      | build debug `build/opcode`                        |
| `make release`              | relink `build/opcode` stripped                    |
| `make test`                 | build the unit-test binaries                      |
| `make check`                | build everything and run `tests/run.sh`           |
| `make clean`                | remove `build/`                                   |
| `nix build` / `nix develop` | package / dev shell (x86_64-linux, aarch64-linux) |

Toolchain: GNU `as` and `ld`, `clang`, `python3`. `make check` must end with
`TESTS <n> passed, 0 failed` (run it to see the current suite size; do not
hardcode `<n>` in docs).

### Layer boundaries

Lowest to highest: `src/base` (allocator/SB/VEC, strings, JSONC, log, poll
loop), `src/plat` (Layer 0 kernel surface, per OS), `src/net` (Layer 1
sockets/DNS/TLS, per OS), `src/wire` (HTTP/SSE/JSON writer/URL), `src/core`
(agent, messages, prompt, tools, session, config, auth, compaction, diff),
`src/prov` (provider adapters), `src/tools` (built-ins), `src/tui`, `src/ext`
(MCP, static plugin host/loader), `src/app` (modes, flags).

1. Portable layers call Layer 0/1 only and include `opcode.inc` plus the shared
   interface headers they need: `core/core.inc` (core ABI), `net/net.inc`
   (Layer 1) and `wire/url.inc`/`wire/http_client.inc` (transport).
2. `src/plat/<os>/` and `src/net/<os>/` must not include core headers.
3. Backends are link-time choices; tests link `src/net/mock.s`.
4. Errors are negative Linux `errno` values in `rax` everywhere.

### ABI rules

- Args in `rdi, rsi, rdx, rcx, r8, r9`; second return in `rdx`; callee-saved are
  `rbx, rbp, r12-r15`.
- Use `PROLOGUE frame` / `EPILOGUE`; `frame` must be a multiple of 16 and `rsp`
  must stay 16-byte aligned at every `call`. Functions start with `FN name`.
- Struct layouts live in `.inc` files via the `STRUCT`/`F`/`ENDSTRUCT` macros.
- JSON only at external boundaries (wire, sessions, RPC, plugins); typed structs
  internally. No hidden allocations in hot paths.

### Golden-test workflow

- `tests/*.s` are standalone programs linked against the core objects; stdout is
  compared byte-for-byte with `tests/data/<name>.expected`.
- `tests/run.sh` runs those, the CLI checks, and the shell/python integration
  suites. Update the matching `.expected` file with any output change.
- Wire behavior uses `FWIR1` replays (`opcode fetch --record` captures;
  `--replay` consumes on both fetch and the agent, `tests/data/*.wire`).
- TUI checks run headlessly:
  `./build/opcode --headless WxH --script
  tests/scripts/tui.rsc` (verbs
  `type`, `key`, `prompt`, `wait`, `resize`, `print-screen`, `quit`).

### Current behavior notes

- `--verbose` raises the `base/log.s` gate to `LOG_DEBUG` and emits
  request/response/tool diagnostics from `agent.s`; the default is silent.
- `--list-sessions` prints this directory's sessions (newest first) and exits
  (`session_list`).
- An interactive TUI on a TTY prompts to trust a cwd that ships project
  resources and saves the answer (`config_trust_ask`/`config_trust_save`);
  `--approve` and `<config>/trust.jsonc` still work.
- `TL_SEQUENTIAL` is enforced: a batch containing a sequential tool runs one job
  at a time and waits for it before the next.
- Provider adapters dispatch through one table (`prov_for_api`; falls back to
  `openai`); both compaction constants are compile-time defaults
  (`g_compact_reserve` 16384 in `src/core/compact.s`, `COMPACT_KEEP_TOKENS`
  20000 in `src/core/agent.s`).
- `--record` belongs to `opcode fetch`; the agent front ends take `--replay`.
- `opcode update` checks
  `https://api.github.com/repos/abird-ai/opcode/releases/latest`.

### Planning and releases

Do not create per-run `STATE.md`, `REPORT.md`, `decisions.md`, `contracts/` or
evidence bundles. Push, tag and release remain separately authorized actions.

### Design docs

- `.agents/plans/README.md` — the plan/TODO rules.
- `.agents/plans/TODO.md` — the plan ledger; `plans/<plan>/TODO.md` — per-plan
  checklists.
- `.agents/docs/design.md` — goals, architecture, decisions.
- `.agents/docs/` — `design-decisions.md`, `platform.md`, `core-agent.md`,
  `extensibility.md`, `tui.md`, `roadmap.md`, `ports.md`.
- `src/*/API.md` — frozen per-layer API contracts.

<!-- END repo-specific -->
