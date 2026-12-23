## 1. Conditions

- [x] 1.1 Conditions in `Shape` and `RShapeOf`, `violOp` with the guard, negative edges, `violOp_mono` and `violOp_anti`, annotated `implements`; verified by the scenarios of *Conditional shapes*
- [x] 1.2 Agreement with the tree semantics and both validators; verified by W3C tests `condition-001` to `condition-011`

## 2. Targets by shape

- [x] 2.1 `Target.whereShape`, focus nodes read off the typing, `SchemaConforms` with undetermined selections; verified by its scenarios, *Predicates are not nodes* included, and test `targetWhere-001`
- [x] 2.2 Domain of the computation extended to the nodes a selecting shape may reach; verified by `validateSchema_undetermined`

## 3. Refusals

- [x] 3.1 `sh:uniqueValuesFor` beside `sh:targetWhere`, and severities in conditions and selections; verified by *Keys and selected targets* and *Severities in conditions and selections*

## 4. Trust and docs

- [x] 4.1 `schemaConforms_conservative` for schemas without the two features; `#print axioms` pins, `trust/theorems.json`; verified by the trust CI job
- [x] 4.2 Remove the implemented properties from the refused ones and their reasons from the 1.2 skip list; verified by `lake test`
- [x] 4.3 `site/content/docs/shacl.md`, CHANGELOG; tg.md decisions with `motivated_by` edges; `tg check`, `tg ontology check` and `tg trace shacl12-conditional --gaps` pass
