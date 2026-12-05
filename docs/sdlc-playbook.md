# Krowi_Options playbook

Builds on: `Krowi_ClaudeKit/WowPlaybook.md`. This file only adds to it or makes it stricter; everything else comes from there. Signed in `docs/work/2026-12-05-way-of-working/brief.md` (Krowi, 2026-12-05).

## Project adaptation

Each item: a value, `as WowPlaybook.md` where the kit already covers it, or `none`.

- **Integration branch and remote:** as `WowPlaybook.md`; work branches are `feature/`, `fix/` or `docs/<id>-<slug>`. Straight to `main`: nothing beyond the kit's (the release commit, a closing commit).
- **Work folder:** as `WowPlaybook.md`, with `brief.md` and `plan.md`. Folders from before 2026-12-05 keep their `intent.md`, `spec.md`, `plan.md` and `gates.md`.
- **Follow-ups:** as `WowPlaybook.md`.
- **Areas of concern** (after the global and kit lists):
  - two copies and the LibStub minors (`CLAUDE.md`, *Versioning*);
  - the frozen contract and its consumers (`CLAUDE.md`, *Consumers*);
  - the six clients the TOC claims (`CLAUDE.md`, *Clients and loading*), Titan argued from source only;
  - the taint-sensitive areas (`CLAUDE.md`, *Taint-sensitive areas*);
  - the library's own CurseForge locale project (`CLAUDE.md`, *Localization*).
- **Feedback loop:** as `WowPlaybook.md`, plus the headless suites (`Tests\headless\run.lua`) and the test addon's `/kotest` through `.claude\tools\Run-GameTests.ps1` (`CLAUDE.md`, *Testing*). KAF's suites do not validate the library (Krowi, 2026-11-07): `/kotest` covers the internals and the public surface, its `public` step included.

  **The test set before work closes** (Krowi, 2026-12-05): every headless suite, and `Run-GameTests.ps1 all` on Retail and Mists, the two load paths (Forever shares Retail's interface; Era, Anniversary and Titan the Classic path). Forever, Era and Anniversary run at the release, in the two-copy gate.
- **Checks before a merge:** as `WowPlaybook.md`, plus `krowi:taint-reviewer` after a change to any taint-sensitive area (`CLAUDE.md` lists them).
- **Releases, test target and production:** as `WowPlaybook.md`.
  - `krowi:release` from the main checkout `Krowi_Libraries\Krowi_Options` (it is in the addon manager's `LIBRARY_NAMES`).
  - Uploads are `--stability stable`, a release on the hosts (Krowi, 2026-12-05, after 2.2: "Switch to release"); 1.0 to 2.2 went out as alpha.
  - The gate is the kit's two-copy test (`Test-TwoCopies.ps1`, the Krowi_Options entry of `skills/release/TwoCopy.psd1`) on Retail, Mists, Forever, Era and Anniversary; the repo has no gate script of its own.
- **Standing permissions:** as `WowPlaybook.md`, plus `gh` and git writes on `TheKrowi/Krowi_Options` without asking: push a work branch, open its PR against `main`, comment, label and merge it (Krowi, 2026-11-06; merging since 2026-12-02).
- **Rules nothing enforces** (lasting, accepted knowingly; a brief lists only those its own work relies on):

  | Rule | Why nothing enforces it |
  |---|---|
  | Every changed file raises its LibStub minor (`CLAUDE.md`, *Versioning*) | The release preflight compares the registrations with the last tag and scans for load-time captures, not whether a changed file's minor rose; the two-copy runs show it only at the release. |
  | The contract only grows (`CLAUDE.md`, *Consumers*) | Structure S6 records the keys on `lib` and `lib.Internal`; nothing compares the element kinds or the option interface. |
  | A change KAF has to follow is paired (below) | Nothing links the two repos' pull requests. |
- **Instruction file, skills, backlog:** `CLAUDE.md` (its *Known debt* is the backlog); the kit's skills (`krowi:release`, `krowi:localization`) and `krowi:taint-reviewer`; GitHub issues.

## Stricter rules

| Rule | What enforces it |
|---|---|
| A library change that changes what KAF passes or reads (the config contract, a name under `lib.Internal` that KAF's tests read) is paired with a KAF change that KAF's own work item proves (`CLAUDE.md`, *Testing*, says how a KAF worktree points at the branch). | Nothing (listed above). |
