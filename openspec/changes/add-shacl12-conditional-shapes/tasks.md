## 1. Conditions

- [ ] 1.1 Conditions in `Shape` and `RShapeOf`, `violOp` with the guard, negative edges, `violOp_mono` and `violOp_anti`, annotated `implements`; verified by the scenarios of *Conditional shapes*
- [ ] 1.2 Agreement with the tree semantics and both validators; verified by W3C tests `condition-001` to `condition-011`

## 2. Targets by shape

- [ ] 2.1 `Target.whereShape`, focus nodes read off the typing, `SchemaConforms` with undetermined selections; verified by its scenarios and test `targetWhere-001`
- [ ] 2.2 Domain of the computation extended to the nodes a selecting shape may reach; verified by `validateSchema_undetermined`

## 3. Keys and closing

- [ ] 3.1 `sh:uniqueValuesFor`, refused beside `sh:targetWhere`; verified by its scenarios and tests `uniqueValuesFor-001` to `-006`
- [ ] 3.2 `sh:ByTypes` precomputed by the reader; verified by tests `closed-003`, `closed-004` and a cyclic class graph

## 4. Trust and docs

- [ ] 4.1 `#print axioms` pins, `trust/theorems.json`; verified by the trust CI job
- [ ] 4.2 Remove the implemented properties from the refused ones and their reasons from the 1.2 skip list; verified by `lake test`
- [ ] 4.3 `site/content/docs/shacl.md`, CHANGELOG; tg.md decisions with `motivated_by` edges; `tg check`, `tg ontology check` and `tg trace shacl12-conditional --gaps` pass
