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
| `.sbx/kit-sbx-base/kit-sbx-base.dockerfile` | Sandbox `ENTRYPOINT` for the chosen harness                             |
| `tix/`, `.claude/skills/tix-plan-start`     | Delete the sample docchain, or keep the layout (see below)              |

## Quick Start

Install [Docker Sandboxes](https://docs.docker.com/ai/sandboxes/install) and run:

```sh
make run ARGS=--force
```

to start the sandbox (see [Local Overrides](#local-overrides)). You can then SSH in using:

```sh
sbx setup ssh # Update ssh config to connect through sandboxd
ssh $SANDBOX_NAME.sbx # TEMPLATE: Fill with final sandbox name
```

## Top Level Directories

| Name            | Description                                          |
| --------------- | ---------------------------------------------------- |
| `.devcontainer` | Devcontainer setup (uses same base image as sandbox) |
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

<!-- TEMPLATE: List the clone command for each of the project's repositories. -->

How you use the worktrees from there is up to you: keep `src` on the default branch and add your
own worktrees for feature work, or switch branches in `src` directly.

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

Pass extra `sbx` flags with `ARGS`, e.g. `make run ARGS="--force --env-arg gitconfig=/x"` and
`make exec CMD="npm test"`. Passing file paths makes `sbx` skip `~/.sbxenv.yaml`.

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

## Troubleshooting

### Claude Code Remote Control disconnects

If `/remote-control` reports "Remote Control disconnected" shortly after starting inside the sandbox,
enable Remote Control in sbx on the host:

```sh
sbx settings set claude.remoteControl true
```

