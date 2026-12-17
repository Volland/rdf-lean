---
title: "Rehearse the release, not just the build"
date: 2026-12-17
summary: LeanRDF 0.14.1 runs the whole release workflow on every pull request, except the step that publishes. v0.13.0 shipped with no files because a release-only step first ran after the tag. 0.14.1 is the first release whose release steps all passed on its own pull request.
---
# Rehearse the release, not just the build

On 2026-12-15 we tagged LeanRDF v0.13.0, and the release came out empty: no tarballs, no assurance pack. CI had been green. Every proof checked, every test passed, and the W3C suites ran. The part that broke had never run before the tag.

LeanRDF 0.14.1 changes nothing in the library, the checkers or the command lines. It changes when the release steps run: on every pull request, not only on a tag.

## Why green CI did not catch it

A LeanRDF release is more than a build. The release workflow:

- stages the executables into Linux and macOS tarballs (`scripts/dist.sh`);
- runs them on a machine with no Lean toolchain (`scripts/dist-smoke.sh`);
- runs the Python wrapper tests against the tarballs;
- builds the assurance pack, with a trust manifest generated from the built packages;
- builds the container image and runs a checker and the MCP server inside it.

Only then does it publish: the files are attached to the GitHub release with build provenance, and the image is pushed to ghcr.io.

Until 0.14.1, that workflow ran only when a tag `v*` was pushed. CI built and tested the code on every pull request, but none of the steps above. In v0.13.0, `scripts/assurance.py` called `leanrdf-trust manifest` before building a target it needed. The Linux leg failed, and the release had nothing attached.

A tag can't be repaired by running it again: it names a commit, and that commit had the bug. The fix had to be a new version, 0.13.1, released the same day. The bug was one line. The real problem was that the release steps were only ever tested by releasing.

## The same workflow, without the last step

`.github/workflows/release.yaml` now has two more triggers:

```yaml
on:
  push:
    tags: ["v*"]
  # rehearsals: publish nothing
  pull_request:
    branches: [main]
  schedule:
    - cron: "17 5 * * 3"
```

A pull request to `main`, and `main` once a week, gets a rehearsal: every step in the list above runs exactly as it would for a tag. The weekly run catches what changes under us without a commit, such as a runner image or an action version.

What a rehearsal does not do is publish. One expression decides that:

```yaml
PUBLISH: ${{ (github.event_name == 'push' && startsWith(github.ref, 'refs/tags/v')) || … }}
```

For a pull request or a scheduled run it is false. The publish job is skipped, so nothing is uploaded, attested or pushed. The tarballs stay workflow artifacts for three days.

## Guarding the guard

A rehearsal that skips the step that fails is useless, and one that can publish is dangerous. `scripts/check_release.py` runs in CI and fails if:

- the pull request or weekly trigger is removed;
- the `PUBLISH` expression changes in any way;
- the assurance step is given `--dry-run`, which would skip generating the trust manifest, the exact step that broke v0.13.0.

A newer push to a pull request cancels the running rehearsal. A publishing run is never cancelled.

## It worked the first time

0.14.1 is the first release cut this way. Its version bump, #56, had 20 checks: 16 from CI, three rehearsal jobs (both tarballs and the image), and the publish job, skipped. All passed. After the merge, the tag run passed on its first try. It published the two tarballs, the assurance pack and `SHA256SUMS`, and pushed `ghcr.io/volland/rdf-lean:0.14.1`.

You can check that yourself:

```sh
gh release download v0.14.1 -R Volland/rdf-lean -p 'leanrdf-0.14.1-*' -p SHA256SUMS
sha256sum -c --ignore-missing SHA256SUMS
gh attestation verify leanrdf-0.14.1-linux-x86_64.tar.gz -R Volland/rdf-lean
```

The assurance pack in the release records 158 theorems and the W3C results: 1931 passed, 0 failed, 108 skipped.

## Not yet

- The publish job itself still runs only on a tag. An expired token, an attestation error or a registry outage would still surface after the tag. Unlike v0.13.0, though, the files are built and tested by then, and `workflow_dispatch` can publish a tag again without moving it.
- The check that the tag matches the version in `LeanRDF/Cert/Envelope.lean` needs a tag, so a rehearsal skips it.
- The Python and TypeScript wrappers are tested in the rehearsal but not yet on PyPI or npm (roadmap N8).

The release is [LeanRDF 0.14.1](https://github.com/Volland/rdf-lean/releases/tag/v0.14.1). The [testing page]({{BASE}}/docs/testing/) lists every workflow and what it runs, and the [roadmap]({{BASE}}/roadmap/) has N10 and what comes next.
