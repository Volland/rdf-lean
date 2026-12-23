## 1. Reader

- [x] 1.1 `shacl/LeanRDFShacl/Support.lean`: `checkShape`, `checkShapesGraph` and the two property lists, annotated `implements`; verified by `ShaclTests/Support.lean`
- [x] 1.2 `Read.lean`: call both checks from `readRaw`, `readShapes` and `readSchema`; strict values for boolean parameters, `sh:class`, `sh:targetClass`, `sh:targetNode` and `sh:property`; verified by the same scenarios
- [x] 1.3 The 98 W3C SHACL Core tests still pass with both validators (`lake test` in `shacl/`)

## 2. Command lines

- [x] 2.1 `leanrdf-shacl` exits 3 on `unsupported-shapes.ttl`; verified by an end-to-end scenario
- [x] 2.2 `leanrdf-gate` exits 3 on the same shapes; verified in `gate/GateTestsMain.lean`
- [x] 2.3 `leanrdf-policy` still reads its own shapes (`lake test` in `policy/`)

## 3. Docs and tg.md

- [x] 3.1 `site/content/docs/shacl.md`, CHANGELOG
- [x] 3.2 tg.md: decision, simplification, change entry; `tg check` and `tg ontology check`

## Workflow follow-up

- Archive the change when it is merged; release as a patch version.
