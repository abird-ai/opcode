# AGENTS.md

<!-- BEGIN common -->

## Common

### Shared conventions

- **Source of truth.** Live source, tests and executed results outrank dated
  prose. Follow the repository's planning entry point where it has one.
- **Design.** Keep primitives small, clear and composable. Put them in the
  owning layer; reuse across libraries and consumers. Prefer direct APIs and
  zero-cost abstractions where practical. Avoid parallel implementations.
  Generalize to simplify design or accommodate likely extensions without
  needless complexity.
- **Performance.** Prefer simple, intuitive high-performance designs. Take easy
  allocation, copy and dispatch wins where they matter. Otherwise choose the
  simplest correct design; optimize measured hot paths without compromising
  maintainability.
- **Batch substantial changes.** Assemble related work, including parallel
  contributions, before combined gates. Reuse tests and fixtures; select a few
  meaningful behavioral, numerical and lifetime regressions as applicable. Run
  narrow checks for concrete blockers or risks, not separate build, test,
  review, evidence or acceptance cycles per binding, reader, helper, layer or
  commit. After fixes, rerun affected coverage; repeat broad checks when
  warranted or required.
- **Don’t overengineer tests, checks, pins, or evidence.** Prefer simple, direct
  tests that exercise real behavior. Reuse existing end-to-end checks, fixtures,
  and results where they still apply. Add coverage for a concrete bug, changed
  behavior, or uncovered contract; don’t build new harnesses, fixture matrices,
  or per-helper proofs unless simpler checks can’t cover a real gap. Record what
  ran, what passed, what failed, and what remains unverified. Don’t create
  snapshots, hashes, pins, or receipts just to document progress; pin exact
  identities when correctness, reproducibility, or a fair comparison depends on
  them.
- **Artifact claims.** Verify actual outputs for the exact revision. Distinguish
  build, runtime, signing and deployment.
- **Product and organization namespaces.** Use the product name for its
  executables, packages, libraries, environment prefixes, service/unit names and
  product-owned system paths: `/etc/<product>`, `/run/<product>`,
  `/var/lib/<product>`, `/var/cache/<product>` as applicable. Do not prefix a
  product with the organization name. Use `abird` only for shared organization
  namespaces (including structured configuration such as
  `services.abird.<product>`) and actual organization-owned identities. Preserve
  versioned and durable identities unless their explicit migration is qualified.
- **XDG paths.** User-scoped config, data, cache and state use
  `$XDG_*_HOME/abird/<product>`, with an absolute XDG base or the appropriate
  absolute `HOME` fallback when unset/empty. System services use explicit
  product-owned system paths, not a synthetic user XDG hierarchy. No implicit
  legacy/alternate root or automatic migration; a bounded transition may bind
  existing durable state explicitly until a fenced migration is verified.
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
- **Writing.** Keep comments and docs succinct. Prefer symbols and fragments in
  comments unless explaining complex or design-level decisions or explicitly
  asked to elaborate. Prefer engineering-focused bullets over prose in docs.
- **Replies.** Short, direct, preferably bulleted. Avoid prose unless asked to
  explain. Be terse without dropping detail.
- **Git safety.** Commits are signed; never disable signing. Never push,
  force-push, tag, publish, deploy, or run destructive operations — history
  rewrite, `reset --hard`, branch deletion, or touching another agent's staged
  or uncommitted work — without explicit user confirmation for each action. A
  request to "commit" or "apply" is not authorization to push.

### Working material and commit hygiene

- **Do not commit generated evidence.** Logs, profiles, captures, dumps,
  comparison outputs, experiment exports, per-run manifests and hash receipts
  belong in ignored `.cache/` from creation. Remove them after the decision. A
  tool reading a generated candidate does not make it a source asset.
- Keep maintained code, selected product assets, original source/provenance and
  minimal reusable test fixtures with their normal source owners. Experiments
  take explicit input/output paths; builds and CI must not know plan phases,
  dated run directories or special exclusions for abandoned experiments.
- Update the owning README/TODO in place with current decisions, remaining work
  and brief relevant results. Git holds implementation history. Do not create
  checkpoint receipts, copied evidence inventories or executable pins merely to
  record progress. Functional content hashes and dependency locks remain part of
  their actual contracts.
- Before staging, inspect new files as well as the diff: distinguish maintained
  inputs from disposable outputs. A general request to commit completed work
  does not authorize adding diagnostics or intermediate artifacts. Stage only
  intended source, documentation and product assets; never force-add scratch.
- These rules govern older plans and shared templates. Do not reinterpret
  requests for continuity, verification or comprehensive context as permission
  to retain run output or create another evidence system.

