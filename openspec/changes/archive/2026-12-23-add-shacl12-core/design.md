## Context

- `Component` (trees) and `RComp ρ` (schemas) list the components; `Conforms` and `violOp` give their meaning, and each new constructor adds a case to about ten proofs.
- Recursion is a well-founded fixpoint over `violOp`, which must stay monotone in positive and antitone in negative references.
- SHACL 1.2 leaves recursion undefined (§6.7.3), as 1.0 did, so the fixpoint semantics needs no change of principle.

## Goals / Non-Goals

**Goals:** the listed components, in both the tree and the schema semantics, with `validateSchema_conforms`, `_sound` and `_undetermined` keeping their statements; the W3C 1.2 tests for them.

**Non-Goals:** see the proposal. No version switch. Most additions are refused today, so reading them changes no accepted shapes graph. Three are read today and change results: see *Three readings change*.

## Decisions

### Two refactors come first

Both land before any new component and change no result and no theorem statement.

**What a component reads.** `CompHoldsR.mono_on`, `violOp_le_on` and `depsX` assume that a component reads a referenced shape at a value node. The new references do not: `sh:memberShape` reads it at list members and `sh:reifierShape` at reifiers, and later `sh:condition` at the focus node. A function `reads` gives the pairs (node, shape) a component reads at a focus node; the locality lemma, `depsX` and the closure of the universe are stated over it. For today's components it is value nodes times references.

**Components without references.** Today every component has a case in `Component`, in `RComp`, in two semantics, in two validators and in the agreement proof. Those that refer to no shape move into one type `LocalComp`, with one semantics, one computation and one correctness lemma, embedded in both by a single constructor. Of the additions, only `sh:someValue`, `sh:memberShape` and `sh:reifierShape` then need cases in the recursion proofs.

- **Alternative rejected:** drop the tree semantics. It is the readable statement of SHACL 1.0, and `typing_ofShapes` ties the fixpoint to it.

### Three readings change

- `sh:uniqueLang` ignores base directions today; `"A"@ar--ltr` beside `"A"@ar--rtl` stops being a violation.
- `sh:shape` in the data is ignored today; it adds focus nodes.
- `sh:defaultValue` is an annotation in SHACL 1.0 and is read as one today; in 1.2 it is a value node when there is no other (§6.9.4.2).

The third can admit more: `sh:minCount 1` with a default holds for a node without a value. This is the draft's meaning, and the CHANGELOG lists it as breaking. Constant `sh:values` comes with it, since both change the same definition.

- **Alternative rejected:** refuse `sh:defaultValue`. Form-building shapes of SHACL 1.0 use it widely, and constants are part of Core.

### Settings belong to constraints

A shape keeps, beside its components and in their order, a setting for each: a severity and messages, filled from the shape's own when the parameter triple has none. The validators apply it when they build results, so `compResults` and the semantics see the components as before. A deactivated constraint is left out while reading, before its parameter is checked for support, as a deactivated shape is. The semantics do not change.

A severity or message on a `sh:property` triple is refused: the results are those of the property shape, which have settings of their own, and the draft does not say which wins.

### Keys and closing are local components

`sh:uniqueValuesFor` compares a value node with the target nodes of its own shape. Its component carries that shape's targets, because `flatShape` drops the targets of shapes that are only referred to. With targets that read only the graph it refers to no shape, and neither does `sh:closed sh:ByTypes`: `P` depends on the types of the value node and on the shapes graph. The reader precomputes the allowed properties per class, visiting each node once.

### New components desugar where the report allows it

A result names its component (`sh:SomeValueConstraintComponent`), so a component can share the *semantics* of an old one but not its constructor. `sh:someValue s` is stated as `sh:qualifiedValueShape s; sh:qualifiedMinCount 1` and reported under its own IRI. Unions generalize the parameter (`class_ (cs : List IRI)`), and a single IRI is a list of one.

- **Alternative rejected:** a preprocessor that rewrites 1.2 shapes to 1.0 shapes. Reports would name shapes and components the user never wrote.

### Every new shape reference is positive

`sh:someValue`, `sh:memberShape` and `sh:reifierShape` hold more often when the referenced shape conforms more often. They become positive edges, so `violOp_mono` and `violOp_anti` gain cases but `Stratified` keeps its definition.

### Reifiers are read by term equality

For a focus node `x`, predicate path `p` and value `v`, the reifiers are the `r` with `r rdf:reifies <<( x p v )>>` in the data graph. No entailment is applied, and the triple itself need not be asserted beyond being a value of `p`.

- motivated_by [[decisions#Triple terms are a recursive Term constructor]].

### Lists are a relation, not a parser

`ListOf G v ms` states that `v` is a SHACL list with members `ms` in the data graph (each node with exactly one `rdf:first` and one `rdf:rest`, no cycle). A value without such an `ms` violates each list component. The validator computes `ms` with the graph's size as fuel, proven complete: a longer walk repeats a node.

### `sh:shape` makes targets depend on the data

`Target.explicit` selects `x` when `x sh:shape S` is in the *data* graph, for the shape's own IRI. Roots must then include every node that is a shape by the draft's definition: declared, or with a target or a parameter, or referred to.

The data decides which shapes are named, so a name without a shape cannot be found by the reader. One function lists such triples for a graph and a schema, and both command lines call it: `leanrdf-shacl` exits 3, and the gate rejects the write with exit 1. The gate checks the post-state, so a bad triple does not enter the store and a delta that removes one passes.

- **Alternative rejected:** ignore the triple. The data says it is to be validated, and `proven` would hide that it was not.
- **Alternative rejected:** an input error at the gate. The writer caused it, not the shapes, so it is a rejection the writer can repair.

### The test suite is pinned

`ShaclTests/data/core12/` holds the W3C suite at commit `81ce3541fe862689146945a6b65abb50f60f2b00` with its licence. A skip list names each unsupported test with a reason from a closed set (`condition`, `target-where`, `at-risk`, `severity-default`).

## Constraints

- SHACL 1.2 Core, W3C Working Draft of 17 December 2026: becomes the constraint "SHACL 1.2 Core additions" and binds every requirement of `shacl12-core` (must).
- [[constraints#Approximation fixpoint theory for recursive SHACL]] binds the polarity of new references (must).

### Every severity counts

A result of any severity makes the report not conform, `sh:Debug` and `sh:Trace` included. The draft (§6.9.1.2) leaves those two out of `sh:conforms` by default. `SchemaConforms` stays one judgement without severities, as in SHACL 1.0. This is on the safe side only outside negation; below a negative reference `tighten-shacl-reader` refuses the severities the draft exempts, and the same holds for a constraint's own severity. To ignore a constraint, deactivate it.

- motivated_by [[decisions#Every severity counts against conformance]].
- **Alternative rejected:** a second verdict that leaves out the two severities. A gate would have to say which one it means.

## Risks / Trade-offs

- **The draft changes.** → The pinned commit and the constraint's date say which draft is meant; an update is a new change.
- **Proof size.** → Land in groups: term tests and unions first (no new references), then property pairs, lists, keys and closing, then the three shape references.
- **`SchemaConforms` changes its meaning while the theorems keep their text.** → `schemaConforms_conservative` proves the old and new definitions equivalent for schemas and data without the additions.
- **Dates.** `xsd:date` has no value in LeanRDF: an ill-formed one passes `sh:datatype xsd:date`, and none passes `sh:minInclusive`. → The provenance example uses `xsd:dateTime`, which has one.
