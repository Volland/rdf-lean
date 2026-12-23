## Context

- `Component` (trees) and `RComp ρ` (schemas) list the components; `Conforms` and `violOp` give their meaning, and each new constructor adds a case to about ten proofs.
- Recursion is a well-founded fixpoint over `violOp`, which must stay monotone in positive and antitone in negative references.
- SHACL 1.2 leaves recursion undefined (§6.7.3), as 1.0 did, so the fixpoint semantics needs no change of principle.

## Goals / Non-Goals

**Goals:** the listed components with `validateSchema_conforms`, `_sound` and `_undetermined` keeping their statements; the W3C 1.2 tests for them.

**Non-Goals:** see the proposal. No version switch: the additions are refused today, so reading them changes no accepted shapes graph.

## Decisions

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

`Target.explicit` selects `x` when `x sh:shape S` is in the *data* graph, for the shape's own IRI. Roots must then include every shape with an IRI, so `readSchema` keeps every declared shape, not only those with targets.

### The test suite is pinned

`ShaclTests/data/core12/` holds the W3C suite at commit `81ce3541fe862689146945a6b65abb50f60f2b00` with its licence. A skip list names each unsupported test with a reason from a closed set (`condition`, `target-where`, `unique-values-for`, `closed-by-types`, `node-expression`, `severity`, `at-risk`).

## Constraints

- SHACL 1.2 Core, W3C Working Draft of 17 December 2026: becomes the constraint "SHACL 1.2 Core additions" and binds every requirement of `shacl12-core` (must).
- [[constraints#Approximation fixpoint theory for recursive SHACL]] binds the polarity of new references (must).

### Every severity counts

A result of any severity makes the report not conform, `sh:Debug` and `sh:Trace` included. The draft (§6.9.1.2) leaves those two out of `sh:conforms` by default. `SchemaConforms` stays one judgement without severities, as in SHACL 1.0. To ignore a constraint, deactivate it.

- motivated_by [[decisions#Every severity counts against conformance]].
- **Alternative rejected:** a second verdict that leaves out the two severities. A gate would have to say which one it means.

## Risks / Trade-offs

- **The draft changes.** → The pinned commit and the constraint's date say which draft is meant; an update is a new change.
- **Proof size.** → Land in groups: term tests and unions first (no new references), then property pairs, then lists, then the three shape references.
