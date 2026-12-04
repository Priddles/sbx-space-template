# EX-1-port-downstream-workspace

<!-- TEMPLATE: Sample docchain, a real use case of spec → plan → progress. Delete `tix/` (see README). -->

Plan: [EX-1-port-downstream-workspace](../../plans/2026-12-04/EX-1-port-downstream-workspace.plan.md)

## Goal

Bring the improvements made in a downstream project workspace (the downstream workspace, built from
this template) back into the template, without bringing its project-specific choices with it.

## Principles

1. **Make no assumptions about the user or project.** A user can delete any option or kit with one
   `rm` and a line in `sbxenv.yaml`, and what is left still works. Nothing is hardwired to a cloud
   provider, LLM, harness, person or client.
2. **Easy to start.** Sane defaults where one exists, and a quick start checklist that names
   everything the user must supply (for example their git identity).

## Requirements

1. Each change in the downstream workspace is classed as **port**, **port as opt-in** or **leave
   out**, with the reason recorded in the plan.
2. Ported behaviour works with no configuration beyond the quick start checklist.
3. Opt-in behaviour lives in its own kit directory. Deleting the directory, or never listing it in
   `sbxenv.yaml`, leaves no dangling reference in the Makefile, README or other kits.
4. The README opens its quick start with a checklist of what the user must provide, in order.
5. No committed file contains a real person's name or email, a client name, an account ID or a
   private URL.

## Exemptions

- Cloud tooling and endpoints (AWS, gcloud), language tooling beyond Node (uv, yarn) and the
  client-specific kits built on them.
- The downstream ticket workflow tied to one tracker, its multi-agent fan-out tooling and its
  push-disabled repository.
- Windows VM notes and anything else that describes one team's environment.
- This sample docchain itself is the only `tix/` content the template ships, and is marked for
  deletion.

## Implementation hints

- Downstream changes show up as a diff of the two repos' shared files plus the files only the
  downstream repo has.
- Kits can contribute make targets from a `*.mk` file in their own directory, which keeps opt-in
  commands out of the shared Makefile.
