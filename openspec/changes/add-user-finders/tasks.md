## 1. User finders

- [ ] 1.1 `Finder.lean`: load through the pure API, the `finder.*` signatures, steps to certificate, the fall-back; verified by the scenarios of *User finders* and *Finders are confined*
- [ ] 1.2 The child process, fuel and the wall-clock limit; verified by *A finder that does not end*
- [ ] 1.3 A test that pins the names of the builtins a finder can call, so that a lean-elpi upgrade that adds one fails until it is reviewed

## 2. Docs and tg.md

- [ ] 2.1 `--finder` and `--timeout` in `leanrdf-rules` and in `site/content/docs/cli.md`, with the missing memory limit; CHANGELOG
- [ ] 2.2 `tg check`, `tg ontology check` and `tg trace rule-search --gaps` pass
