# shacl12-conditional Specification

## Purpose

Shapes that apply only where another shape holds, from SHACL 1.2 Core: `sh:condition` and `sh:targetWhere`, with defined outcomes under recursion.

## Requirements

### Requirement: Conditional shapes
A focus node SHALL be checked against the constraints of a shape only when it conforms to every value of the shape's `sh:condition`; otherwise it SHALL conform to the shape. For a property shape the condition SHALL be checked on the focus node, not on its values. Checking a condition SHALL produce no results. The reference SHALL be negative.

#### Scenario: A constraint applies under its condition
- **WHEN** a shape with the condition `ex:risk "high"` requires two values of `ex:source`, and two claims with one source each have the risks `high` and `low`
- **THEN** only the high-risk claim is reported

#### Scenario: Conditions hold behind sh:node
- **WHEN** a conditional shape is reached through `sh:node` from a node that does not meet its condition
- **THEN** that node conforms to it

#### Scenario: Conditions of superclasses apply
- **WHEN** the condition is a class that is also a node shape and has a superclass that is one
- **THEN** the focus node must conform to both for the shape to apply

#### Scenario: A shape that is its own condition
- **WHEN** a shape has itself as `sh:condition` and a constraint its target violates
- **THEN** `stratify?` returns `none` and the target is undetermined

### Requirement: Targets by shape
The nodes of the data graph, its subjects and objects, that conform to a value of a shape's `sh:targetWhere` SHALL be focus nodes of the shape. A node whose conformance to it is undetermined SHALL be reported as undetermined, unless it conforms to the shape itself.

#### Scenario: Adults are selected
- **WHEN** `sh:targetWhere` selects persons with an `ex:age` of at least 18 and the shape requires `ex:votedFor`
- **THEN** an adult without it is reported and a minor is not

#### Scenario: Predicates are not nodes
- **WHEN** `sh:targetWhere [ sh:nodeKind sh:IRI ]` is used on data where `ex:p` occurs only as a predicate
- **THEN** `ex:p` is not a focus node

#### Scenario: An undetermined selection is not skipped
- **WHEN** the selecting shape refers to its own negation, and the selected node violates the shape
- **THEN** the report does not conform and lists the node as undetermined

### Requirement: Keys and selected targets
A shape with both `sh:uniqueValuesFor` and `sh:targetWhere` SHALL be a read error.

#### Scenario: A key over selected targets is refused
- **WHEN** a shape has `sh:targetWhere` and `sh:uniqueValuesFor ex:id`
- **THEN** both readers return an error naming both properties

### Requirement: Severities in conditions and selections
*Severities under negation* of `shacl-core` SHALL also hold for the values of `sh:condition` and `sh:targetWhere` and the shapes they refer to.

#### Scenario: A debug condition is refused
- **WHEN** a value of `sh:condition` or `sh:targetWhere` has `sh:severity sh:Debug`
- **THEN** both readers return an error naming `sh:Debug`

### Requirement: Conditional validation theorems
`validateSchema_conforms`, `validateSchema_sound` and `validateSchema_undetermined` SHALL hold with these features, and `SchemaConforms` for a schema without them SHALL be proven equivalent to its definition before this change (`schemaConforms_conservative`). They SHALL use only Lean's standard axioms.

#### Scenario: Old schemas are unchanged
- **WHEN** the SHACL 1.0 and `shacl12-core` tests run
- **THEN** every report is as before

#### Scenario: Conditional theorems are axiom-clean
- **WHEN** the axioms of the three theorems are printed
- **THEN** they are among `propext`, `Classical.choice` and `Quot.sound`
