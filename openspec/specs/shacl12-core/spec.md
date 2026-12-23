# shacl12-core Specification

## Purpose

The components SHACL 1.2 Core adds that LeanRDF validates: shapes for reifiers, unions of classes, datatypes and node kinds, path-valued property pairs, list components, keys, closing by types, constant extra and default values, explicit shape targets and settings per constraint, each with the semantics and the proven validators of `shacl-core`.

## Requirements

### Requirement: Reifier shapes
For a property shape with an IRI path `p`, `sh:reifierShape s` SHALL hold at `x` when every `r` with `r rdf:reifies <<( x p v )>>` in the data graph, for a value node `v`, conforms to `s`. There SHALL be one result with value `v` per reifier that does not conform. A path that is not an IRI SHALL be a read error.

#### Scenario: A claim without a source is reported
- **WHEN** `ex:alice ex:age 30 {| ex:date "2026-12-23" |}` is checked against a reifier shape that requires `ex:source`
- **THEN** the report has one `sh:ReifierShapeConstraintComponent` result with focus node `ex:alice` and value `30`

#### Scenario: Every reifier must conform
- **WHEN** a claim has two reifiers and one lacks the source
- **THEN** the report has one result, with the claim's object as value

### Requirement: Required reification
With `sh:reificationRequired true`, each value node of a property shape with `sh:reifierShape` SHALL have at least one reifier, and one without SHALL be reported with itself as value. Without `sh:reifierShape`, `sh:reificationRequired` SHALL be a read error.

#### Scenario: A bare claim is reported when reification is required
- **WHEN** `ex:alice ex:age 30` has no reifier and `sh:reificationRequired` is true
- **THEN** the data does not conform, and without `sh:reificationRequired` it conforms

#### Scenario: Required reification without a shape is refused
- **WHEN** a property shape has `sh:reificationRequired true` and no `sh:reifierShape`
- **THEN** both readers return an error naming `sh:reificationRequired`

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
`sh:memberShape`, `sh:minListLength`, `sh:maxListLength` and `sh:uniqueMembers` SHALL report a value node that is not a SHACL list in the data graph, also for `sh:uniqueMembers false`. `rdf:nil` with a value of `rdf:first` or `rdf:rest` SHALL not be a list. For a list they SHALL hold when every member conforms to the shape, when the length is within the bound, and, for `sh:uniqueMembers true`, when no member repeats. Each SHALL report a value node at most once.

#### Scenario: A member violates the member shape
- **WHEN** `sh:memberShape [ sh:nodeKind sh:IRI ]` is checked on `( ex:Alice ex:Bob "Charlie" )`
- **THEN** the report has one `sh:MemberShapeConstraintComponent` result with the list as value

#### Scenario: The empty list has length zero
- **WHEN** `sh:minListLength 1` is checked on `rdf:nil`
- **THEN** it is reported, and `sh:maxListLength 0` holds for it

#### Scenario: A cyclic or branching list is not a list
- **WHEN** a value node's `rdf:rest` chain returns to itself, or a node has two `rdf:first` values
- **THEN** each list component reports it, and validation terminates

### Requirement: Unique values
`sh:uniqueValuesFor` with a property or a list of properties SHALL report a value node when another target node of the same shape has exactly the same set of values for every one of them, compared by term equality. A node without a value for any of them SHALL not be reported. The target nodes SHALL be those of the shape that has the parameter, also when the value node comes from `sh:node` or `sh:property`.

#### Scenario: Two records share an identifier
- **WHEN** two target records have `ex:id "7"` and a third has `ex:id "8"`
- **THEN** the first two are reported, each once

#### Scenario: A key of two properties
- **WHEN** records agree on `ex:country` and differ on `ex:number` under `sh:uniqueValuesFor ( ex:country ex:number )`
- **THEN** none is reported

#### Scenario: Equal numbers of different datatypes differ
- **WHEN** two records have `"4"^^xsd:integer` and `"04"^^xsd:byte`
- **THEN** none is reported

#### Scenario: Keys behind sh:node
- **WHEN** a shape without targets refers by `sh:node` to a shape with `sh:targetClass ex:Record` and `sh:uniqueValuesFor ex:id`
- **THEN** its value nodes are compared with the instances of `ex:Record`

### Requirement: Closing by types
`sh:closed sh:ByTypes` SHALL allow a value node the properties of `sh:property` paths collected from its types, their superclasses, the shapes that target those classes and the shapes these refer to by `sh:node`, all in the shapes graph, with `rdf:type` and `sh:ignoredProperties`. Each other property SHALL be reported as for `sh:closed true`.

#### Scenario: Properties of a superclass are allowed
- **WHEN** a student has a property that only the shape of its superclass `ex:Person` declares
- **THEN** it conforms with `sh:ByTypes` and is reported with `sh:closed true`

### Requirement: Collection of properties by type
For `sh:ByTypes`, superclasses and targeting shapes SHALL be followed only from a class of the shapes graph, and `sh:node` only from a declared node shape. Collection SHALL terminate on cycles.

#### Scenario: A cyclic class hierarchy
- **WHEN** two classes of the shapes graph are subclasses of each other and a shape of one declares `ex:p`
- **THEN** reading ends and a node of the other class may have `ex:p`

