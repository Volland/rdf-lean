## Purpose

The components SHACL 1.2 Core adds that LeanRDF validates: shapes for reifiers, unions of classes, datatypes and node kinds, path-valued property pairs, list components, explicit shape targets and settings per constraint, each with the semantics and the proven validators of `shacl-core`.

## ADDED Requirements

### Requirement: Reifier shapes
For a property shape with an IRI path `p`, `sh:reifierShape s` SHALL hold at `x` when every `r` with `r rdf:reifies <<( x p v )>>` in the data graph, for a value node `v`, conforms to `s`. With `sh:reificationRequired true`, each value node SHALL also have at least one reifier. Each violation SHALL be reported with `v` as its value. A path that is not an IRI SHALL be a read error.

#### Scenario: A claim without a source is reported
- **WHEN** `ex:alice ex:age 30 {| ex:date "2026-12-23" |}` is checked against a reifier shape that requires `ex:source`
- **THEN** the report has one `sh:ReifierShapeConstraintComponent` result with focus node `ex:alice` and value `30`

#### Scenario: A bare claim is reported when reification is required
- **WHEN** `ex:alice ex:age 30` has no reifier and `sh:reificationRequired` is true
- **THEN** the data does not conform, and without `sh:reificationRequired` it conforms

#### Scenario: Every reifier must conform
- **WHEN** a claim has two reifiers and one lacks the source
- **THEN** the data does not conform

### Requirement: Unions of classes, datatypes and node kinds
A SHACL list of IRIs as the value of `sh:class`, `sh:datatype` or `sh:nodeKind` SHALL hold for a value node when one member holds for it. Several values of `sh:class` SHALL remain a conjunction. A list with a member that is not an IRI, and a node-kind list with a combined kind such as `sh:IRIOrLiteral`, SHALL be a read error.

#### Scenario: Either datatype is accepted
- **WHEN** `sh:datatype ( xsd:string rdf:langString )` is checked on `"a"`, `"a"@en` and `1`
- **THEN** only `1` is reported

#### Scenario: Class lists and class values differ
- **WHEN** a value has type `ex:A` only
- **THEN** it satisfies `sh:class ( ex:A ex:B )` and violates `sh:class ex:A, ex:B`

### Requirement: Property pairs over paths
`sh:equals`, `sh:disjoint`, `sh:lessThan`, `sh:lessThanOrEquals` and `sh:subsetOf` SHALL take any SHACL property path and compare the value nodes with the nodes that path reaches from the focus node. `sh:subsetOf` SHALL hold when every value node is among them.

#### Scenario: Equals follows a path
- **WHEN** `sh:path ex:managerName ; sh:equals ( ex:manager ex:name )` is checked where the two sets differ in one node
- **THEN** the report has one `sh:EqualsConstraintComponent` result with that node as value

#### Scenario: Subset of a property
- **WHEN** `sh:path ex:primaryEmail ; sh:subsetOf ex:email` is checked on a primary email that is not an email
- **THEN** the report has one `sh:SubsetOfConstraintComponent` result with it as value

### Requirement: Some value conforms
`sh:someValue s` SHALL hold when at least one value node conforms to `s`, and SHALL be reported once, without a value, under `sh:SomeValueConstraintComponent`. Under recursion its reference SHALL be positive.

#### Scenario: One conforming value is enough
- **WHEN** `sh:someValue [ sh:class ex:Duck ]` is checked on a farmer who tends a duck and a goat
- **THEN** the farmer conforms, and one who tends only a goat does not

#### Scenario: No value does not conform
- **WHEN** the focus node has no value for the path
- **THEN** the report has one result

### Requirement: Root classes
`sh:rootClass c` SHALL hold for a value node that is an IRI and is `c` or a transitive `rdfs:subClassOf` descendant of `c` in the data graph; with a list, of one of its members.

#### Scenario: A class outside the hierarchy is reported
- **WHEN** `sh:rootClass ex:Animal` is checked on `ex:Animal`, `ex:Dog` (below `ex:Mammal` below `ex:Animal`) and `ex:Plant`
- **THEN** only `ex:Plant` is reported

