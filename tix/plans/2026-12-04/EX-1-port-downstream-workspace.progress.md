# EX-1-port-downstream-workspace Progress Log

<!-- TEMPLATE: Sample docchain, a real use case of spec → plan → progress. Delete `tix/` (see README). -->

Tracks task progression and decisions while implementing
[`EX-1-port-downstream-workspace.plan.md`](./EX-1-port-downstream-workspace.plan.md).

## Tasks

| #   | Workstream | Task                                                              | Status |
| --- | ---------- | ----------------------------------------------------------------- | ------ |
| 0.1 | —          | Fetch downstream; use ticket branch                               | done   |
| 1.1 | A          | Fix `exec` and `clone`, add optional `REF_FORMAT`                 | done   |
| 1.2 | A          | Derive `SANDBOX` from `sbxenv.yaml`                               | done   |
| 1.3 | A          | `run` depends on `setup::`; include `.sbx/*/*.mk`; warn-only `sbx` check | done   |
| 1.4 | A          | Git identity: `.gitidentity`, `make git-identity`, `.gitignore`   | done   |
| 2.1 | B          | Base image: `make`, `~/.local/bin` on PATH, nvm in persistent env | done   |
| 3.1 | C          | Remote Control kit definition                                     | done   |
| 3.2 | C          | Remote Control `*.mk` (setup step, `login`)                       | done   |
| 4.1 | D          | Generic `final-check` skill                                       | done   |
| 5.1 | E          | README quick start checklist                                      | done   |
| 5.2 | E          | README: identity, optional kits, `REF_FORMAT`, deletion markers   | done   |
| 5.3 | E          | `CLAUDE.md` layout, identity and sample docchain section          | done   |
| 5.4 | E          | `sbxenv.local.example.yaml` connectors example                    | done   |

## Repos touched

- `.` (the wrapper itself, WS A–E), branch `EX-1-port-downstream-workspace`

## Decisions

### Planning

- **A first implementation pass was rolled back.** It started editing before a plan existed and
  ported by feel. The plan's classification table replaces that, and the earlier pass's useful
  findings are folded into it.
- **The docchain is generic.** The downstream ticket skill carries a tracker key format and
  project rules. The template's `/tix-plan-start` keeps the chain mechanics and drops the rest.
- **Open questions answered before kickoff** (opt-in Remote Control, no optional cloud kits, and
  `setup` warns about a missing `sbx` login or policy instead of fixing it). Folded into the plan
  and moved to its Resolved questions.
- **The optional critique round was skipped.** The plan is small and its scope is a diff the author
  has already read in full.

### Kickoff

- **Downstream drift checked at kickoff**: four commits since the planning ref, all ticket (`tix/`)
  work. No shared file changed, so the classification is unchanged and the planning ref moved to
  `b2337ba`.

- **The Remote Control `.mk` is guarded on the kit being listed.** Found while verifying: the
  Makefile includes `.sbx/*/*.mk` by directory, so shipping the kit made its `setup::` steps run
  for every user, which broke opt-in. The file now wraps itself in an `ifneq` on a `grep` of the
  sbxenv files, and the plan's 3.2 was revised to match.

## Insights

- Neither `make` nor `sbx` is installed in the sandbox, and `make` has no apt candidate there.
  Real `make` is reachable through a container once the proxy variables are passed in. Shell recipes can still be exercised by extracting each recipe's body, un-escaping `$$`
  and substituting variables. A sandbox built from the updated image has `make` (task 2.1).
- `GIT_NAME` and `GIT_EMAIL` are used rather than `NAME` and `EMAIL`: `EMAIL` is read by git and
  some shells, so an exported one would silently become the identity.
- In a `set -e` shell recipe, `[ -d x ] && cmd` as the last statement of a loop aborts the recipe
  when the test fails. Use `if`.

- **The `sbx` check guesses `sbx`'s output.** It warns on an `authentication` check whose status is
  `fail` or `error`, and when `sbx policy ls` succeeds with no `default-` rule. Both are untested
  against a real `sbx`, so confirm them on a host.
