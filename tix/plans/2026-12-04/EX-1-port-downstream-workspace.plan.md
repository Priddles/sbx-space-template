# EX-1-port-downstream-workspace

<!-- TEMPLATE: Sample docchain, a real use case of spec → plan → progress. Delete `tix/` (see README). -->

Spec: [EX-1-port-downstream-workspace](../../specs/EX-1-port-downstream-workspace/EX-1-port-downstream-workspace.spec.md)

## Context

A downstream workspace was built from this template and has since gained
fixes and conveniences, mixed in with project-specific setup. This plan ports the generic parts.

Based on the downstream workspace `main` (`b2337ba`, refreshed at kickoff from `3e2a1e9`) and this repo at `main` (`898782e`). The
downstream clone is temporary, kept in a scratch directory and never under `src/`.

### Classification of downstream changes

| Change                                                             | Decision        | Reason                                                                                         |
| ------------------------------------------------------------------ | --------------- | ---------------------------------------------------------------------------------------------- |
| `exec` flag order, absolute paths and portable `sed` in `clone`    | Port            | Bug fixes                                                                                      |
| `SANDBOX` name                                                     | Port, derived   | Downstream hardcodes it. Read it from `name:` in `sbxenv.yaml` so there is one place to edit   |
| `run` depends on `setup`                                           | Port            | One command for a first run                                                                    |
| Per-repo git identity (`.gitidentity`, `make git-identity`)        | Port, no names  | Downstream commits its owner's name and email. Ship empty defaults and a command to set yours  |
| reftable clones                                                    | Port as opt-in  | Needed only for repos with case-colliding branch names. `REF_FORMAT=reftable`, default is git's |
| `make` in the base image, `~/.local/bin` on PATH, nvm in the persistent env | Port   | Generic, and the Makefile is unusable in the sandbox without `make`                            |
| Remote Control (entrypoint, setup, login, account fetch, dialogs)  | Port as opt-in  | Claude-specific and needs a different entrypoint. Own kit with its own `*.mk`                  |
| claude.ai connectors and OAuth binding for `mcp-proxy`             | Commented example | Connectors are off by default. The example goes in `sbxenv.local.yaml`'s example               |
| `final-check` skill                                                | Port, empty table | The capture-exit-code and autofix-diff guidance is generic. The gate table is not            |
| Layout guidance in `CLAUDE.md` (several worktrees per repo)        | Port            | Generic                                                                                        |
| AWS CLI, gcloud, uv, yarn, `kit-aws`, `kit-buildcode`, `.aws/config` | Leave out     | Provider- and client-specific                                                                  |
| `sbx login` and `sbx policy init deny-all` in `setup`              | Port as checks  | Running them changes host-wide state. `setup` only warns when either looks missing             |
| Atlassian `allowedMcpServers`, commit/PR attribution removal       | Leave out       | Personal or project policy                                                                     |
| Pinned Node and Yarn, dropped checksums for `scc` and `cs`         | Leave out       | Template keeps `lts/*` and the stronger checksum verification                                  |
| `tix/`, Herdr, push-disabled repo, Windows VM notes, `docs/`       | Leave out       | One team's workflow and environment                                                            |

## 0. Sync and branch

**0.1 — Fetch latest and branch.** Clone the downstream workspace into a scratch directory outside
the repo and `git fetch origin`. If its `main` has moved past `3e2a1e9`, run
`git log --oneline b2337ba..origin/main` and adjust the classification above before fanning out.
In this repo, `EX-1-port-downstream-workspace` already carries the ticket key: use it as-is, only
fast-forwarding if it is behind its upstream. Anything surprising (dirty tree, unrelated commits):
stop and ask.

Code comments written during this work follow the workspace `CLAUDE.md` "Code comments" rules and
never cite this plan, the spec or the ticket.

## Workstreams

| ID  | Workstream                          | Depends on | Scope (files)                                                             | Tasks   |
| --- | ----------------------------------- | ---------- | ------------------------------------------------------------------------- | ------- |
| A   | Makefile fixes and git identity     | —          | `Makefile`, `.gitidentity/*`, `.gitignore`                                | 1.1–1.4 |
| B   | Base image                          | —          | `.sbx/kit-sbx-base/kit-sbx-base.dockerfile`                               | 2.1     |
| C   | Opt-in Remote Control kit           | A          | `.sbx/kit-claude-remote-control/*`                                        | 3.1–3.2 |
| D   | `final-check` skill                 | —          | `.claude/skills/final-check/SKILL.md`                                     | 4.1     |
| E   | Docs and quick start checklist      | A, B, C, D | `README.md`, `CLAUDE.md`, `sbxenv.local.example.yaml`                     | 5.1–5.4 |

