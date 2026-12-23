## MODIFIED Requirements

### Requirement: Unsupported shapes block admission
`leanrdf-gate admit` SHALL exit 3 with the verdict `input-error` and emit no records when the shapes graph uses something the SHACL validator does not implement.

#### Scenario: A gate with an unsupported shape admits nothing
- **WHEN** a write that the example's shapes admit is given shapes with `sh:sparql`
- **THEN** the exit code is 3, the verdict is `input-error` and the reason names the property

## ADDED Requirements

### Requirement: Explicit targets at the gate
When the asserted post-state has a triple `x sh:shape S` and `S` is not a shape of the shapes graph, `leanrdf-gate admit` SHALL reject the delta with exit 1, emit no records, and name `x` and `S` among the reasons.

#### Scenario: A write that names a missing shape is rejected
- **WHEN** a delta adds `ex:alice sh:shape ex:Missing`
- **THEN** the exit code is 1 and the reasons name `ex:alice` and `ex:Missing`

#### Scenario: Removing the triple repairs the store
- **WHEN** the store has such a triple and a delta removes it
- **THEN** the triple is no reason to reject that delta
