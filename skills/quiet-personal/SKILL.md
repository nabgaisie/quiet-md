---
name: quiet-personal
description: Search, read, edit and organize notes in the Quiet Personal macOS fork, or check its encrypted sync status. Use for requests about Quiet Personal or its personal library. The original Quiet app has a separate library.
---

# Quiet Personal

Use `quiet-personal` for this app. The command `quiet` accesses the original Quiet installation. If the personal command is missing from PATH, try `~/.local/bin/quiet-personal` and verify its version. Do not substitute the original CLI.

- Run `quiet-personal folders --json` to check which folders this copy has open. Target the intended folder explicitly when there is more than one.
- Use `quiet-personal skill` for the bundled guide and `quiet-personal help COMMAND` for details. Read with `outline` and `read` before making a change. Use the CLI for writes so links, version history and conflict checks work. If a reference is stale, read the document again.
- Verify edits by reading back the changed section. For sync questions, use `quiet-personal sync status --json` and `quiet-personal sync e2ee status --json`. Report sync and encryption separately. Avoid printing private note text, pairing links, tokens or recovery codes in diagnostics.
