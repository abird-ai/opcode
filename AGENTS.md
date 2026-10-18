# AGENTS.md

<!-- BEGIN common -->

## Shared conventions

These are byte-identical across all abird repositories. Repo-specific rules
follow the markers below.

- **Source of truth.** Live source, tests and executed results outrank dated
  prose. Start at `.agents/plans/README.md` (overview + spec), then work from
  `.agents/plans/TODO.md` (the queue).
- **XDG paths.** Where the project owns user config, data, cache or state,
  resolve it under `$XDG_*_HOME/abird/<project>` — an absolute XDG base, falling
  back to `HOME` when unset. No legacy or alternate root.
- **Shared `.gitignore`.** The block at the top of `.gitignore` is identical
  across repos; repo-specific entries follow it. Keep it mechanical.
- **Preserve other work.** Never revert or overwrite changes you did not make.
- **Owned changes only.** Commit only the paths you changed for the request.
  Before committing, inspect `git diff --cached --stat`; if it lists files you
  did not touch, stop and ask — unless the user explicitly asked you to include
  them.
- **Ownership.** A plan directory belongs to the `@owner` on the queue line, and
  the coordinator alone reconciles `.agents/plans/TODO.md`; do not edit another
  owner's plan or worktree unless the user explicitly asks.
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

<!-- END common -->

<!-- BEGIN repo-specific -->

## Repository

Opcode is a static, no-libc coding agent written in hand-written x86-64 assembly
(GNU `as`, Intel syntax) targeting Linux first. The core is assembly; the only C
linked in is vendored freestanding mbedTLS and freestanding plugin code.

- **XDG project:** `abird/opcode`.

## Build and test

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

## Layer boundaries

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

## ABI rules

- Args in `rdi, rsi, rdx, rcx, r8, r9`; second return in `rdx`; callee-saved are
  `rbx, rbp, r12-r15`.
- Use `PROLOGUE frame` / `EPILOGUE`; `frame` must be a multiple of 16 and `rsp`
  must stay 16-byte aligned at every `call`. Functions start with `FN name`.
- Struct layouts live in `.inc` files via the `STRUCT`/`F`/`ENDSTRUCT` macros.
- JSON only at external boundaries (wire, sessions, RPC, plugins); typed structs
  internally. No hidden allocations in hot paths.

## Golden-test workflow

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

## Current behavior notes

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

## Plans and parallel work

Work is tracked as plain markdown checklists under `.agents/plans/`; the rules
are `.agents/plans/README.md`. There are no per-run `STATE.md`, `REPORT.md`,
`decisions.md`, `contracts/` or evidence bundles — the git history is the
evidence. Push, tag and release remain separately authorized actions.

## Design docs

- `.agents/plans/README.md` — the plan/TODO rules.
- `.agents/plans/TODO.md` — the plan ledger; `plans/<plan>/TODO.md` — per-plan
  checklists.
- `.agents/docs/design.md` — goals, architecture, decisions.
- `.agents/docs/` — `design-decisions.md`, `platform.md`, `core-agent.md`,
  `extensibility.md`, `tui.md`, `roadmap.md`, `ports.md`.
- `src/*/API.md` — frozen per-layer API contracts.

<!-- END repo-specific -->
