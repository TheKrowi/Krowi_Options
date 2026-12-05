# Brief: Krowi_Options's layer of the way of working
Asked by Krowi (maintainer). Source: idea (2026-12-05: "Onboard the library first to use claude global, the brief way of working").
Status: done (2026-12-05; signed by Krowi 2026-12-05, merged in #18, `78e478a`; list line in claude-global #1, `82892f1`). Done when 2: `PASS Krowi_Options`. Done when 3: `Upload stability: alpha (from docs/sdlc-playbook.md)`.

Builds on the global `ai-native-sdlc` skill (`claude-global`) and the kit's layer `Krowi_ClaudeKit/WowPlaybook.md`. This brief holds only this repo's layer; what those two already say is not repeated.

## What you want and why

Krowi_Options works the way Krowi_AchievementFilter and Krowi_ExtendedVendorUI do before its next work item (the Profiles page and the question before a button row runs, KAF's deep dive item 1): one signed brief per item, follow-ups that come back on their date, and the release preflight and the global playbook check reading this repo's lifecycle facts from one file, `docs/sdlc-playbook.md`.

## This repo's layer

`docs/sdlc-playbook.md`, in the global template's shape, building on `WowPlaybook.md`. Lifecycle facts move into it from `CLAUDE.md`, not copied; `CLAUDE.md` keeps the rest (code, contract, how to test).

- **Integration branch and remote:** as `WowPlaybook.md`; work branches `feature/`, `fix/` or `docs/<id>-<slug>`. Straight to `main`: none beyond the kit's (the release commit, a closing commit).
- **Work folder:** as `WowPlaybook.md`, with `brief.md` and `plan.md`; folders from before 2026-12-05 keep their `intent.md`, `spec.md`, `plan.md` and `gates.md`.
- **Follow-ups:** as `WowPlaybook.md`.
- **Areas of concern:** as `WowPlaybook.md`, plus: two copies and the LibStub minors (`CLAUDE.md`, *Versioning*); the frozen contract and its consumers (`CLAUDE.md`, *Consumers*); the six clients the TOC claims, Titan argued from source only; the taint-sensitive areas (`CLAUDE.md`); the library's own CurseForge locale project.
- **Feedback loop:** as `WowPlaybook.md`, plus the headless suites (`Tests\headless\run.lua`, every suite on every change) and `/kotest` through `.claude\tools\Run-GameTests.ps1`. KAF's suites do not validate the library (Krowi, 2026-11-07; moved from `CLAUDE.md`). The in-game test set before work closes: `Run-GameTests.ps1 all` on Retail and Mists; Forever, Era and Anniversary at the release's two-copy gate (D1).
- **Checks before a merge:** as `WowPlaybook.md`, plus `krowi:taint-reviewer` after a change to a taint-sensitive area (moved from `CLAUDE.md`, whose list stays).
- **Releases, test target and production:** as `WowPlaybook.md`: `krowi:release` from the main checkout `Krowi_Libraries\Krowi_Options`; uploads `--stability alpha` until Krowi says otherwise (moved from `CLAUDE.md`; the preflight reads the playbook first); the gate is the kit's two-copy test on all five clients the kit can start (`skills/release/TwoCopy.psd1`), so no `.claude\release-gate.ps1`.
- **Standing permissions:** as `WowPlaybook.md`, plus `gh` and git writes on `TheKrowi/Krowi_Options` without asking: push a work branch, open its PR against `main`, comment, label and merge it (Krowi, 2026-11-06 and 2026-12-02; moved from `CLAUDE.md`).
- **Rules nothing enforces:** as `WowPlaybook.md`, plus: every changed file raises its minor (the preflight compares registrations and scans for load-time captures, not whether a changed file's minor rose; the two-copy runs show it only at release); the contract only grows (Structure S6 records `lib`'s and `lib.Internal`'s keys, nothing compares the element kinds or the option interface).
- **Instruction file, skills, backlog:** `CLAUDE.md` (its *Known debt* is the backlog), the kit's skills, GitHub issues.
- **Stricter rules:** a library change that changes what KAF passes or reads is paired with a KAF change that KAF's own work item proves (moved from `CLAUDE.md`, *Testing*, which keeps how to point a KAF worktree's submodule at the branch). Enforced by nothing.

## Done when

1. **`docs/sdlc-playbook.md` holds this layer**, and the lifecycle facts it took over are gone from `CLAUDE.md` (moved, not copied). Shown by: the merged pull request's diff.
2. **The global playbook check passes this repo:** `claude-global`'s `tools\Test-Playbooks.ps1` prints `PASS Krowi_Options`, once this repo is on its list (`tools\playbook-repos.txt`). *After the merge.*
3. **The release preflight reads the playbook:** `Check-ReleaseReady.ps1 -ReportOnly` in the main checkout prints `Upload stability: alpha (from docs/sdlc-playbook.md)`. *After the merge.*

## Decisions

**D1. What runs in game before a library work item closes?**
- **A (recommended):** `Run-GameTests.ps1 all` on Retail and Mists, the two load paths (Retail's interface, which Forever shares, and the Classic path, which Era, Anniversary and Titan share). Forever, Era and Anniversary run at the release, where the two-copy gate runs `/kotest all` on all five clients. You notice: two client starts per work item, about 20 minutes of the PC. Cost: a bug only Forever, Era or Anniversary shows surfaces at the release gate instead of before the merge.
- **B:** `all` on all five clients per work item, as 2026-11-09-select-with-button did. About 50 minutes and five client starts per item.
- Without a decision the playbook has no test set, and each brief decides it again.
- Recommendation A: the release gate already runs the full set on all five clients, so B repeats it for every item.
- **Answer: A** (Krowi, 2026-12-05: "Retail and Mists").

**Decided by the session:**
- `Gate log: enrolled` is already gone (80a8057); new work keeps no gate log (`WowPlaybook.md`).
- `claude-global` gets its list line through a pull request merged with a merge commit, not the local merge its playbook names: the auto-mode classifier refuses a local merge of Claude's own work (`WowAddons.md`, *Auto-mode classifier*). The history gets the same merge commit.

## Rollout

1. Krowi_Options pull request: `docs/sdlc-playbook.md`, `CLAUDE.md`, this folder. The session merges it (no merge asks, `WowPlaybook.md`).
2. `claude-global` pull request: the line `E:\World of Warcraft Addon Development\Krowi_Libraries\Krowi_Options` under the WoW kit's repos in `tools\playbook-repos.txt`. The session merges it.
3. Proof: Done when 2 and 3 from the updated main checkouts.
4. Both main checkouts back on `main`, the worktree removed, the branches deleted on GitHub.

## Undo

Revert either pull request. Nothing reaches players: no Lua, TOC, XML or locale file changes.

## Areas of concern

- **Data leaving the machine:** two pull requests. Krowi_Options is public: the playbook, `CLAUDE.md` and this folder hold rules, paths under the workspace and dates, no secrets. `claude-global` is private: one path.
- **Money, live devices, anything irreversible:** none; no game client starts, both merges revert.
- **Taint, clients, Blizzard API, other addons, saved variables, locales, embedded libraries, data snapshots, player-facing text:** none; no shipped file changes.
- **Departure from a layer:** `claude-global`'s integration rule (local merge), as decided above.

### Rules nothing enforces

| Rule | Why nothing enforces it |
|---|---|
| Lifecycle facts are moved out of `CLAUDE.md`, not copied | No check compares the two files; the pull request's diff shows it. |

## Needs you

1. D1 (answered).
2. Your signature. It covers the plan for this harness work (`plan.md`), this worktree and branch, its commits and push, the `claude-global` branch, both pull requests and their merges.

## Out of scope

- The Profiles page and the question before a button row runs (the next brief here, KAF's deep dive item 1).
- Onboarding the other libraries in `Krowi_Libraries`.
- Krowi_ExtendedVendorUI.
