---
name: final-check
description: >-
  Run a repo's canonical quality gate once, as the last step after all work on a repo under
  src/<repo> is complete. Use when asked to "run the final check", "run the gate" or "verify
  before pushing". Do not use while iterating; use fast calls scoped to the change instead.
---

<!-- TEMPLATE: Fill in the table below, one row per repo under src/. The skill works with the table
empty (it falls back to "Unlisted repos"). Delete this skill whole if you don't want it. -->

# /final-check

The "is this done and clean" gate for a repo. Run it **once, at the end**, after the work is
complete, and before opening a PR. While iterating, run only what covers your change (one test
file, one linter target): the full gate is slow.

## The gate per repo

Each repo lives at `src/<repo>`, and its gate runs from inside that directory.

| Repo | Gate command |
| ---- | ------------ |
| <!-- TEMPLATE: add a row per repo, e.g. `my-repo` with its install and test command --> | |

### Unlisted repos

A repo with no row has no recorded gate. Don't guess. Resolve it from the repo itself, in order:
its own `CLAUDE.md` or final-check skill, its README's contributing or testing section, then its
task runner (`package.json` scripts, `Makefile`, `Taskfile`, CI workflows). Prefer what CI runs.
Tell the user which command you picked and why, and offer to add a row to the table above.

## Steps

1. Confirm the work is finished. If you're still iterating, stop.
2. List the repos the change touched. Each gets its own gate, run independently.
3. Snapshot and run each gate with the recipe below, verbatim.
4. After a green gate, compare the tree to the snapshot (see below).
5. Report per repo the `GATE_EXIT` value and the final summary line. `GATE_EXIT=0` is the only
   pass. On any other value, read the captured log rather than re-running, and say explicitly if
   the failure is pre-existing or environmental.

## Run once, capturing output and exit code together

Never run the gate twice, once to read errors and again to get the exit code. A trailing pipe
(`| tail`, `| head`, `| grep`) makes the shell report that command's exit status, so a failed or
killed gate looks like a pass, and `tail`/`head` discard the failure detail. Capture both at once:

```sh
cd src/<repo> \
  && git diff > /tmp/pre-gate-<repo>.diff \
  && <gate command> 2>&1 | tee /tmp/final-check-<repo>.log; echo "GATE_EXIT=${PIPESTATUS[0]}"
```

`${PIPESTATUS[0]}` is the gate's exit code, not `tee`'s. `GATE_EXIT=137` with a log ending in a
bare `Killed` is an out-of-memory kill: free memory before re-running.

## A green gate can still leave a failing tree

Gates that autofix (format or lint `--fix`, codegen) rewrite files after the checks pass, which can
undo what made them pass. Your tree is already dirty, so compare against the snapshot, not
`git status`:

```sh
git -C src/<repo> diff | diff /tmp/pre-gate-<repo>.diff - && echo "gate rewrote nothing"
```

- No difference: report the pass.
- A difference: read it. A pure formatting or import-order rewrite is the gate doing its job, so
  keep it. A rewrite that undoes something you added is the trap: re-express the change in a form
  the autofix leaves alone, then run the gate once more. That is the one legitimate second run.

If you forgot the snapshot, re-run only the non-mutating half of the gate (type-check, build, lint
without `--fix`) instead of the whole thing.
