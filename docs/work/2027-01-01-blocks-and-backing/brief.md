# Brief: Parts that belong together in a frame, and a background that hides the game
Asked by Krowi (maintainer). Source: Krowi_Vendorer's move to this library; the look of its rule pages.
Status: signed (agent, 2027-01-01)

## What you want and why
The page of a rule in Krowi_Vendorer is a list of item types and conditions, each with rows of its own. Drawn as plain rows, nothing says which rows belong together, and "remove" needs a button row per part. Behind the text the game's names and quest text shine through. The outcome: each part stands in a thin frame with a small red cross that removes it, and the window lets almost nothing of the game through.

## Done when
1. An element `{ Kind = "Block", Elements, Remove }` draws its elements in one frame. Without elements it draws nothing. The addon's own elements are not changed. Evidence: headless BL1.
2. `Remove`, an execute option, is a small red cross at the right end of the first row. It asks first with `Confirm`, explains itself under the mouse, hides by `IsHidden` and greys out by `IsDisabled`, also when that changes while the page is open. Evidence: headless BL2 and BL3, and a click in game.
3. A frame the list uses again for a row outside a block shows no block and no cross, also when that row errors. A row found by the search stands without its block. Evidence: headless BL2 and BL3.
4. A table whose titles are all empty keeps a gap of 4 instead of its titles' row, unless it sorts. Evidence: headless T11 and T12.
5. The window's background is the game's own flat colour once more at 95%, on every client. Evidence: in game.
6. Every changed file raises its minor; `CLAUDE.md`'s table and the changelog's `## 2.3` say so.
7. Krowi approves the look on Retail. Then the test set of the playbook, `/code-review` and `krowi:taint-reviewer`.

## Decisions
By Krowi: the look, in Krowi_Vendorer's rule pages on Retail (2027-01-02).

Decided by the session:
- **A block's rows are the page's own kinds,** each a copy with a mark; the frame is drawn on the list's frame behind the row. So search, help and refresh treat them as any row, and every kind can stand in a block.
- **The cross has no place of its own.** It lies 36 from the right of the first row, so the header tells an addon which rows cannot be first. Moving those rows' controls aside would move them out of line with the rest of the page.
- **No block in a block.** Nothing needs it, and the header says so.
- **The background lies over the template's,** not behind it: both are the same flat colour on all six clients, and the border covers its corners.

Brief check: none; the work was built from Krowi's look at the pages, and the code review's eight findings were used as its cases.

## Rollout
1. Build, headless suites, look on Retail through Krowi_Vendorer.
2. `/kotest all` on Retail and Mists, reviews, pull request, merge.
3. **Gated:** the 2.3 release, on Krowi's go. Krowi_Vendorer cannot ship its rule pages before it.

## Undo
Revert the merge commit before the release. After it the kind stays (the contract only grows).

## Areas of concern
- Data leaving the machine, money, live devices, anything irreversible: none.
- Two copies: an older `RowMixins.lua` with the newer `Kinds.lua` draws the rows without a frame or a cross; an older `WindowPage.lua` does not update the cross on a refresh.
- Consumers: every addon's tab gets the darker background. The contract grows only.
- Taint: no hook and no Blizzard frame is written to.

### Rules nothing enforces
The cross's place (the header says which rows cannot be first); raising the minors.

## Needs you
The 2.3 release.

## Out of scope
Blocks in the test addon's fixture tab: Krowi_Vendorer's pages show them in game.
