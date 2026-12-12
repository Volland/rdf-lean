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
`rdfsRules` SHALL include GrdfD1 for `xsd:string`, `rdf:langString` and `rdf:dirLangString` in subject position, and for a literal in subject or object position of a triple term typed `rdfs:Proposition`. Each SHALL be proven sound under `RDFSCore`, and the statements of `rdfsRules_sound` and `Derives.sound` SHALL not change.

#### Scenario: A literal inside a triple term is typed under RDFS
- **WHEN** `ex:r rdf:reifies <<( ex:a ex:p "x"@en )>> .` is saturated under `rdfsRules`
- **THEN** `"x"@en rdf:type rdf:langString` is derived, through `Grdfs14-o` and `GrdfD1-langString-in-o`

#### Scenario: Existing certificates are still accepted
- **WHEN** every certificate recorded before this change is checked under `rdfsRules`
- **THEN** each is accepted

## MODIFIED Requirements

### Requirement: RDFS rule set
`rdfsRules` SHALL be `rdfsBasicRules ++ rdfsExtraRules ++ axiomRules`: `rdfsBasicRules` are rdfs2, 3, 5, 7, 9 and 11; `rdfsExtraRules` are rdfD2, rdfs4a, 4b, 6, 8, 10, 12, 13, GrdfD1 for the three base datatypes in subject and object position and inside propositions, the three `rdf:_n` axioms for predicates, and the proposition rules; `axiomRules` has one rule per RDF and RDFS axiom without `rdf:_n` and per rdfs1 triple for D. `rdfsRules_sound` SHALL prove every rule sound.

#### Scenario: The six proven rules
- **WHEN** the names of `rdfsBasicRules` are listed
- **THEN** they are `rdfs2`, `rdfs3`, `rdfs5`, `rdfs7`, `rdfs9`, `rdfs11` in that order

#### Scenario: The full rule set
- **WHEN** the rule lists are inspected
- **THEN** the extra rules have the names above in order, there are 53 axiom rules, and the total, 80 plus the new GrdfD1 variants, is pinned in the test

#### Scenario: New rules check and derive
- **WHEN** a certificate using rdfD2, rdfs4a, rdfs4b, GrdfD1-string, an axiom, the container type axiom, rdfs12 and rdfs7 is checked
- **THEN** all ten nodes are accepted and `Derives rdfsRules g (ex:seq rdfs:member ex:a)` is obtained

#### Scenario: RDF 1.2 axioms are rules
- **WHEN** `axiomRules` is inspected
- **THEN** it contains the axioms `rdf:reifies rdf:type rdf:Property`, `rdf:reifies rdfs:domain rdfs:Resource`, `rdf:reifies rdfs:range rdfs:Proposition`, `rdfs:Proposition rdfs:subClassOf rdfs:Resource` and `rdf:dirLangString rdf:type rdfs:Datatype`
