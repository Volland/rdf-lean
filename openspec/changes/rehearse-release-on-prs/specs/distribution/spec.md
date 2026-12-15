## MODIFIED Requirements

### Requirement: Release workflow
`.github/workflows/release.yaml` SHALL run on a push of a tag `v*`, on `workflow_dispatch` with an input `dry_run`, true by default, on every pull request to `main`, and once a week on `main`. It SHALL build and smoke-test tarballs on `ubuntu-latest` (x86_64) and `macos-latest` (arm64) with the pinned toolchain, installed as CI installs it, and upload each as a workflow artifact. Its actions SHALL use majors that run on Node 24.

#### Scenario: Only a tag push publishes
- **WHEN** the workflow runs on a pull request branch by `workflow_dispatch` with `dry_run` true
- **THEN** the tarballs are workflow artifacts, no release asset is uploaded, no provenance is recorded and no image is pushed

## ADDED Requirements

### Requirement: Release rehearsal
A run of the release workflow for a pull request or on its weekly schedule SHALL be a rehearsal: it SHALL run every build step a tag run runs (both tarballs and their smoke test, the Python wrapper tests, the assurance pack with a generated trust manifest, and building and running the container image), and SHALL publish nothing. A newer push to the same pull request SHALL cancel its running rehearsal; a publishing run SHALL never be cancelled.

#### Scenario: A pull request rehearses the release
- **WHEN** a pull request to `main` is opened or updated
- **THEN** the release workflow runs the `binaries` jobs for Linux and macOS, including the assurance pack without `--dry-run`, and the `image` job, and the `publish` job is skipped

#### Scenario: A rehearsal publishes nothing
- **WHEN** `scripts/check_release.py` runs
- **THEN** `release.yaml` has the `pull_request` and `schedule` triggers, the publishing guards are unchanged, and cancellation applies to pull requests only
