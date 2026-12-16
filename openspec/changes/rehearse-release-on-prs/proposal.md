## Why

The release workflow runs only on a tag push or a manual dispatch, so its release-only steps are first exercised after a version is tagged. Two of the last four releases failed there:

- **v0.13.0** was published with no files: the assurance step built the `leanrdf-trust` executable but not `TrustAll`, which it loads at run time. CI did not see it, because the `trust` job builds every default target and its pack is a dry run. The fix needed a patch release, v0.13.1.
- **v0.11.0**'s image push failed twice on registry errors, and was re-run by hand.

A tag cannot be repaired by re-running the workflow on it, so each miss costs a release. The full release run took about seven minutes for v0.14.0, which is cheap enough to run on every pull request. Roadmap §9, topic N10.

## What Changes

- **Release workflow.** `.github/workflows/release.yaml` also runs on every pull request to `main` and once a week on `main`. These runs are rehearsals: they build and smoke-test both tarballs, run the Python wrapper tests, build the assurance pack with a generated trust manifest (the path that failed in v0.13.0), and build and run the container image. They publish nothing: no tag check, no provenance, no release asset, no image push. A newer push to the same pull request cancels its running rehearsal; tag and dispatch runs are never cancelled. Workflow artifacts of a rehearsal are kept for 3 days.
- **Release contract.** `scripts/check_release.py` checks the new triggers, that publishing still requires a tag, and the cancellation rule.
- **Docs.** The decision "Publish only on a tag push" gets an amendment; the install and testing docs say the release path runs on pull requests.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `distribution`: the requirement "Release workflow" adds the pull-request and weekly triggers; a new requirement "Release rehearsal" says what a rehearsal builds and that it publishes nothing.

## Impact

**Roadmap:** §9, N10, "Exercise the release path before a tag".

**Code:** `.github/workflows/release.yaml`, `scripts/check_release.py`. No Lean, script or image change.

**tg.md sections touched:** [[decisions#Publish only on a tag push]] (an amendment), [[decisions#The assurance pack travels with the tarballs]] (read: the step that failed is now rehearsed), and a new [[changes#rehearse-release-on-prs]].

**Binding decisions and constraints:** [[decisions#Publish only on a tag push]] (publishing stays tag-only; rehearsals inherit its guards unchanged), [[decisions#Dual licence, CI and a tagged release]].

**Requirements:** modifies [[openspec:distribution#Release workflow]]; adds [[openspec:distribution#Release rehearsal]].

**CI cost:** two more jobs per pull request (Linux about 7 minutes, macOS about 6, the image about 4), in parallel with CI. The repository is public, so runner minutes are not billed.
