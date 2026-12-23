## 1. Reader

- [x] 1.1 Check every subject of a target or parameter, with parameter declarations exempt; verified by *An undeclared shape is checked*
- [x] 1.2 Several values, unusable patterns, ambiguous paths and references without triples, annotated `implements`; verified by the other scenarios of *Ill-formed shapes are input errors*
- [x] 1.3 Severities below negative and mixed references, from the polarity of `RComp.refs`; verified by the scenarios of *Severities under negation*
- [x] 1.4 The 98 W3C SHACL Core tests still pass with both validators (`lake test` in `shacl/`)

## 2. Verdict

- [x] 2.1 `shapes` and `focusNodes` in `SchemaReport.toVerdict`; verified by its scenario
- [x] 2.2 Recorded outputs that contain a SHACL verdict; verified by `scripts/examples.sh`

## 3. Docs and tg.md

- [x] 3.1 `site/content/docs/shacl.md`, CHANGELOG
- [x] 3.2 tg.md: amend the two decisions and the simplification named in the proposal; `tg check` and `tg ontology check` pass
