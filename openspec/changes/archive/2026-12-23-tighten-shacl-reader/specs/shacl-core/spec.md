## ADDED Requirements

### Requirement: Ill-formed shapes are input errors
`readShapes` and `readSchema` SHALL return an error naming the shape and the reason when reading a shape would lose a constraint or pick one of several values. Every subject of a target or a constraint parameter SHALL be checked, declared as a shape or not. A reading that a W3C SHACL Core test requires SHALL be kept.

#### Scenario: An undeclared shape is checked
- **WHEN** `ex:S` has no type, `sh:targetNod ex:a` and a `sh:property`
- **THEN** both readers return an error naming `sh:targetNod`

#### Scenario: A parameter declaration is not a shape
- **WHEN** a constraint component that no shape uses declares a parameter with `sh:path`, `sh:datatype` and `sh:optional`
- **THEN** both readers read the shapes graph

#### Scenario: Several values are refused
- **WHEN** a shape has two values of `sh:severity`, `sh:deactivated`, `sh:datatype` or `sh:nodeKind`
- **THEN** both readers return an error naming the property

#### Scenario: An unusable pattern is refused
- **WHEN** a shape has `sh:pattern "["`, directly or below `sh:not`
- **THEN** both readers return an error naming the pattern

#### Scenario: A path with two operators is refused
- **WHEN** a path node has `sh:inversePath` and `sh:zeroOrMorePath` and is not a list
- **THEN** both readers return an error, and the W3C tests `path-strange-001` and `path-strange-002` still pass

#### Scenario: A reference to nothing is refused
- **WHEN** a shape has `sh:node ex:Typo` and `ex:Typo` is the subject of no triple in the shapes graph
- **THEN** both readers return an error naming `ex:Typo`, and `sh:not []` is read

#### Scenario: A qualified count without a shape is read
- **WHEN** a shape has `sh:qualifiedMinCount 5` and no `sh:qualifiedValueShape`
- **THEN** the shape is read without a qualified constraint, as the W3C test `qualified-001` requires

### Requirement: Severities under negation
A shape whose severity is not `sh:Violation`, `sh:Warning` or `sh:Info` SHALL be an input error naming the shape and the severity when a path of shape references that contains a negative or mixed one leads to it. A deactivated shape SHALL be exempt.

#### Scenario: A debug shape under sh:not is refused
- **WHEN** a shape has `sh:not [ sh:severity sh:Debug ; sh:class ex:C ]`
- **THEN** both readers return an error naming `sh:Debug`

#### Scenario: Negation further up counts
- **WHEN** `sh:not` refers to a shape whose `sh:property` value has `sh:severity sh:Trace`
- **THEN** both readers return an error naming `sh:Trace`

#### Scenario: A debug shape outside negation is read
- **WHEN** a property shape with `sh:severity sh:Debug` is reached only through `sh:property` and `sh:node`
- **THEN** both readers read it, and a result with that severity makes the report not conform

### Requirement: The verdict counts what it checked
The JSON verdict of `leanrdf-shacl validate` SHALL have `shapes`, the number of shapes read, and `focusNodes`, the number of pairs of a focus node and a shape that were validated.

#### Scenario: Nothing was checked
- **WHEN** an empty shapes graph is validated with `--json`
- **THEN** the verdict is `proven` with `shapes` 0 and `focusNodes` 0
