# Codex Agent Guide

This file provides project-specific instructions for any Codex agent working in this repo.

## Start here

- Read `README.md` and `AGENTS.architecture.md` before making changes.
- Scan `handoff.md` for recent decisions, fixes, and known issues.

## Documentation standards

- Keep docs synchronized with code changes. If behavior, architecture, or runtime flows change, update `README.md` and `AGENTS.architecture.md` in the same PR.
- Update `handoff.md` when a change affects architecture, rendering/input behavior, or platform-specific quirks.
- If a document contains a "Line Index" section, update its line numbers after edits. Use 1-based line numbers.
- Preserve the existing structure and tone of docs; add new sections only when needed.

## Source-of-truth expectations

- `README.md` is the public overview and must stay accurate.
- `AGENTS.architecture.md` is the deep technical reference and should include concrete file pointers.
- `handoff.md` is the current status log and should reflect the latest working conclusions.

## Change hygiene

- Do not introduce backend-specific rendering code inside screens.
- Do not poll hardware input from screens. Input always comes from `TInpState`.
- Keep platform differences isolated in backends and platform/input layers.
- Keep unit filenames 8.3-safe so the DOS build copy step resolves them correctly.