### Worktrees and scratch

- Add linked worktrees only when isolation is needed and repository rules
  permit. Share immutable inputs and download caches; isolate writable outputs,
  generated projects, profiles, ports, device state and credentials.
- Scratch: gitignored `.cache/` in either checkout; short real temp paths only
  when necessary. Check host headroom. Budget 100 GB per repo across checkouts;
  measure free-space delta (`du` overcounts shared extents).
- Verify exact path, ownership and inactivity before cleanup; check for
  surviving processes and unexpected links. Preserve needed results and primary
  build outputs. Clear your disposable scratch at closeout even below budget.
  When retiring a handed-off worktree without unique work, remove its dedicated
  scratch/build tree under repo rules.
- Any agent may remove whole named `.cache/` trees idle >7 days after verifying
  path and inactivity (mtime alone isn't proof). Never prune individual files,
  `.cache/` itself or active, retained or project-managed state. If nothing is
  safe, stop adding scratch and report it.

### Common language and tooling

#### Linked builds

Where linked checkouts are permitted, enter the root development shell in the
checkout you build. Re-enter when switching checkouts. Use normal build commands
there. For scripts, `worktree exec -- COMMAND …` prepares the current checkout
automatically. `worktree prepare [checkout]` is optional.

Use Git’s worktree ID for managed outputs under
`<primary>/.cache/build/<git-id>/`. Keep primary defaults. No separate
registration, ownership tokens or command leases.

#### Store hygiene (Nix)

- **Tooling.** In trusted checkouts prefer pinned file entries where available
  (`nix develop -f dev.nix <shell>`). Even subflakes can acquire the enclosing
  tracked tree, including large assets, before package filesets apply. File
  entries may see untracked inputs.
- **Integration.** Use Git-aware CLI refs: `.#attr`, `/abs/repo#attr`,
  `git+file:///abs/repo` (pin `rev` for exact snapshots), or the flake's `self`
  in Nix. Keep lock updates explicit; use `--no-write-lock-file` for read-only
  flake automation.
- **Acquisition.** Never use CLI `path:` on live checkouts or pass them to
  `builtins.getFlake` (`"/abs/repo"`, `"path:/abs/repo"`, `(toString ./.)`). The
  path fetcher copies the entire tree, including ignored and generated files,
  even offline or in dry runs. Reserve `path:` for prepared inputs.
- **Retention.** Use `--no-link` when retaining nothing. No result links in
  build/cache directories; they pin store paths.

### Plans and parallel work

- Follow the [TODO spec](.agents/plans/README.md#todo-spec). Use
  `.agents/plans/TODO.md` for the index and `<plan>/TODO.md` for live work and
  verification. Only the coordinator reconciles shared plan state.

### Agent material

- Keep current repo-wide architecture, design, UX, contracts and runbooks in
  `.agents/docs/`. Keep useful working notes in `.agents/docs/notes/`, organized
  by subject or owner; promote durable conclusions into the owning doc.
- Keep plan-specific design, research and concise results in `.agents/plans/`.
  Put transient coordination, diagnostic scripts and run output in ignored
  `.cache/`; `.agents` is not a scratch or build-output directory.

### Archive consolidation

- `.agents/archive/` is the only archive root. Keep the archive tracked in Git.
  Consolidate only on explicit user request, not at closeout or on a schedule.
  Keep legacy paths readable until an authorized migration; do not add other
  archive roots.
- Verify the actual checklist, required gates and owning design before moving a
  plan. A Closed label or an accepted checkpoint is not proof of full
  completion. Do not archive an incomplete, blocked or paused plan without
  explicit user authorization for that plan. Keep current guidance and concise
  conclusions with the owner. Archive a completed checkpoint or superseded
  snapshot from unfinished work only if remaining scope stays visible with the
  live owner.
- Archive durable design, decisions and provenance, not raw run output. Use Git
  for previous implementations and experiment history.
- Use `.agents/archive/<year>-q<n>/{plans,docs,notes}/` (e.g. `2026-q4`). File
  by plan closure, document supersession or the events a note records, not by
  the move date. Create only populated buckets: `plans/` for plan records and
  standalone checkpoints, `docs/` for superseded standalone docs, and `notes/`
  for retired notes and handoffs.
- Preserve stable plan IDs, multi-file plan directories and exact verification
  details needed to support the conclusions. Update Closed index links and other
  references in the same change. When reopening an archived plan, restore it to
  the live layout and repair references.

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

Keep generated sources, objects, linked plugins, test binaries and mutable
test state checkout-private. Use ordinary Make commands or
`worktree exec -- make check`.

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
