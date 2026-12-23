## Context

- `violOp` maps a set of violated pairs (node, shape) to the next one; its references are positive, negative or mixed.
- `SchemaConforms G Σ` says every focus node of every shape has the typing `conforms`. Focus nodes come from targets that read only the graph.

## Goals / Non-Goals

**Goals:** the two features under recursion too, with `validateSchema`'s three theorems.

**Non-Goals:** `sh:uniqueValuesFor` in a shape with `sh:targetWhere` (refused, see below); node expressions.

## Decisions

### A condition is a negative reference

A pair `(x, S)` is violated when every condition of `S` conforms at `x` and some constraint of `S` is violated. More conformance of a condition gives more violations of `S`, so the edge is negative, as for `sh:not`. A cycle through `sh:condition` is therefore not stratified and may leave nodes undetermined.

A condition is not a component: it is read at the focus node, also for a property shape, where components are read at value nodes. `reads` of `add-shacl12-core` covers this once a shape's reads are those of its components and its conditions.

A condition with a severity the draft leaves out of conformance would be met there and not here, so the check would be skipped. *Severities under negation* refuses it.

- **Alternative rejected:** reading `sh:condition c` as `sh:or ( [ sh:not c ] S )`. The meaning agrees, but results would come from the `sh:or`, and the specification says conditions produce none.

### Targets by shape read the typing after the fixpoint

`sh:targetWhere w` adds no edge: whether `x` is a focus node does not change whether `x` conforms to a shape. Focus nodes are read off the finished typing. SHACL 1.2 §6.7.3 calls such a loop recursive; here it is harmless.

The nodes of a graph are its subjects and objects. `graphTerms` also has the predicates, so the selection ranges over a set of its own.

A selecting shape decides what is checked, so a severity the draft exempts is refused in it too, as in a condition.

For a node whose typing for `w` is undetermined, the node *may* be a focus node. It is listed as undetermined unless it conforms to `S` anyway. So `SchemaConforms` requires of every node of the data graph: it violates `w`, or it conforms to `S`.

- **Alternative rejected:** treat undetermined as "not selected". A check would be skipped without saying so, the fault `reject-unsupported-shacl` removed.

### Keys need fixed targets

`sh:uniqueValuesFor` compares a value node with the target nodes of its own shape. With `sh:targetWhere` the target set would depend on the typing. The polarity is clear: more conformance to the selecting shape gives more targets and so more violations, a negative reference. But it is read at every node of the data for each value node, so the computed universe would always be all nodes, and one undetermined selection could make every key undetermined. The combination is a read error until someone needs it.

## Constraints

- SHACL 1.2 Core §3.1.3.6, §3.1.7 (Working Draft, 17 December 2026) (must).
- [[constraints#Approximation fixpoint theory for recursive SHACL]] (must).

## Risks / Trade-offs

- **`sh:targetWhere` checks every node of the data.** → The typing is computed only for pairs it reaches; a `sh:class` in the selecting shape narrows the start set by index.
