## 0. Refactors without a change of behaviour

- [x] 0.1 `reads`: the locality lemma, `depsX` and the universe stated over it; verified by `lake test` and unchanged theorem statements
- [x] 0.2 `LocalComp` in `Component` and `RComp`, with one semantics, computation and correctness lemma; verified by the same
- [x] 0.3 A severity and messages for each component, beside the components; verified by the W3C reports of the 1.0 suite

## 1. Term tests and unions

- [x] 1.1 Vendor the W3C 1.2 Core suite at the pinned commit with a skip list and closed reasons; verified by a runner that fails on an unlisted failure
- [x] 1.2 `sh:TripleTerm`, lists for `sh:nodeKind`, `sh:datatype`, `sh:class`, and `sh:rootClass`: `Shapes`, `Semantics`, both validators and their proofs, annotated `implements`; verified by the scenarios of *Unions* and *Root classes* and tests `nodeKind-002`, `datatype-003`, `datatype-004`, `class-002`, `rootClass-001`
- [x] 1.3 `sh:uniqueLang` with base direction; verified by `uniqueLang-003`

## 2. Property pairs

- [x] 2.1 Paths in the four property pairs, and `sh:subsetOf`; verified by the scenarios of *Property pairs over paths* and tests `equals-002`, `disjoint-002`, `lessThan-003`, `lessThanOrEquals-002`, `subsetOf-001`, `subsetOf-002`

## 3. Lists

- [x] 3.1 `ListOf`, its computation and the fuel lemma; verified by the cyclic and branching scenario
- [x] 3.2 `sh:minListLength`, `sh:maxListLength`, `sh:uniqueMembers`; verified by their W3C tests
- [x] 3.3 `sh:uniqueValuesFor` with the targets in the component; verified by its scenarios and tests `uniqueValuesFor-001` to `-006`
- [x] 3.4 `sh:ByTypes` precomputed by the reader; verified by its scenarios and tests `closed-003`, `closed-004`
- [x] 3.5 Constant `sh:values` and `sh:defaultValue` in the value nodes; verified by tests `values-001`, `defaultValue-001`

## 4. Shape references

- [x] 4.1 `sh:someValue`, `sh:memberShape`: tree and schema semantics, positive edges, `violOp_mono`, `violOp_anti`, agreement; verified by tests `someValue-001`, `someValue-002`, `memberShape-001`
- [x] 4.2 `sh:reifierShape` with `sh:reificationRequired`; verified by the scenarios of *Reifier shapes* and tests `reifierShape-001` to `-003`
- [x] 4.3 Recursion through a reifier shape; verified by its scenario
- [x] 4.4 `schemaConforms_conservative`; verified by an axiom pin
- [x] 4.5 `#print axioms` pins and `trust/theorems.json`; verified by the trust CI job

## 5. Targets and settings

- [x] 5.1 `sh:shape` in the data graph and `sh:ShapeClass`; verified by tests `shape-001`, `targetClassImplicit-002`
- [x] 5.1a Names without a shape in `leanrdf-shacl` and `leanrdf-gate`; verified by *A shape the shapes graph does not have* and *Explicit targets at the gate*
- [x] 5.2 `sh:severity`, `sh:message`, `sh:deactivated` on reified parameters; verified by their scenarios and tests `severity-003`, `severity-006`, `message-002`, `message-003`, `deactivated-003`
- [x] 5.3 Move the properties implemented from refused to read in `Support.lean`; verified by the scenarios of *Unsupported shapes are input errors*, as this change modifies them, in `shacl/` and `gate/`

## 6. Example and docs

- [x] 6.1 `examples/claim-provenance/`: a gate with a closed shape that admits only claims with a source and an `xsd:dateTime`, and rejects a claim with a predicate the shape does not list; verified by `scripts/examples.sh`
- [x] 6.2 `site/content/docs/shacl.md`, CHANGELOG; tg.md: the constraint "SHACL 1.2 Core additions" with `constrains` edges, the decisions of `design.md` with `motivated_by` edges, `shacl12-core` in the `openspec:` frontmatter
- [x] 6.3 `tg check`, `tg ontology check` and `tg trace shacl12-core --gaps` pass
