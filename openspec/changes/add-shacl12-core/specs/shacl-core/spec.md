## MODIFIED Requirements

### Requirement: Triple terms in validation
`Shacl.Conforms` and the proven validator SHALL treat a triple term as a value node whose only node kind is `sh:TripleTerm`: every other `sh:nodeKind` value SHALL never be satisfied by it, `sh:datatype`, the range components, `sh:minLength`, `sh:maxLength`, `sh:pattern` and `sh:languageIn` SHALL be violated by it, and `sh:hasValue`, `sh:in`, `sh:equals` and `sh:disjoint` SHALL compare it by term equality. The correctness theorems SHALL keep their statements.

#### Scenario: nodeKind rejects a triple term
- **WHEN** a shape `sh:property [ sh:path rdf:reifies ; sh:nodeKind sh:BlankNodeOrIRI ]` is checked on `ex:r rdf:reifies <<( ex:a ex:p ex:b )>>`
- **THEN** the report has one `sh:NodeKindConstraintComponent` result with the triple term as value

#### Scenario: nodeKind TripleTerm accepts only triple terms
- **WHEN** `sh:nodeKind sh:TripleTerm` is checked on a triple term, an IRI, a blank node and a literal
- **THEN** only the triple term conforms

#### Scenario: hasValue matches a triple term
- **WHEN** `sh:hasValue <<( ex:a ex:p ex:b )>>` is checked on the same data
- **THEN** `ex:r` conforms

### Requirement: Unsupported shapes are input errors
`readShapes` and `readSchema` SHALL return an error naming the shape and the property when a shape uses something the validator does not implement, and SHALL NOT validate without it. Annotations, properties outside the SHACL namespace and deactivated shapes SHALL be read as before.

#### Scenario: A SHACL 1.2 parameter is refused
- **WHEN** a property shape has `sh:singleLine` or a shape has `sh:condition`
- **THEN** both readers return an error naming that property

#### Scenario: A SPARQL constraint is refused
- **WHEN** a shape has `sh:sparql`
- **THEN** both readers return an error naming `sh:sparql`

#### Scenario: A misspelt parameter is refused
- **WHEN** a property shape has `sh:minCuont 5`, or a declared node shape has `sh:targetClas ex:C` and no target
- **THEN** both readers return an error naming the misspelt property

#### Scenario: A declared constraint component is refused
- **WHEN** the shapes graph declares a `sh:ConstraintComponent` with a parameter on `ex:germanLabel` and a shape has a value for `ex:germanLabel`
- **THEN** both readers return an error naming the parameter and its component, and without that value the shape is read

#### Scenario: A setting on a reified parameter is refused
- **WHEN** a shape's `sh:minCount` triple has a reifier with `sh:severty`
- **THEN** both readers return an error naming `sh:severty` and `sh:minCount`

#### Scenario: Unknown targets and entailment are refused
- **WHEN** a shapes graph has `sh:targetWhere`, `sh:target` or `sh:entailment`
- **THEN** both readers return an error naming it

#### Scenario: A value with another meaning is refused
- **WHEN** a shape has `sh:closed ex:Other`, a blank node with triples as `sh:targetNode`, a blank node as `sh:values` or `sh:defaultValue`, or a `sh:property` value without `sh:path`
- **THEN** both readers return an error

#### Scenario: Annotations and deactivated shapes are read
- **WHEN** a property shape has `sh:name`, `sh:description`, `sh:order` and `sh:group`, or has an unknown parameter and `sh:deactivated true`
- **THEN** both readers read it

#### Scenario: The command line exits with 3
- **WHEN** `leanrdf-shacl validate --json` is given shapes with `sh:singleLine`
- **THEN** the verdict is `input-error`, the exit code is 3 and the reason names the property