## 1. Makefile fixes and git identity (A)

**1.1 — Fix `exec` and `clone`.** `exec` puts `ARGS` before the env files, since `sbx env exec`
reads everything after the files and before `--` as a path. `clone` resolves `.repos` and `src`
from the working directory so it runs from any directory, strips `origin/` with `sed` rather than
a make-escaped parameter expansion, and takes an optional `REF_FORMAT` that is empty by default.
_Acceptance:_ a clone with no `REF_FORMAT` uses git's default ref storage, and `REF_FORMAT=reftable`
reports `reftable` from `git rev-parse --show-ref-format`.

**1.2 — Derive the sandbox name.** `SANDBOX` is read from `name:` in `sbxenv.yaml`, overridable.
_Acceptance:_ renaming the sandbox in `sbxenv.yaml` is the only edit needed for the Makefile.

**1.3 — `setup` and `run`.** `run` depends on `setup`. `setup` is a double-colon rule whose only
step in the shared Makefile is `git-identity`, so kits can add steps without editing it. The
Makefile includes `.sbx/*/*.mk` when present. _Acceptance:_ with no `.mk` files, `make run` still
parses and runs.

`setup` also runs a read-only host check: it warns, without failing or changing anything, when
`sbx` looks logged out or has no network policy, and says which command fixes it. The check must
not need a tool beyond `sbx` and POSIX utilities (no `jq`), and stays silent when `sbx` is absent
or its output isn't recognised, so it can't block a run. _Acceptance:_ with a logged-out `sbx` the
warning names `sbx login` and `make run` still proceeds; with a logged-in, policied `sbx` there is
no output.

**1.4 — Git identity.** `.gitidentity/wrapper.gitconfig` and `repos.gitconfig` hold no identity,
only an include of their `*.local.gitconfig` sibling, which is git-ignored. `make git-identity`
adds the include to the wrapper and every bare clone, and `make clone` adds it to new clones. With
`GIT_NAME` and `GIT_EMAIL` it writes both local files first. It prints the identity each repo
resolves and exits non-zero if any resolves to none. A user with a global git identity needs to do
nothing. _Acceptance:_ with no identity anywhere, exit 1 and a message showing the fix; with only
one of the two variables, exit 1; with both, exit 0 and every repo reports it; a worktree under
`src/` reports the same identity as its bare clone.

_Illustrative pseudocode for the final check:_

```
for each repo in [wrapper] + src/*:
    name, email = git config in repo
    print repo, name, email
    if name or email empty: failed = true
exit 1 if failed
```

## 2. Base image (B)

**2.1 — Generic image fixes.** Add `make` to the apt list. Put `~/.local/bin` on `PATH` for the
user, since Claude Code and `uv tool` install there and Debian's profile only adds it for login
shells. Append the nvm initialisation to `/etc/sandbox-persistent.sh` so `node` resolves in
non-interactive shells. The entrypoint stays `bash -l`. _Acceptance:_ an image built from the
Dockerfile has `make`, and `bash -c 'node --version'` works without a login shell. No completion
script reaches the persistent file.

## 3. Opt-in Remote Control kit (C)

