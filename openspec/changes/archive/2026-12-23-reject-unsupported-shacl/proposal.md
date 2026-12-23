## Why

The shapes reader dropped every property it did not know. A shapes graph with `sh:reifierShape`, `sh:sparql` or the typo `sh:minCuont` was validated without that constraint, and `leanrdf-shacl` answered `proven`, exit 0, naming `validateSchema_conforms`. The theorem held of the shapes read, not of the file. On the W3C SHACL 1.2 Core tests, 32 of 173 reports said the data conforms where the expected report has a violation. `leanrdf-gate` admits writes with the same reader.

## What Changes

- **BREAKING (input that was silently misread):** `readShapes` and `readSchema` return an error for a shape that uses something the validator does not implement, so `leanrdf-shacl` and `leanrdf-gate` exit 3 (`input-error`) and name the shape and the property.
- Refused: unknown properties in the SHACL namespace, parameters of constraint components the shapes graph declares, `sh:` settings on a reified parameter, `sh:targetWhere` and `sh:target`, `sh:ShapeClass`, `sh:entailment`, non-boolean values of boolean parameters, non-IRI values of `sh:class` and `sh:targetClass`, blank-node target nodes, and a `sh:property` value without `sh:path`.
- Read as before: annotations (`sh:name`, `sh:order`, `sh:defaultValue`, …), properties of other vocabularies, and deactivated shapes whatever they use.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `shacl-core`: unsupported shapes are input errors.
- `write-gate`: a gate with unsupported shapes admits nothing.

## Impact

**Code:** `shacl/LeanRDFShacl/Support.lean` (new), `shacl/LeanRDFShacl/Read.lean`. No theorem changes: reading stays untrusted, and the validators are untouched.

**Requirements:** adds [[openspec:shacl-core#Unsupported shapes are input errors]] and [[openspec:write-gate#Unsupported shapes block admission]].

**tg.md sections touched:** [[decisions#Unsupported shapes are refused, not ignored]], [[simplifications#Constraints outside the shapes graph are not seen]], [[changes#reject-unsupported-shacl]]. Bound by [[constraints#SHACL Core]].

**Users:** a shapes graph that relied on an ignored constraint now fails to load. That is the point: remove the constraint, or set `sh:deactivated true` on its shape.
