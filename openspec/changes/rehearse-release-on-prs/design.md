## Context

`release.yaml` has three jobs: `binaries` (Linux and macOS tarballs; the Linux leg also builds the assurance pack), `image` (build, run, and push on publish), and `publish` (SHA256SUMS, provenance, upload; `needs: [binaries]`). Publishing is decided once, in the workflow-level `PUBLISH` expression and the `publish` job's `if`, both true only for a tag push or a dispatch with `dry_run` false that names a tag. Any other run is already a dry run. CI (`ci.yaml`) builds every package but never runs `scripts/dist.sh`, `scripts/dist-smoke.sh`, the image, or a non-dry-run assurance pack.

## Goals / Non-Goals

**Goals:** run every release-only step before a tag, on the commit a pull request would merge; keep publishing exactly as guarded as it is now.

**Non-Goals:** publishing from pull requests or `main`; a release candidate tag; changing what a release contains; making the rehearsal a required status check (a repository setting, not a file).

## Decisions

### Rehearse in the release workflow itself, not a copy

Add `pull_request: branches: [main]` and a weekly `schedule` to the triggers of `release.yaml`. The jobs already treat every non-publishing run as a dry run, so no step changes.

The v0.13.0 failure was in a step that exists only in `release.yaml`; a copy in `ci.yaml` would drift from it. Rejected: a reusable workflow called from CI (more moving parts, and the publish guards would have to be threaded through inputs); a path filter (a Lean change can break `scripts/dist.sh` as easily as a script change, and seven minutes is cheap).

### The weekly run catches drift between releases

A `schedule` on `main` (Wednesdays 05:17 UTC, away from the fuzz run) rehearses even when no pull request touches the release path, so a changed `macos-latest` image or a moved action major shows up within a week, not at the next tag.

### Cancel superseded rehearsals, never a tag run

`concurrency.cancel-in-progress` becomes `${{ github.event_name == 'pull_request' }}`. A publishing run is never cancelled mid-upload.

### Short-lived rehearsal artifacts

`actions/upload-artifact` gets `retention-days: ${{ env.PUBLISH == 'true' && 30 || 3 }}`: the tarballs are about 250 MB each, and a rehearsal's artifacts are only for looking at a failure.

## Constraints

- **Publishing stays tag-only** ([[decisions#Publish only on a tag push]]): the `PUBLISH` expression and the `publish` job's `if` are unchanged and still checked verbatim by `scripts/check_release.py`. A `pull_request` or `schedule` event makes both false.
- **Write permissions stay per job.** The `image` job keeps `packages: write`; for pull requests from forks GitHub grants a read-only token, and the push step is guarded by `PUBLISH` for every run.

## Risks / Trade-offs

- **More checks on every pull request** (three jobs). They run in parallel with CI, which takes longer.
- **A flaky registry or download fails a rehearsal.** The image is only built in a rehearsal, never pushed, so the ghcr failures of v0.11.0 cannot recur there; a network failure in `lean-action` is re-run like any CI job.