**3.1 — Kit definition.** `.sbx/kit-claude-remote-control/kit-claude-remote-control.yaml` carries
the boot-time account-details fetch (Remote Control exits with "Unable to determine your
organization" without it) and the pre-answered Remote Control prompts. It `requires` the same
kits as `kit-claude`. It is not listed in `sbxenv.yaml`. _Acceptance:_ with the kit unlisted,
`sbx env plan` output is unchanged.

**3.2 — Make fragment.** `remote-control.mk` in the same directory adds a `setup::` step enabling
the sbx `claude.remoteControl` setting when it is off, and a `login` target that creates the
sandbox if needed and runs `claude auth login` in it. The whole file is guarded so it is inert
unless `sbxenv.yaml` or `sbxenv.local.yaml` lists the kit on an uncommented line. _Acceptance:_
deleting the directory leaves `make help`, `make run` and `make setup` working, and with the
directory present but the kit unlisted, `make -n setup` shows no Remote Control step.

## 4. `final-check` skill (D)

**4.1 — Generic skill.** Keep the recipe that runs a gate once and captures its output and exit
code together, and the check that a green autofixing gate did not rewrite the tree. Replace the
per-repo table with an empty one and keep the "unlisted repos" fallback of reading the repo's own
`CLAUDE.md`, README, task runner and CI. Drop everything tied to a ticket tracker or progress
file. _Acceptance:_ no repo name, tracker key or cloud tool appears in the file.

## 5. Docs and quick start checklist (E)

**5.1 — README quick start.** Open with a numbered checklist of what the user must provide, in
order: install Docker Sandboxes, set a git identity (nothing to do if the global one exists), fill
the `TEMPLATE:` markers, clone repos, `make run`. Link each to its detail section. Note that
`sbx login` and a network policy are needed, and that `make run` warns if either is missing. _Acceptance:_ a
reader needs nothing outside the checklist to reach a running sandbox.

**5.2 — README sections.** Add Git Identity and Optional Kits (Remote Control, connectors), and
move the Remote Control troubleshooting entry under the opt-in kit. Document `REF_FORMAT`. Keep
`First Time Setup`, with the `ENTRYPOINT` row mentioning Remote Control, and add a row for the
sample docchain. _Acceptance:_ `git grep -n TEMPLATE:` lists every place a new user edits or
deletes, including each sample docchain file.

**5.3 — `CLAUDE.md`.** Update the layout section: a worktree may be added for a stream instead of
switching one, and the quality gate is resolved through `/final-check`. Add a short git identity
note, and a sample section describing the docchain, marked for deletion. _Acceptance:_ the
sample section is one contiguous block that can be deleted whole.

**5.4 — `sbxenv.local.example.yaml`.** Add a commented example enabling claude.ai connectors,
including the `mcp-proxy` domain in the `anthropic` OAuth binding. _Acceptance:_ the example is
entirely commented out.

## Files to modify

- `Makefile`, `.gitignore`, `.gitidentity/wrapper.gitconfig`, `.gitidentity/repos.gitconfig`
- `.sbx/kit-sbx-base/kit-sbx-base.dockerfile`
- `.sbx/kit-claude-remote-control/kit-claude-remote-control.yaml`, `remote-control.mk`
- `.claude/skills/final-check/SKILL.md`
- `README.md`, `CLAUDE.md`, `sbxenv.local.example.yaml`

## Verification

`make` and `sbx` are not installed in the planning sandbox, so run the checks on the host, or
extract each recipe's shell body and run it in a throwaway repo. In either case:

1. The identity flow in 1.4, including all four cases and a worktree.
2. `clone` with and without `REF_FORMAT`, from a directory other than the repo root.
3. `make -n run` with and without the Remote Control kit directory present.
4. `sbx env plan` before and after the work: no difference unless a kit is opted in. Run
   `make setup` logged out and logged in, per 1.3.
5. `git grep` for the downstream owner's name and email, the client's name and domain, and the
   cloud account ID and SSO URL (take them from the downstream's identity and cloud config files)
   finds no match anywhere in the repo.
6. Delete the downstream scratch clone.

## Resolved questions

1. **Should the template ship per-repo git identity?** → **Yes, with no defaults.** The user named
   git identity as the example of what a quick start must ask for. It changed 1.4 to fail loudly
   rather than commit as nobody.
2. **Should reftable be on by default?** → **No.** It needs git 2.45 and only fixes a
   repository-specific problem. It became the opt-in `REF_FORMAT`.
3. **Should Remote Control be an opt-in kit, or left out entirely?** → **Opt-in kit.** Workstream C
   stands as planned.
4. **Should the template offer optional AWS, gcloud or uv kits?** → **Not yet.** They stay left
   out.
5. **Should `make setup` run `sbx login` and `sbx policy init`?** → **No, but it checks for them.**
   `setup` stays read-only and only warns when either looks missing, without needing `jq`. This
   changed 1.3, 5.1 and the verification list, and the classification row for it.

## Open questions

None.
