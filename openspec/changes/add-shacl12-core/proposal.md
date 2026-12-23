## Why

Agents write claims, and a memory needs to say "every claim carries its source and date". SHACL 1.2 Core can state that with `sh:reifierShape` over RDF 1.2 reifiers, which LeanRDF already parses and exports. Several other 1.2 components are small extensions of ones the validator proves today. After `reject-unsupported-shacl` they are input errors; this change implements them, with the same theorems.

SHACL 1.2 Core is a Working Draft (17 December 2026), so the change pins the test suite to a commit and takes only parts that are settled enough to state.

## What Changes

- **Provenance:** `sh:reifierShape`, `sh:reificationRequired`, and `sh:TripleTerm` as a node kind. **BREAKING:** none; a triple term still has none of the 1.0 node kinds.
- **Unions:** lists as values of `sh:class`, `sh:datatype` and `sh:nodeKind`.
- **Property pairs:** paths as values of `sh:equals`, `sh:disjoint`, `sh:lessThan`, `sh:lessThanOrEquals`; the new `sh:subsetOf`.
- **Shapes and classes:** `sh:someValue`, `sh:rootClass`.
- **Lists:** `sh:memberShape`, `sh:minListLength`, `sh:maxListLength`, `sh:uniqueMembers`.
- **Targets:** `sh:shape` in the data graph, `sh:ShapeClass`.
- **Per-constraint settings:** `sh:severity`, `sh:message` and `sh:deactivated` on a reified parameter.
- `sh:uniqueLang` separates base directions.

## Capabilities

### New Capabilities

- `shacl12-core`: the SHACL 1.2 Core components above, their semantics, validators and tests.

### Modified Capabilities

- `shacl-core`: a triple term has the node kind `sh:TripleTerm`.

## Impact

**Depends on:** `reject-unsupported-shacl`.

**Code:** `shacl/LeanRDFShacl/` `Shapes.lean`, `Semantics.lean`, `Validate.lean`, `Correct.lean`, `Schema.lean`, `Fixpoint.lean`, `Agreement.lean`, `ValidateSchema.lean`, `CorrectSchema.lean`, `Read.lean`, `Support.lean`, `Report.lean`; `ShaclTests/data/core12/`.

**Requirements:** modifies [[openspec:shacl-core#Triple terms in validation]]; adds capability `shacl12-core`.

**tg.md sections touched:** [[constraints#SHACL Core]], [[decisions#Recursive shapes by the well-founded violation fixpoint]], [[simplifications#Constraints outside the shapes graph are not seen]] (closed for `sh:shape`), [[changes#add-shacl12-core]].

**Non-goals:** node expressions (`sh:values`, computed `sh:defaultValue` and `sh:targetNode`), `sh:singleLine` (at risk in the draft), the conformance-disallow set, and what `add-shacl12-conditional-shapes` covers. They stay input errors or named skips.
