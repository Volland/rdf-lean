## Purpose

Shapes that apply only where another shape holds, and constraints over a shape's whole target set, from SHACL 1.2 Core: `sh:condition`, `sh:targetWhere`, `sh:uniqueValuesFor` and `sh:closed sh:ByTypes`, with defined outcomes under recursion.

## ADDED Requirements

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
The nodes of the data graph that conform to a value of a shape's `sh:targetWhere` SHALL be focus nodes of the shape. A node whose conformance to it is undetermined SHALL be reported as undetermined, unless it conforms to the shape itself.

#### Scenario: Adults are selected
- **WHEN** `sh:targetWhere` selects persons with an `ex:age` of at least 18 and the shape requires `ex:votedFor`
- **THEN** an adult without it is reported and a minor is not

#### Scenario: An undetermined selection is not skipped
- **WHEN** the selecting shape refers to its own negation, and the selected node violates the shape
- **THEN** the report does not conform and lists the node as undetermined

### Requirement: Unique values
`sh:uniqueValuesFor` with a property or a list of properties SHALL report a value node when another target node of the same shape has exactly the same set of values for every one of them, compared by term equality. A node without a value for any of them SHALL not be reported. Together with `sh:targetWhere` on the same shape it SHALL be a read error.

#### Scenario: Two records share an identifier
- **WHEN** two target records have `ex:id "7"` and a third has `ex:id "8"`
- **THEN** the first two are reported, each once

#### Scenario: A key of two properties
- **WHEN** records agree on `ex:country` and differ on `ex:number` under `sh:uniqueValuesFor ( ex:country ex:number )`
- **THEN** none is reported

#### Scenario: Equal numbers of different datatypes differ
- **WHEN** two records have `"4"^^xsd:integer` and `"04"^^xsd:byte`
- **THEN** none is reported

### Requirement: Closing by types
`sh:closed sh:ByTypes` SHALL allow a value node the properties of `sh:property` paths collected from its types, their superclasses, the shapes that target those classes and the shapes these refer to by `sh:node`, all in the shapes graph, with `rdf:type` and `sh:ignoredProperties`. Each other property SHALL be reported as for `sh:closed true`. Collection SHALL terminate on cycles.

#### Scenario: Properties of a superclass are allowed
- **WHEN** a student has a property that only the shape of its superclass `ex:Person` declares
- **THEN** it conforms with `sh:ByTypes` and is reported with `sh:closed true`

### Requirement: Conditional validation theorems
`validateSchema_conforms`, `validateSchema_sound` and `validateSchema_undetermined` SHALL hold with these features, and a schema without them SHALL have the typing and the report it has today. They SHALL use only Lean's standard axioms.

#### Scenario: Old schemas are unchanged
- **WHEN** the SHACL 1.0 and `shacl12-core` tests run
- **THEN** every report is as before

#### Scenario: Conditional theorems are axiom-clean
- **WHEN** the axioms of the three theorems are printed
- **THEN** they are among `propext`, `Classical.choice` and `Quot.sound`
