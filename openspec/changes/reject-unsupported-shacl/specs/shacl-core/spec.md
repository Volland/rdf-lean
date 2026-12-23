## ADDED Requirements

### Requirement: Unsupported shapes are input errors
`readShapes` and `readSchema` SHALL return an error naming the shape and the property when a shape uses something the validator does not implement, and SHALL NOT validate without it. Annotations, properties outside the SHACL namespace and deactivated shapes SHALL be read as before.

#### Scenario: A SHACL 1.2 parameter is refused
- **WHEN** a property shape has `sh:reifierShape` or `sh:minListLength`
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
- **WHEN** a shape's `sh:minCount` triple has a reifier with `sh:severity`
- **THEN** both readers return an error naming `sh:severity` and `sh:minCount`

#### Scenario: Unknown targets and entailment are refused
- **WHEN** a shapes graph has `sh:targetWhere`, `sh:target`, a `sh:ShapeClass` or `sh:entailment`
- **THEN** both readers return an error naming it

#### Scenario: A value with another meaning is refused
- **WHEN** a shape has `sh:closed sh:ByTypes`, a list as `sh:class`, a blank node as `sh:targetNode`, or a `sh:property` value without `sh:path`
- **THEN** both readers return an error

#### Scenario: Annotations and deactivated shapes are read
- **WHEN** a property shape has `sh:name`, `sh:description`, `sh:order`, `sh:group` and `sh:defaultValue`, or has an unknown parameter and `sh:deactivated true`
- **THEN** both readers read it

#### Scenario: The command line exits with 3
- **WHEN** `leanrdf-shacl validate --json` is given shapes with `sh:reifierShape`
- **THEN** the verdict is `input-error`, the exit code is 3 and the reason names the property