### Requirement: List components
`sh:memberShape`, `sh:minListLength`, `sh:maxListLength` and `sh:uniqueMembers` SHALL report a value node that is not a SHACL list in the data graph. For a list they SHALL hold when every member conforms to the shape, when the length is within the bound, and, for `sh:uniqueMembers true`, when no member repeats. Each SHALL report a value node at most once.

#### Scenario: A member violates the member shape
- **WHEN** `sh:memberShape [ sh:nodeKind sh:IRI ]` is checked on `( ex:Alice ex:Bob "Charlie" )`
- **THEN** the report has one `sh:MemberShapeConstraintComponent` result with the list as value

#### Scenario: The empty list has length zero
- **WHEN** `sh:minListLength 1` is checked on `rdf:nil`
- **THEN** it is reported, and `sh:maxListLength 0` holds for it

#### Scenario: A cyclic or branching list is not a list
- **WHEN** a value node's `rdf:rest` chain returns to itself, or a node has two `rdf:first` values
- **THEN** each list component reports it, and validation terminates

### Requirement: Explicit shape targets
A node `x` with `x sh:shape S` in the data graph SHALL be a focus node of the shape `S` of the shapes graph. A class that is a `sh:ShapeClass` SHALL be an implicit class target, as a node shape that is an `rdfs:Class` is.

#### Scenario: The data names its shape
- **WHEN** the data has `ex:alice sh:shape ex:PersonShape` and `ex:PersonShape` has no target of its own
- **THEN** `ex:alice` is validated against `ex:PersonShape`, and `ex:bob` is not

#### Scenario: A shape the shapes graph does not have
- **WHEN** the data has `ex:alice sh:shape ex:Missing`
- **THEN** the command line exits 3 and names `ex:Missing`

### Requirement: Settings per constraint
`sh:severity`, `sh:message` and `sh:deactivated` on a reifier of a parameter triple SHALL apply to the constraint of that triple only, over the shape's own. A deactivated constraint SHALL not be checked. Several severities for one constraint SHALL be a read error.

#### Scenario: One constraint is a warning
- **WHEN** a shape has `sh:minCount 1 {| sh:severity sh:Warning |}` and `sh:maxCount 1`
- **THEN** a missing value is reported with `sh:Warning` and a second value with `sh:Violation`

#### Scenario: One constraint is deactivated
- **WHEN** `sh:minCount 1 {| sh:deactivated true |}` is checked on a node without values
- **THEN** it conforms

### Requirement: Every severity counts
A result of any severity, including `sh:Debug` and `sh:Trace`, SHALL make the report not conform.

#### Scenario: A debug result fails validation
- **WHEN** a violated constraint has the severity `sh:Debug`
- **THEN** the result is reported with `sh:Debug`, `sh:conforms` is false and the exit code is 1

### Requirement: Unique languages with base direction
`sh:uniqueLang` SHALL treat two directional literals as the same language only when their tags and base directions are equal, and a directional and a non-directional literal as different.

#### Scenario: Directions are distinct
- **WHEN** a node has `"A"@ar`, `"A"@ar--ltr` and `"A"@ar--rtl`
- **THEN** it conforms, and with a further `"B"@ar--ltr` it does not

### Requirement: Theorems keep their statements
`validate_conforms`, `validate_sound`, `validateSchema_conforms`, `validateSchema_sound`, `validateSchema_undetermined` and `typing_ofShapes` SHALL hold with the new components, with the statements they have, no `sorry`, and only Lean's standard axioms.

#### Scenario: The theorems are axiom-clean
- **WHEN** their axioms are printed
- **THEN** they are among `propext`, `Classical.choice` and `Quot.sound`

#### Scenario: Recursion through a reifier shape
- **WHEN** a provenance shape requires its own source claims to be reified and to conform to it, on data with a cycle of such claims
- **THEN** `stratify?` returns a stratification and no focus node is undetermined

### Requirement: SHACL 1.2 test suite
`lake test` in `shacl/` SHALL run the W3C SHACL 1.2 Core tests at a pinned commit with both validators. A skip SHALL have a reason from a closed list, and a skipped test that passes SHALL fail the run. No test SHALL report `conforms` where a violation is expected.

#### Scenario: Supported tests pass
- **WHEN** the pinned suite runs
- **THEN** every test for a component of this capability passes, and every skipped one names a component outside it
