## Context

- The theorems are about the schema the reader returns, so a constraint lost while reading is outside all of them.
- The W3C suites fix some readings that look like mistakes. `path-strange-001` and `-002` read a list that also has `sh:inversePath` as the list. `qualified-001` reads `sh:qualifiedMinCount` without `sh:qualifiedValueShape` as no constraint.

## Goals / Non-Goals

**Goals:** no constraint is lost or decided by picking one of two values, unless a W3C test asks for that reading; every W3C test that passes still passes.

**Non-Goals:** all syntax rules of §6.12. A rule is added when breaking it can lose a constraint or make the result depend on a choice.

## Decisions

### Shapes are found by what they have, not only by their type

The draft calls a node a shape when it has a target or a parameter, whether or not it is typed. The check therefore runs on every subject of a target or parameter, not only on declared shapes. A value of `sh:parameter` in a declared constraint component is exempt: it has `sh:path` and `sh:datatype` but is not a shape.

An undeclared node whose only target is misspelt still has parameters, so it is found.

- **Alternative rejected:** refuse every unknown `sh:` triple. Files mix shapes with reports and manifests.

### Severities under negation are refused

LeanRDF counts results of every severity. At the top, and through positive references, that can only reject more than the 1.2 default does. Below a negative reference it is the other way round: for `sh:not [ sh:severity sh:Debug ; sh:class ex:C ]` a node outside `ex:C` conforms here and violates under the 1.2 default. Refusing the combination keeps "every severity counts" on the safe side.

The set follows the draft's default: `sh:Violation`, `sh:Warning` and `sh:Info` count; every other IRI is refused there.

- motivated_by [[decisions#Every severity counts against conformance]].
- **Alternative rejected:** implement the draft's set. `Conforms` would depend on severities, and each caller would have to say which verdict it means.
- **Alternative rejected:** leave it. `proven` would then cover data that a conforming 1.2 processor reports.

### The verdict counts what it checked

`shapes` and `focusNodes` let a client tell "everything conforms" from "nothing was checked". An empty shapes graph is not an error: a gate may start without shapes.

## Constraints

- [[constraints#SHACL Core]] (must). SHACL 1.2 Core §6.7.2: a processor SHOULD fail on an ill-formed shapes graph.

## Risks / Trade-offs

- **SHACL 1.0 graphs with a custom severity under `sh:not` stop loading.** → The error names the shape and the severity; remove the severity, which has no effect there.
- **`sh:not ex:Empty` with an empty named shape stops loading.** → A blank node `[]` still means "anything".

## Open Questions

- Should a shapes graph with `owl:imports` be refused? The draft says processors should follow imports, and recommends `owl:imports sh:`, so refusing all of them would hit good files. It stays a documented simplification.
