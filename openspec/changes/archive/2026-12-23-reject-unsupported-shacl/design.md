## Context

- `readRaw` asks the shapes graph for each parameter it knows. Nothing looked at the triples left over.
- The theorems (`validateSchema_conforms`, `admit_conforms`) quantify over the schema the reader returns. A dropped constraint is outside every theorem.
- Shapes graphs are often mixed with other data: the W3C tests hold data, shapes, a manifest and a report in one file.

## Goals / Non-Goals

**Goals:**
- No constraint in a shape is dropped without an error that names it.
- Every SHACL 1.0 Core shapes graph that was read correctly is still read the same way.

**Non-Goals:**
- Implementing SHACL 1.2 or SHACL-SPARQL (`add-shacl12-core`, `add-shacl12-conditional-shapes`).
- A theorem that the reader is faithful. That needs a specification of "the constraints of a shapes graph" as triples.
- Following `owl:imports`, and `sh:shape` triples in the data graph.

## Decisions

### Unsupported shapes are refused, not ignored

A property in the SHACL namespace on a shape must be on one of two lists: those `readRaw` reads, and those that do not affect validation. Anything else is an error. The lists are closed, so a new SHACL version or a typo fails by default.

- motivated_by [[constraints#SHACL Core]]; motivated_by [[decisions#Elpi finds, Lean checks]]: a finder's failure must surface as a refusal, and the reader is on the untrusted side too.
- **Alternative rejected:** a warning beside the verdict. Agents read `verdict` and the exit code; a warning beside `proven` is lost.
- **Alternative rejected:** a list of known-unsupported properties. It misses typos and the next draft.
- **Alternative rejected:** a new verdict `unsupported`. Exit 3 already means that nothing was decided about the data, and every client handles it.

### Shapes are checked where they are declared, not everywhere

`checkShape` runs on every shape node read and on every declared `sh:NodeShape` or `sh:PropertyShape`, reached or not, because the misspelt part may be the target. Other subjects are left alone.

- **Alternative rejected:** refuse any unknown `sh:` triple in the graph. Mixed files hold reports, manifests and prefix declarations.

### Deactivated shapes may use anything

SHACL ignores a deactivated shape, so its contents cannot change the result. This gives users an explicit way to keep a constraint LeanRDF does not support.

## Constraints

- [[constraints#SHACL Core]] binds what may not be ignored (must). SHACL §1.5: a processor that does not support a requested `sh:entailment` signals a failure.

## Risks / Trade-offs

- **Shapes graphs that loaded now fail.** → The error names the shape and the property; `sh:deactivated true` is the way out.
- **An imported library with unsupported shapes fails even when unused.** → Accepted: whether it is unused is what a typo hides.
