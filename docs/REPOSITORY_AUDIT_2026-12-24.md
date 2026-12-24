# Repository & Documentation Audit — 2026-12-24

Repository: `MultiverseHero/Multiverse-hero`, branch `main`. This is a **read-only audit**; no gameplay code has been changed.

## Verified observations

- The repository's recursive Git tree returned **409 entries**, not truncated.
- Exactly **six tracked Markdown files** were present on `main`: `README.md`, `CHANGELOG.md`, `fan-trial/source/v106/README.md`, `v107/README.md`, `v108/README.md`, and `v112/README.md`.
- Root `README.md` and `CHANGELOG.md` describe **V112** as the current milestone.
- `fan-trial/release.json` points to **V168**, `storm168.pck`; later HTML files including `ivory169.html`, `valley170.html`, and `valley171.html` also exist. These observations **do not prove** which version is the authoritative playable build.
- The tracked editable Godot scripts under `fan-trial/source/` reach **v112**; no tracked `project.godot`, `.tscn` or `.tres` files were found in the complete tree. Later `.pck` artifacts exist but are not equivalent to a versioned editable project.
- `.github/workflows/qa.yml` runs `tests/smoke.cjs` and `tests/browser.cjs` under GitHub Actions. Their existence does not prove a recent green run or Godot test coverage.
- A **2026-12-23** `MULTIVERSE_HERO_ATLAS_AILMENTS_DESIGN_HANDOFF.md` was found in conversation files, not among the six Markdown files on `main`. It explicitly distinguishes confirmed decisions from proposed mechanics and says it is **not** an implementation order.
- GitHub code search returning no results was insufficient evidence on its own; the full recursive tree inventory is the stronger basis for the file-presence conclusions above.

## Material gaps / risks

1. **Source-to-build provenance gap (BLOCKER):** identify the editable source and exact commit/project that produced V168 and the later V169–V171 pages. Do not assume V112 source matches current behavior.
2. **Documentation drift (BLOCKER):** root README / changelog lag behind release metadata and later web artifacts.
3. **Atlas code absence (BLOCKER):** the repository tree does not establish an implemented Atlas runtime; Architecture 49–63 is design/test planning, not tested code.
4. **Conflicting design states (BLOCKER):** the Dec 23 handoff proposes several mutually incompatible Keystone rules, regions, and stat families compared with later Atlas planning. No automated merge of these into a supposedly final spec.
5. **Engine verification (BLOCKER):** V112 README states Godot 4.8; without the latest editable project, cannot verify current engine project settings or compile GDScript.
6. **CI evidence gap:** inspect actual latest workflow runs and add engine-specific tests after source recovery.
7. **Gameplay safety:** no changes to saves, AI, caps, damage pipeline, items, or release pointers until current source and behavior are audited.

## Recovery / reconciliation checklist

- [ ] Locate the authoritative **editable** current project, its branch and commit.
- [ ] Match current public launcher / release pointer to exact exported pack and source commit.
- [ ] Read current combat, stats, ailment, weapon AI, Atlas, Mastery, save, and UI implementations.
- [ ] Compare actual code to the Dec 23 handoff and Architecture 49–63; mark each claim confirmed, proposed, open, implemented, tested.
- [ ] Resolve incompatible Keystone / region / point-budget proposals with the user.
- [ ] Establish a protected baseline, regression fixtures and rollback path.
- [ ] Only then open implementation PRs and run Godot 4.8 + browser/mobile checks.

## Evidence links

- [Repository README](../README.md)
- [Changelog](../CHANGELOG.md)
- [V112 source notes](../fan-trial/source/v112/README.md)
- [Release pointer](../fan-trial/release.json)
- [CI workflow](../.github/workflows/qa.yml)

**Audit limitation:** no full current editable project was found in the tracked tree; exported packs were not reverse-engineered. No build was compiled or run as part of this audit.
