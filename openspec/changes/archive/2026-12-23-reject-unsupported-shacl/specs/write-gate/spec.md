## ADDED Requirements

### Requirement: Unsupported shapes block admission
`leanrdf-gate admit` SHALL exit 3 with the verdict `input-error` and emit no records when the shapes graph uses something the SHACL validator does not implement.

#### Scenario: A gate with an unsupported shape admits nothing
- **WHEN** a write that the example's shapes admit is given shapes with `sh:reifierShape`
- **THEN** the exit code is 3, the verdict is `input-error` and the reason names the property
