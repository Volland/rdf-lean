## Why

SHACL 1.2 lets shapes apply only where another shape holds: `sh:targetWhere` picks focus nodes by a shape, and `sh:condition` guards a shape's constraints. "If a claim is marked high-risk, it needs a second source" becomes one shape instead of an `sh:or` with a negated copy. `sh:uniqueValuesFor` states keys, and `sh:closed sh:ByTypes` closes a node over the shapes of all its types.

They are apart from `add-shacl12-core` because each one changes which nodes are checked, or lets a shape depend on another one *not* holding, so the recursion theory has to be extended rather than only given new cases.

## What Changes

- `sh:condition` on node and property shapes, with inherited conditions of shape classes.
- `sh:targetWhere`, with a defined outcome when the selecting shape is undetermined.
- `sh:uniqueValuesFor` with one property or a list.
- `sh:closed sh:ByTypes`.
- The new reference kinds in `Schema` and its polarity.

## Capabilities

### New Capabilities

- `shacl12-conditional`: conditional shapes, targets by shape, keys and closing by types.

### Modified Capabilities

None. `Schema.Stratified` and `SchemaConforms` keep their requirements; the design says how they extend.

## Impact

**Depends on:** `add-shacl12-core`.

**Code:** `shacl/LeanRDFShacl/` `Schema.lean`, `Fixpoint.lean`, `Agreement.lean`, `ValidateSchema.lean`, `CorrectSchema.lean`, `Read.lean`, `Support.lean`.

**Requirements:** extends what [[openspec:shacl-core#Shape reference polarity]] and [[openspec:shacl-core#Recursive shape semantics]] cover.

**tg.md sections touched:** [[decisions#Recursive shapes by the well-founded violation fixpoint]], [[decisions#Undetermined is a third outcome, not a violation]], [[constraints#Approximation fixpoint theory for recursive SHACL]], [[changes#add-shacl12-conditional-shapes]].
