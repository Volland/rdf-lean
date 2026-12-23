## 1. Term tests and unions

- [ ] 1.1 Vendor the W3C 1.2 Core suite at the pinned commit with a skip list and closed reasons; verified by a runner that fails on an unlisted failure
- [ ] 1.2 `sh:TripleTerm`, lists for `sh:nodeKind`, `sh:datatype`, `sh:class`, and `sh:rootClass`: `Shapes`, `Semantics`, both validators and their proofs, annotated `implements`; verified by the scenarios of *Unions* and *Root classes* and tests `nodeKind-002`, `datatype-003`, `datatype-004`, `class-002`, `rootClass-001`
- [ ] 1.3 `sh:uniqueLang` with base direction; verified by `uniqueLang-003`

## 2. Property pairs

- [ ] 2.1 Paths in the four property pairs, and `sh:subsetOf`; verified by the scenarios of *Property pairs over paths* and tests `equals-002`, `disjoint-002`, `lessThan-003`, `lessThanOrEquals-002`, `subsetOf-001`, `subsetOf-002`

## 3. Lists

- [ ] 3.1 `ListOf`, its computation and the fuel lemma; verified by the cyclic and branching scenario
- [ ] 3.2 `sh:minListLength`, `sh:maxListLength`, `sh:uniqueMembers`; verified by their W3C tests

## 4. Shape references

- [ ] 4.1 `sh:someValue`, `sh:memberShape`: tree and schema semantics, positive edges, `violOp_mono`, `violOp_anti`, agreement; verified by their W3C tests
- [ ] 4.2 `sh:reifierShape` with `sh:reificationRequired`; verified by the scenarios of *Reifier shapes* and tests `reifierShape-001` to `-003`
- [ ] 4.3 Recursion through a reifier shape; verified by its scenario
- [ ] 4.4 `#print axioms` pins and `trust/theorems.json`; verified by the trust CI job

## 5. Targets and settings

- [ ] 5.1 `sh:shape` in the data graph and `sh:ShapeClass`; verified by tests `shape-001`, `targetClassImplicit-002`
- [ ] 5.2 `sh:severity`, `sh:message`, `sh:deactivated` on reified parameters; verified by their scenarios
- [ ] 5.3 Move the properties implemented from refused to read in `Support.lean`; verified by the scenarios of *Unsupported shapes are input errors*, which switch to properties still unsupported

## 6. Example and docs

- [ ] 6.1 `examples/claim-provenance/`: a gate that admits only claims with a source and a date; verified by `scripts/examples.sh`
- [ ] 6.2 `site/content/docs/shacl.md`, CHANGELOG; tg.md: the constraint "SHACL 1.2 Core additions" with `constrains` edges, the decisions of `design.md` with `motivated_by` edges, `shacl12-core` in the `openspec:` frontmatter
- [ ] 6.3 `tg check`, `tg ontology check` and `tg trace shacl12-core --gaps` pass
