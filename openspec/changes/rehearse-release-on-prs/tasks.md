## 1. Workflow

- [x] 1.1 `.github/workflows/release.yaml`: triggers `pull_request: branches: [main]` and a weekly `schedule`; `cancel-in-progress` for pull requests only; `retention-days` on the artifact upload; the header comment
- [x] 1.2 `scripts/check_release.py`: check the triggers, the unchanged guards and the cancellation rule in `check_release_workflow`; annotate it `@tg: implements:: [[openspec:distribution#Release rehearsal]]` and `@tg: verifies::` on both scenarios

## 2. Prove it on this pull request

- [ ] 2.1 The pull request of this change runs the release workflow: both tarball legs, the assurance pack and the image succeed, and `attach to the GitHub release` is skipped
- [ ] 2.2 Check that the run uploaded no release asset and pushed no image (the latest release and `ghcr.io/volland/rdf-lean:latest` are unchanged)

## 3. Docs and graph

- [x] 3.1 `tg.md/decisions.md`: "Amendment (N10)" under [[decisions#Publish only on a tag push]]; `tg.md/changes.md`: `rehearse-release-on-prs`, status proposed, with `introduced_by` edges from the amended decision
- [x] 3.2 `site/content/docs/testing.md` and `site/content/docs/install.md`: the release path runs on every pull request; CHANGELOG (Unreleased); ROADMAP §9 N10 marked in progress
- [x] 3.3 Run `tg check`, `tg ontology check`, `tg trace distribution --gaps`, `openspec validate rehearse-release-on-prs --strict`, `python3 scripts/check_release.py`, `python3 site/build.py`
