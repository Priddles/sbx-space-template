---
name: tix-plan-start
description: >-
  Bootstrap a tix plan + progress file pair from a spec. Use after exiting plan mode, or when
  writing a plan in-conversation for an existing spec ("create plan for tix/specs/..."). Lands the
  plan at tix/plans/<YYYY-MM-DD>/<TICKET>-<slug>.plan.md, scaffolds the sibling .progress.md and
  adds the Spec and Plan cross-references. Run before any source-file changes.
---

<!-- TEMPLATE: Part of the sample docchain. Delete this skill with `tix/` (see README). -->

# /tix-plan-start

Files a plan into `tix/` and creates the progress log that tracks its implementation. This enforces
the **spec → plan → progress** chain: a spec (the what and why) is realised by a plan (the how),
whose execution is tracked live in a progress log. Each file links to its neighbours.

Paths are relative to the wrapper root. Code lives in independent repos under `src/<name>`, run git
for code changes with `git -C src/<name>`. `tix/` is committed to the wrapper repo only and never
reaches a `src/*` repo.

## Ticket and filename convention

- **Ticket key**: the project's tracker key, uppercase in filenames (e.g. `PROJ-123`).
- **Slug**: short kebab-case summary (e.g. `login-rate-limit`).
- **Plan file**: `<TICKET>-<slug>.plan.md`, with sibling `<TICKET>-<slug>.progress.md`.

Take both from the spec or the user. If either is unclear, confirm before writing.

## What a plan contains

A plan says **what** each step must achieve and **where**, not the code that achieves it. The
implementer reads the real code at kickoff.

- Each step states its objective, the files it touches and how to verify it.
- Short illustrative pseudocode only where prose is ambiguous (an ordering, a data shape, a decision
  table). No ready-to-paste functions, diffs or full config blocks.
- Nothing in the plan is copied into source, so code comments never cite the plan, spec or ticket.

## Steps

1. **Fetch the latest base** of every repo the plan touches (`git -C src/<repo> fetch origin`) and
   write the plan against the remote default branch, not whatever is checked out. Record the SHA per
   repo in the plan's `## Context`, so implementation can spot drift. If the wrapper itself is the
   only repo in scope, record its SHA.
2. **Find the spec**: `tix/specs/<group>/<TICKET>-<slug>.spec.md`. If there is none, confirm the
   key and slug with the user.
3. **Write the plan** to `tix/plans/$(date +%Y-%m-%d)/<TICKET>-<slug>.plan.md` (today's date, even
   if the spec is older). Its H1 matches the filename, and a `Spec:` link sits near the top:
   `Spec: [<name>](../../specs/<group>/<name>.spec.md)`.
4. **Open the steps with `## 0. Sync and branch`**, task `0.1`, run by the main thread before any
   subagent: fetch each repo, use the ticket branch as-is if one exists, otherwise branch from the
   fresh base. Anything surprising (dirty tree, in-progress merge) means stop and ask. Write it with
   concrete values, not placeholders. It is not a workstream.
5. **Add a `## Workstreams` table** splitting the work into parallel-runnable slices:

   ```markdown
   | ID  | Workstream | Depends on | Scope (files) | Tasks   |
   | --- | ---------- | ---------- | ------------- | ------- |
   | A   | …          | —          | …             | 1.x–1.y |
   ```

   Two streams that can run in parallel must not share a file. If they would, move the shared
   file's edits into a third stream that depends on both. Prefer more, smaller streams.
6. **Number the questions.** `## Open questions` is a numbered list (`None.` when empty). An
   answered question moves to `## Resolved questions` with its answer and what it changed. Never
   annotate in place.
7. **Optional critique round**: for non-trivial plans, spawn reviewers in parallel (one message,
   several `Agent` calls, `model: "sonnet"`), one per lens: correctness against the spec, and
   workstream decomposition. Brief them cold, ask for findings only, under 400 words. Fold in what
   you agree with. At most two rounds.
8. **Create the progress file** next to the plan:

   ```markdown
   # <TICKET>-<slug> Progress Log

   Tracks task progression and decisions while implementing [`<name>.plan.md`](./<name>.plan.md).

   ## Tasks

   | #   | Workstream | Task | Status |
   | --- | ---------- | ---- | ------ |

   ## Repos touched

   ## Decisions

   ## Insights

   ## Verification

   ## Notes
   ```

   Pre-fill the tasks table from the plan, starting with `0.1` (workstream `—`), grouped by
   workstream. Pre-fill `## Repos touched` with `branch <tbd>`.
9. **Add a `Plan:` link to the spec**, mirroring the plan's `Spec:` link.

## After this skill

**Stop.** Filing a plan is not a kickoff. Don't touch source files until the user says to build
("implement the plan", "go"). Answering questions and "change X" requests are plan edits: fold them
in, then wait. If it's ambiguous, ask in one line.
