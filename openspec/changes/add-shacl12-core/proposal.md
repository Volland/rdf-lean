## Why

Agents write claims, and a memory needs to say "a claim about a person's age carries its source and date". SHACL 1.2 Core can state that with `sh:reifierShape` over RDF 1.2 reifiers, which LeanRDF already parses and exports. It does so for one predicate at a time. "Every claim" takes a closed shape, so that no other predicate gets in, with a reifier shape on each predicate it allows. Several other 1.2 components are small extensions of ones the validator proves today. After `reject-unsupported-shacl` they are input errors; this change implements them, with the same theorems.

SHACL 1.2 Core is a Working Draft (17 December 2026), so the change pins the test suite to a commit and takes only parts that are settled enough to state.

## What Changes

- **Provenance:** `sh:reifierShape`, `sh:reificationRequired`, and `sh:TripleTerm` as a node kind. A triple term still has none of the 1.0 node kinds.
- **Unions:** lists as values of `sh:class`, `sh:datatype` and `sh:nodeKind`.
- **Property pairs:** paths as values of `sh:equals`, `sh:disjoint`, `sh:lessThan`, `sh:lessThanOrEquals`; the new `sh:subsetOf`.
- **Shapes and classes:** `sh:someValue`, `sh:rootClass`.
- **Lists:** `sh:memberShape`, `sh:minListLength`, `sh:maxListLength`, `sh:uniqueMembers`.
- **Keys and closing:** `sh:uniqueValuesFor`, `sh:closed sh:ByTypes`.
- **Value nodes:** constant `sh:values` and `sh:defaultValue`.
- **Targets:** `sh:shape` in the data graph, `sh:ShapeClass`.
- **Per-constraint settings:** `sh:severity`, `sh:message` and `sh:deactivated` on a reified parameter.
- `sh:uniqueLang` separates base directions.
- **BREAKING:** `sh:uniqueLang`, `sh:shape` in the data and `sh:defaultValue` are read today with another meaning. A default value can make a node conform that violated `sh:minCount` before.

## Capabilities

### New Capabilities

- `shacl12-core`: the SHACL 1.2 Core components above, their semantics, validators and tests.

### Modified Capabilities

- `shacl-core`: a triple term has the node kind `sh:TripleTerm`; the properties implemented here are no longer refused.
- `write-gate`: a write that names a missing shape with `sh:shape` is rejected; the unsupported example is `sh:sparql`.

## Impact

**Depends on:** `reject-unsupported-shacl`, `tighten-shacl-reader`.

**Code:** `shacl/LeanRDFShacl/` `Shapes.lean`, `Semantics.lean`, `Validate.lean`, `Correct.lean`, `Schema.lean`, `Fixpoint.lean`, `Agreement.lean`, `ValidateSchema.lean`, `CorrectSchema.lean`, `Read.lean`, `Support.lean`, `Report.lean`; `gate/LeanRDFGate/`; `ShaclTests/data/core12/`.

**Requirements:** modifies [[openspec:shacl-core#Triple terms in validation]], and *Unsupported shapes are input errors* and *Unsupported shapes block admission* of `reject-unsupported-shacl`; adds capability `shacl12-core`.

**tg.md sections touched:** [[constraints#SHACL Core]], [[decisions#Recursive shapes by the well-founded violation fixpoint]], [[simplifications#Constraints outside the shapes graph are not seen]] (closed for `sh:shape`), [[changes#add-shacl12-core]].

**Non-goals:** computed node expressions in `sh:values`, `sh:defaultValue` and `sh:targetNode`, `sh:singleLine` (at risk in the draft), the conformance-disallow set, `rdfs:subClassOf` triples from the shapes graph (`subClassOfInShapesGraph`, §6.4, which the draft says a processor should offer), values of `xsd:date`, and what `add-shacl12-conditional-shapes` covers. They stay input errors or named skips.
