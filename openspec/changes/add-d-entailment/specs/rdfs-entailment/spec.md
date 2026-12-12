## ADDED Requirements

### Requirement: Value guards
`Guard` SHALL gain `valueIn v d` (the value of `v` is in the value space of `d`), `containsIllTyped ds v` (an ill-typed literal of a datatype in `ds` occurs in `v` at any depth) and `valueCompare op a b` over variables or literals, meaning `DValue.Lt` or equality of their values. `Guard.check_sound` SHALL cover them.

#### Scenario: valueIn accepts integers as decimals
- **WHEN** `valueIn ?l decimal` is checked with `?l ↦ "7"^^xsd:integer` and with `?l ↦ "7"^^xsd:string`
- **THEN** it accepts the first and rejects the second

#### Scenario: containsIllTyped looks inside triple terms
- **WHEN** `containsIllTyped [integer] ?o` is checked with `?o ↦ <<( :a :b "c"^^xsd:integer )>>` and with `?o ↦ <<( :a :b "1"^^xsd:integer )>>`
- **THEN** it accepts the first and rejects the second

#### Scenario: Comparisons use values
- **WHEN** `valueCompare ge ?age "18"^^xsd:integer` is checked with `?age ↦ "18.0"^^xsd:decimal` and with `?age ↦ "17"^^xsd:integer`
- **THEN** it accepts the first and rejects the second

### Requirement: Datatype rules over recognized datatypes
`datatypeRulesOver ds` SHALL give, for each `d ∈ ds`, GrdfD1 for `d` with the guard `valueIn` in subject and object position, and `GrdfD1-decimal-of-integer` when both are in `ds`. `rdfRulesOver ds` SHALL add them to `rdfRules`, and `rdfsRulesOver ds` to `rdfsRules`, with the inside-proposition forms and `d rdf:type rdfs:Datatype` for each `d`. Each set SHALL be proven sound for its `Over` relation.

#### Scenario: An integer literal is typed
- **WHEN** `ex:a ex:age "42"^^xsd:integer .` is saturated under `rdfRulesOver [integer, decimal]`
- **THEN** `"42"^^xsd:integer rdf:type xsd:integer` and `"42"^^xsd:integer rdf:type xsd:decimal` are derived

#### Scenario: Datatype rule sets are sound
- **WHEN** the axioms of `rdfRulesOver_sound` and `rdfsRulesOver_sound` are printed
- **THEN** they are among `propext`, `Classical.choice` and `Quot.sound`

### Requirement: Datatype typing in every position
`rdfsRulesOver ds` SHALL include, for every `ds` including `[]`, GrdfD1 for `xsd:string`, `rdf:langString` and `rdf:dirLangString` in subject position, and for a literal in subject or object position of a triple term typed `rdfs:Proposition`. Each SHALL be proven sound under `RDFSCore`. `rdfsRules`, its rule count and its rules digest SHALL not change, and the statements of `rdfsRules_sound` and `Derives.sound` SHALL not change.

#### Scenario: A literal inside a triple term is typed under RDFS over D₀
- **WHEN** `ex:r rdf:reifies <<( ex:a ex:p "x"@en )>> .` is saturated under `rdfsRulesOver []`
- **THEN** `"x"@en rdf:type rdf:langString` is derived, through `Grdfs14-o` and `GrdfD1-langString-in-o`

#### Scenario: The rdfs rule set and its digest are unchanged
- **WHEN** `rulesDigest rdfsRules` is computed after this change
- **THEN** it equals the digest bound in the envelopes of the recorded `rdfs` certificates, and every one of them is accepted without `--datatypes`
