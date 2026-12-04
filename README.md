# sbx-space-template

<!-- TEMPLATE: Update title and description for the project. -->

Launch point for sandboxed workspace wrapper.

## First Time Setup

After creating a project from this template, update the places below. Each one is marked with a
`TEMPLATE:` comment, so `git grep -n TEMPLATE:` lists any that are left.

| File                                        | Update                                                                  |
| ------------------------------------------- | ----------------------------------------------------------------------- |
| `README.md`                                 | Title, description, sandbox name in the SSH command, and clone commands |
| `sbxenv.yaml`                               | Sandbox `name`                                                          |
| `.devcontainer/devcontainer.json`           | Devcontainer `name`                                                     |
| `sbx-space-template.code-workspace`         | Rename the file, and add each `src/<repo>` to `folders`                 |
| `.sbx/kit-sbx-base/kit-sbx-base.dockerfile` | Sandbox `ENTRYPOINT` for the chosen harness (`claude remote-control` for [Remote Control](#remote-control)) |
| `.claude/skills/final-check/SKILL.md`       | One row per repo with its quality gate command                          |
| `tix/`, `.claude/skills/tix-plan-start`     | Delete the sample docchain, or keep the layout (see below)              |

## Quick Start

What you need to provide, in order:

1. **Docker Sandboxes**, installed ([guide](https://docs.docker.com/ai/sandboxes/install)), plus
   `git` and `make`.
2. **A git identity.** Nothing to do if your global git config has `user.name` and `user.email`:
   it is used here and copied into the sandbox. To commit as someone else in this workspace, run
   `make git-identity GIT_NAME="Your Name" GIT_EMAIL=you@example.com` (see
   [Git Identity](#git-identity)). `make run` stops with that command if no identity resolves.
3. **A Docker sign-in and a network policy**: `sbx login`, then `sbx policy init <policy>`. `make
   run` warns if either looks missing, and changes neither for you.
4. **Your project's details**: fill in each marker that `git grep -n TEMPLATE:` lists (see
   [First Time Setup](#first-time-setup)).
5. **Your repositories**: `make clone URL=<url>` for each (see [Repositories](#repositories)).
6. **Start the sandbox**, then sign in to your coding assistant inside it (for Claude Code, run
   `claude`):

```sh
make run ARGS=--force
```

`make run` first runs `make setup`. See [Local Overrides](#local-overrides) for personal settings.
You can then SSH in using:

```sh
sbx setup ssh # Update ssh config to connect through sandboxd
ssh $SANDBOX_NAME.sbx # TEMPLATE: Fill with final sandbox name
```

## Top Level Directories

| Name            | Description                                          |
| --------------- | ---------------------------------------------------- |
| `.claude`       | Workspace skills (`/final-check`, `/tix-plan-start`) |
| `.devcontainer` | Devcontainer setup (uses same base image as sandbox) |
| `.gitidentity`  | Git author per repo ([Git Identity](#git-identity))  |
| `.repos`        | Bare clones of the project's repositories (ignored)  |
| `.sbx`          | Docker sandbox kits                                  |
| `src`           | One worktree per repository (ignored)                |
| `tix`           | Sample docchain: spec, plan and progress (deletable) |
| `CLAUDE.md`     | Workspace-wide guidance for the coding assistant     |
| `Makefile`      | Workspace commands and `sbx env` wrappers            |

## Repositories

Each repository is cloned bare into `.repos`, with a worktree of its default branch in `src`:

```sh
make clone URL=<url> [REPO=<name>]
```

Clones start shallow and without file contents, which are fetched as needed. Run
`git fetch --unshallow` in a worktree for full history.

Refs use git's default storage. If a repository has branch names that differ only in case, which
can't coexist as files on macOS, add `REF_FORMAT=reftable` (git 2.45 or later). Tools that read
`.git` directly rather than through the git CLI may not support it.

<!-- TEMPLATE: List the clone command for each of the project's repositories. -->

How you use the worktrees from there is up to you: keep `src` on the default branch and add your
own worktrees for feature work, or switch branches in `src` directly.

## Git Identity

By default every repo commits as your global git identity. To use another one in this workspace
without touching your global config, run:

```sh
make git-identity GIT_NAME="Your Name" GIT_EMAIL=you@example.com
```

That writes two git-ignored files in `.gitidentity`, which the wrapper and every clone include:

| File                                           | Applies to                       |
| ---------------------------------------------- | -------------------------------- |
| `.gitidentity/wrapper.gitconfig`               | This wrapper repo                |
| `.gitidentity/repos.gitconfig`                 | Every repo in `.repos` and `src` |
| `.gitidentity/{wrapper,repos}.local.gitconfig` | Your identity (git-ignored)      |

Run it without arguments after cloning repos some other way: it adds the include to every clone
and prints the identity each repo resolves, failing if any has none. `make setup` runs it too, and
`make clone` adds the include to new clones. To share a default with a team, commit a `[user]`
block to `wrapper.gitconfig` or `repos.gitconfig` above its include. Repo-level config beats global
config, so these identities win over `~/.gitconfig` and the gitconfig copied into the sandbox.

## Environment

`sbx env run` and the devcontainer both build `.sbx/kit-sbx-base/kit-sbx-base.dockerfile`, so
anything that must be the same in both belongs in that image, not in a lifecycle hook,
`postCreateCommand` or init script. Only coding assistants and their tooling are sandbox-only: the harness kits listed in `sbxenv.yaml`
and `.sbx/kit-code-search`, which adds a skill preferring cs, scc and the searchcode MCP server (the
harness kit registers them).

| Where                                   | What goes there                                                 |
| --------------------------------------- | --------------------------------------------------------------- |
| `.sbx/kit-sbx-base/files/bash.bashrc.d` | Interactive shell config for every user (`*.sh`, in name order) |
| `.sbx/kit-sbx-base/files/skel`          | Default dotfiles copied into the user's home                    |
| `~/.bashrc`, `~/.bash_aliases`          | Personal shell config, never committed                          |

Included conveniences: `cs` and `scc` (code search and metrics), `fzf` (CTRL-R/CTRL-T/ALT-C),
`zoxide` (`z`, `zi`), `direnv` (also loads `.env`), alias completion via `complete-alias`, and the
aliases `dc` (`docker compose`), `g`, `ll` and `nr`.

The base image includes Chromium (`/usr/bin/chromium`). The harness kit registers the Chrome
DevTools MCP server during sandbox install.

## Local Overrides

Personal settings (env vars, extra kits or mounts, resources, host gitconfig path) go in
`sbxenv.local.yaml`, which is git-ignored. Start from the example:

```sh
cp sbxenv.local.example.yaml sbxenv.local.yaml
```

`sbx` does not discover that file itself, so use the `Makefile`, which passes it after `sbxenv.yaml`
whenever it exists. Maps merge by key, lists append and later scalars win.

| Command          | Runs                                                    |
| ---------------- | ------------------------------------------------------- |
| `make plan`      | `sbx env plan` (show changes without applying)          |
| `make create`    | `sbx env create` (create without attaching)             |
| `make run`       | `sbx env run` (create if needed, then attach)           |
| `make exec`      | `sbx env exec -- $CMD` (default `bash`)                 |
| `make rm`        | `sbx env rm`                                            |
| `make setup`     | Host checks that `make run` does first                  |
| `make git-identity` | Set and check the git identity ([Git Identity](#git-identity)) |

Pass extra `sbx` flags with `ARGS`, e.g. `make run ARGS="--force --env-arg gitconfig=/x"` and
`make exec CMD="npm test"`. Passing file paths makes `sbx` skip `~/.sbxenv.yaml`.

## Optional Kits

`sbxenv.yaml` lists the kits that are on. To drop one, delete its line and its directory in `.sbx`:
nothing else refers to it. These are off by default.

### Remote Control

`.sbx/kit-claude-remote-control` makes the sandbox usable with `claude remote-control`:

1. List it after `.sbx/kit-claude`, in `sbxenv.yaml` or `sbxenv.local.yaml` (lists append). Until
   a file lists it, the kit's make targets do nothing.
2. Change the sandbox `ENTRYPOINT` in `.sbx/kit-sbx-base/kit-sbx-base.dockerfile` to
   `["claude", "remote-control"]`.
3. `make run`. The kit adds to `make setup`: it turns on the sbx `claude.remoteControl` setting and,
   if no Claude token is stored on the host, runs `make login`, which signs in inside the sandbox.
   Open the printed URL on the host, approve, and paste the code back. Later sandboxes start logged
   in.

On each boot the kit makes one small request when Claude Code has no account details yet, because
without them `claude remote-control` exits with "Unable to determine your organization". It also
pre-answers the Remote Control prompts, which the Claude kits would otherwise reset on every
create.

If `/remote-control` reports "Remote Control disconnected", or Claude Code exits with "Remote
Control could not renew this environment's credential", the sbx setting is off: run `make setup`.
`sbx reset` turns it off again.

### claude.ai connectors

Off by default (`ENABLE_CLAUDEAI_MCP_SERVERS` in `sbxenv.yaml`). `sbxenv.local.example.yaml` has the
settings to turn them on, including the `mcp-proxy` domain for the `anthropic` OAuth binding:
without it every connector fails with "claude.ai rejected the session token". A connector showing
"Needs authentication" in `claude mcp list` needs signing in on claude.ai, not in the sandbox.

## Sample Docchain

<!-- TEMPLATE: Sample docchain. Delete this section with `tix/` (see First Time Setup). -->

`tix/` holds a real use case of the spec → plan → progress chain that `CLAUDE.md` describes: the
work of bringing a downstream workspace's improvements back into this template. Read it to see
what each file looks like, then use `/tix-plan-start` for your own work.

| File                                        | Role                                                    |
| ------------------------------------------- | ------------------------------------------------------- |
| `tix/specs/EX-1-*/*.spec.md`                | What and why: goal, principles, requirements, exemptions |
| `tix/plans/<date>/EX-1-*.plan.md`           | How: classified decisions, workstreams, acceptance      |
| `tix/plans/<date>/EX-1-*.progress.md`       | Live log: tasks, decisions, insights, verification      |

To remove it, delete `tix/`, `.claude/skills/tix-plan-start`, the "Tix documentation chain"
section of `CLAUDE.md`, and this section. `git grep -n TEMPLATE:` lists each one.
