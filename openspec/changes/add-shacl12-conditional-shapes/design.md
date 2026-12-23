## Context

- `violOp` maps a set of violated pairs (node, shape) to the next one; its references are positive, negative or mixed.
- `SchemaConforms G Σ` says every focus node of every shape has the typing `conforms`. Focus nodes come from targets that read only the graph.

## Goals / Non-Goals

**Goals:** the four features under recursion too, with `validateSchema`'s three theorems.

**Non-Goals:** `sh:uniqueValuesFor` in a shape with `sh:targetWhere` (refused, see below); node expressions.

## Decisions

### A condition is a negative reference

A pair `(x, S)` is violated when every condition of `S` conforms at `x` and some constraint of `S` is violated. More conformance of a condition gives more violations of `S`, so the edge is negative, as for `sh:not`. A cycle through `sh:condition` is therefore not stratified and may leave nodes undetermined.

- **Alternative rejected:** reading `sh:condition c` as `sh:or ( [ sh:not c ] S )`. The meaning agrees, but results would come from the `sh:or`, and the specification says conditions produce none.

### Targets by shape read the typing after the fixpoint

`sh:targetWhere w` adds no edge: whether `x` is a focus node does not change whether `x` conforms to a shape. Focus nodes are read off the finished typing. SHACL 1.2 §6.7.3 calls such a loop recursive; here it is harmless.

For a node whose typing for `w` is undetermined, the node *may* be a focus node. It is listed as undetermined unless it conforms to `S` anyway. So `SchemaConforms` requires of every node of the data graph: it violates `w`, or it conforms to `S`.

- **Alternative rejected:** treat undetermined as "not selected". A check would be skipped without saying so, the fault `reject-unsupported-shacl` removed.

### Keys need fixed targets

`sh:uniqueValuesFor` compares a value node with the target nodes of its own shape. With `sh:targetWhere` the target set would depend on the typing, and typing on it, with no polarity. The combination is a read error.

### Closing by types is computed from the shapes graph

`P` for `sh:ByTypes` depends on the types of the value node and on classes and shapes of the shapes graph, not on conformance. The reader precomputes the allowed properties per class (visiting each node once), so the component stays a graph test without references.

## Constraints

- SHACL 1.2 Core §3.1.3.6, §3.1.7, §6.10.9.1, §6.10.9.5 (Working Draft, 17 December 2026) (must).
- [[constraints#Approximation fixpoint theory for recursive SHACL]] (must).

## Risks / Trade-offs

- **`sh:targetWhere` checks every node of the data.** → The typing is computed only for pairs it reaches; a `sh:class` in the selecting shape narrows the start set by index.
