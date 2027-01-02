# Plan: Parts that belong together in a frame, and a background that hides the game
Brief: [brief.md](brief.md). Status: testing

## Files that change
- `Kinds.lua` (3): the kinds `Block` and `BlockEdge`, a table without titles, the block drawn before its row.
- `RowMixins.lua` (4): `DrawBlock`, `RefreshBlock`, the contract header. `RowFrames.lua` (4): the edge's empty row.
- `WindowPage.lua` (3): a refresh reaches the cross. `WindowFrame.lua` (2): the background.
- Tests: suites `Table` (T11, T12, BL1 to BL3) and `Structure` (S6).
- `CLAUDE.md` (minors), `_Packaging/Changelog.md` (`## 2.3`).

## Order of work
1. Code and headless suites.
2. Krowi's look through Krowi_Vendorer.
3. Reviews, `/kotest all` on Retail and Mists, pull request, merge.

## Risks
- The background reads differently on a Classic client: the Mists run's pictures show it.

## Proof
- `lua.exe Tests\headless\run.lua`: 247 passed, 0 failed.
- `Run-GameTests.ps1 all -Client Retail`, then `-Client Classic`: still to run.

## Follow-ups
None.

## Review findings
| Finding | Fixed in | Lesson |
|---|---|---|
| Taint review: none | | |
| Code review: the cross ignored its option's `IsHidden` and `IsDisabled` | `RowMixins.lua`, `WindowPage.lua`; BL3 | A new control reads both, when it is drawn and on a refresh |
| Code review: the cross lies on the controls of some first rows (keys, a table, a dropdown with a button) | `RowMixins.lua`'s header says which rows cannot be first | none: a limit of the contract |
| Code review: an untitled table that sorts lost its arrow | `Kinds.lua`; T12 | none |
| Code review: the undo arrow stayed after the mouse left by way of the cross | `RowMixins.lua` | none |
| Code review: a row that errors kept the block its frame had before | `Kinds.lua` | What a pooled frame shows is set before the row that may error |
| Code review: a block in a block loses its cross | the header says a block holds no other block | none |
| Code review: the background lies over the template's, not behind it | accepted: the same flat colour on all six clients, seen on Retail; the comment corrected | none |
