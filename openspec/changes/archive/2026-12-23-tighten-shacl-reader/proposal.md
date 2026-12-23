## Why

`reject-unsupported-shacl` refuses properties the reader does not know. A review on 2026-12-23 found known properties whose constraint is still lost, each with the verdict `proven`:

- an undeclared shape with a misspelt target: the schema has no shapes, and everything conforms;
- an unusable `sh:pattern` under `sh:not`: the inner shape always fails, so the outer one always holds;
- a path node with two operators, of which one is dropped;
- `sh:node ex:Typo`, where `ex:Typo` has no triples and so no constraints.

Two values of `sh:severity` are also read, and one of them is picked.

## What Changes

- **BREAKING (input that was silently misread):** `readShapes` and `readSchema` refuse the ill-formed shapes above, naming the shape and the reason; `leanrdf-shacl` and `leanrdf-gate` exit 3.
- **BREAKING:** a severity that SHACL 1.2 leaves out of conformance is refused on a shape that is read through negation, where the 1.0 and 1.2 readings give opposite answers.
- The JSON verdict says how many shapes and focus nodes were checked.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `shacl-core`: ill-formed shapes and ambiguous severities are input errors; the verdict counts what it checked.

## Impact

**Depends on:** `reject-unsupported-shacl`.

**Code:** `shacl/LeanRDFShacl/Support.lean`, `Read.lean`, `Run.lean`; recorded outputs of the examples that print a SHACL verdict. No theorem changes.

**tg.md sections touched:** [[decisions#Unsupported shapes are refused, not ignored]], [[decisions#Every severity counts against conformance]], [[simplifications#Constraints outside the shapes graph are not seen]], [[changes#tighten-shacl-reader]]. Bound by [[constraints#SHACL Core]].

**Non-goals:** a full check of the draft's syntax rules (§6.12); following `owl:imports`; the values of `xsd:date`.