### Requirement: Constant extra and default values
The value nodes of a property shape with a predicate path SHALL be the nodes its path reaches, together with an IRI or literal value of `sh:values`; when that set is empty, they SHALL be the IRI or literal value of `sh:defaultValue`. A blank node as either value, several values of either, and either one with another kind of path SHALL be a read error.

#### Scenario: A default value is validated
- **WHEN** a property shape has `sh:defaultValue 0`, `sh:minCount 1` and `sh:minInclusive 18`, and the focus node has no value
- **THEN** the report has one `sh:MinInclusiveConstraintComponent` result with value `0` and no `sh:minCount` result

#### Scenario: A default value is not used beside a value
- **WHEN** the same shape is checked on a node with the value `20`
- **THEN** it conforms

#### Scenario: A computed default is refused
- **WHEN** `sh:defaultValue` is a blank node
- **THEN** both readers return an error naming `sh:defaultValue`

### Requirement: Explicit shape targets
A node `x` with `x sh:shape S` in the data graph SHALL be a focus node of the shape `S` of the shapes graph, whether or not `S` is typed as a shape. `leanrdf-shacl validate` SHALL exit 3 when `S` is not a shape of the shapes graph. A class that is a `sh:ShapeClass` SHALL be an implicit class target, as a node shape that is an `rdfs:Class` is.

#### Scenario: The data names its shape
- **WHEN** the data has `ex:alice sh:shape ex:PersonShape` and `ex:PersonShape` has no target of its own
- **THEN** `ex:alice` is validated against `ex:PersonShape`, and `ex:bob` is not

#### Scenario: A shape the shapes graph does not have
- **WHEN** the data has `ex:alice sh:shape ex:Missing`
- **THEN** `leanrdf-shacl validate` exits 3 and names `ex:Missing`

### Requirement: Settings per constraint
`sh:severity`, `sh:message` and `sh:deactivated` on a reifier of a parameter triple SHALL apply to the constraint of that triple only, over the shape's own. A deactivated constraint SHALL not be checked.

#### Scenario: One constraint is a warning
- **WHEN** a shape has `sh:minCount 1 {| sh:severity sh:Warning |}` and `sh:maxCount 1`
- **THEN** a missing value is reported with `sh:Warning` and a second value with `sh:Violation`

#### Scenario: One constraint is deactivated
- **WHEN** `sh:minCount 1 {| sh:deactivated true |}` is checked on a node without values
- **THEN** it conforms

#### Scenario: A deactivated reference
- **WHEN** `sh:property ex:P {| sh:deactivated true |}` is read
- **THEN** `ex:P` is not checked through that triple

#### Scenario: An unsupported parameter may be deactivated
- **WHEN** a shape has `sh:singleLine true {| sh:deactivated true |}`
- **THEN** both readers read the shape

### Requirement: Refused settings
Several severities for one constraint SHALL be a read error, also on different triples of a constraint with two parameters such as `sh:pattern` and `sh:flags`. A severity or message on a `sh:property` triple SHALL be a read error. *Severities under negation* SHALL apply to a constraint's own severity.

#### Scenario: Two severities on one constraint are refused
- **WHEN** a shape has `sh:pattern "a" {| sh:severity sh:Info |}` and `sh:flags "i" {| sh:severity sh:Warning |}`
- **THEN** both readers return an error naming `sh:severity`

#### Scenario: A severity on a property reference is refused
- **WHEN** a shape has `sh:property ex:P {| sh:severity sh:Info |}`
- **THEN** both readers return an error naming `sh:severity` and `sh:property`

#### Scenario: A debug constraint under negation is refused
- **WHEN** a shape has `sh:not [ sh:class ex:C {| sh:severity sh:Debug |} ]`
- **THEN** both readers return an error naming `sh:Debug`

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
`validate_conforms`, `validate_sound`, `validateSchema_conforms`, `validateSchema_sound`, `validateSchema_undetermined` and `typing_ofShapes` SHALL hold with the new components, with the statements they have, no `sorry`, and only Lean's standard axioms. For a schema and data that use nothing of this capability, `SchemaConforms` SHALL be proven equivalent to its definition before this change (`schemaConforms_conservative`).

#### Scenario: The theorems are axiom-clean
- **WHEN** their axioms are printed
- **THEN** they are among `propext`, `Classical.choice` and `Quot.sound`

#### Scenario: Recursion through a reifier shape
- **WHEN** a provenance shape requires its own source claims to be reified and to conform to it, on data with a cycle of such claims
- **THEN** `stratify?` returns a stratification and no focus node is undetermined

### Requirement: SHACL 1.2 test suite
`lake test` in `shacl/` SHALL run the W3C SHACL 1.2 Core tests at a pinned commit with both validators. A skip SHALL have a reason from a closed list, where `severity-default` marks the tests that expect *Every severity counts* not to hold, and a skipped test that passes SHALL fail the run. No test SHALL report `conforms` where a violation is expected.

#### Scenario: Supported tests pass
- **WHEN** the pinned suite runs
- **THEN** every test passes or is skipped, and each skipped one has the reason `condition`, `target-where`, `at-risk` or `severity-default`