- A `make` recipe test harness must keep a line's trailing backslash: `make` hands it to the shell,
  which treats it as a continuation. Stripping it makes a line starting with `|` a syntax error
  that real `make` would not hit.

- The sandbox's global git excludes ignore `.sbx`, so a new kit directory is invisible to
  `git status` and needs `git add -f`. Files already tracked are unaffected.

## Verification

Run with real GNU Make 4.4.1 and git 2.47 in a container (`debian:trixie-slim`, with the sandbox's
proxy variables passed in, since the container cannot reach the mirror otherwise). `sbx` is not
available, so its output formats stay unverified.

| #   | Check                                                                          | Result |
| --- | ------------------------------------------------------------------------------ | ------ |
| 1   | `make git-identity`: no identity, one variable, both, worktree equals its bare clone | Pass: exit 1 with the fix, exit 1, exit 0 and every repo reports it, identical email |
| 2   | `clone` default and `REF_FORMAT=reftable`, from `/` with `make -C`             | Pass: `files` and `reftable`; a repeat clone exits 1 |
| 3   | Makefile with the Remote Control directory present, unlisted                   | Pass after the guard: `make -n setup` shows no Remote Control step |
| 3   | Same, listed in `sbxenv.local.yaml` or `sbxenv.yaml`                           | Pass: settings and login steps appear |
| 3   | Same, listed on a commented-out line                                           | Pass: no step |
| 3   | Directory deleted                                                              | Pass: `make help` and `make -n run` work |
| 4   | `sbx env plan` before and after                                                | Not run: `sbx` is unavailable. Only `sbxenv.yaml` is unchanged by this work |
| 4   | `setup` warnings against a stub `sbx`                                          | Pass: warns on failed login and on no policy, silent when healthy or `sbx` absent. Real `sbx` output unverified |
| 5   | Leak grep for the downstream owner, client, domain, account ID and SSO URL     | Pass: no match |
| 6   | Delete the downstream scratch clone                                            | Done, with the test image and scratch files |

`make exec` puts `ARGS` before the env files, confirmed with `make -n exec`. The Dockerfile passes
`docker build --check`, but no image was built, so `make` and `node` in a non-interactive shell are
unconfirmed. No project gate exists for this repo, so `/final-check` was not run.

### End-to-end first-time setup (2026-12-04)

After `sbx reset` and a full Docker prune, the Quick Start was followed in a fresh clone of the
template, using real `sbx` v0.55.0.

| Step                                     | Outcome                                                                           |
| ---------------------------------------- | --------------------------------------------------------------------------------- |
| `make setup` without global identity     | Pass: stops with the `make git-identity` command                                  |
| `make setup` before `sbx login`          | Fail, then fixed: daemon down after reset, `diagnose` skips auth, no warning      |
| `make setup` before `sbx policy init`    | Fail, then fixed: `policy ls` exits 1 with "not been initialized", no warning     |
| `make clone`, `make run` in the app terminal | Fail, then fixed: `safe.bareRepository=explicit` breaks `git -C <bare>`       |
| `make run ARGS=--force`                  | Pass: image builds, 10 install commands pass, shell attaches                      |
| In sandbox: identity, gitconfig, tools, MCP | Pass: `cs`, `scc`, `chromium`, `claude`, 5 MCP servers connected                |
| In sandbox: `git fetch` over https       | Fail, then fixed: smart HTTP POSTs to `git-upload-pack`, kit allowed GET/HEAD only |
| `git grep -n TEMPLATE:` vs README table  | Gap fixed: `final-check` skill markers were not in the table                      |

The setup checks now key off `sbx policy ls` messages only. Push over https was not exercised past
the credential prompt. Signing in to Claude inside the sandbox was left to the user.

## Notes

- Kickoff given after the open questions were answered. Workstreams A, B and D ran in parallel,
  then C, then E.
