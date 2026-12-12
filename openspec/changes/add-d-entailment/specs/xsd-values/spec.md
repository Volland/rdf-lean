## ADDED Requirements

### Requirement: Recognized datatypes and their values
`Xsd.DType` SHALL enumerate `string`, `integer`, `decimal`, `boolean` and `dateTime`, each with its IRI. `Literal.dvalue? : Literal → Option DValue` SHALL give the value of a literal of these datatypes by `Literal.value?`, as `str`, `num` (a `Rat`, shared by integers and decimals), `bool` or `dateTime`, and `none` otherwise. `DValue.InSpace v d` SHALL hold when some lexical form of `d` maps to `v`.

#### Scenario: Integers and decimals share values
- **WHEN** `"1"^^xsd:integer`, `"01"^^xsd:integer` and `"1.0"^^xsd:decimal` are mapped by `dvalue?`
- **THEN** all three give `num 1`, and `num 1` is in the value spaces of `integer` and `decimal`

#### Scenario: Unrecognized and ill-typed literals have no value
- **WHEN** `"1"^^xsd:int`, `"1.5E0"^^xsd:double`, `"c"^^xsd:integer` and `"x"@en` are mapped by `dvalue?`
- **THEN** each gives `none`

#### Scenario: A non-integer is not in the integer space
- **WHEN** `InSpace (num (3/2)) integer` and `InSpace (num (3/2)) decimal` are decided
- **THEN** the first is false and the second true

### Requirement: Canonical literals of values
`Literal.vcanon ds l` SHALL be the canonical literal of the value of `l` when the datatype of `l` is in `ds` and `l` is well-typed, and `l` otherwise. `Literal.dvalue?_vcanon` and `Literal.vcanon_eq_iff` SHALL prove that `vcanon` keeps the value and identifies exactly the literals with equal values. `DateTime.parse_canonical` SHALL prove the `dateTime` round trip.

#### Scenario: Non-canonical forms are normalized
- **WHEN** `vcanon [integer, decimal]` is applied to `"042"^^xsd:integer`, `"1.0"^^xsd:decimal` and `"2026-01-01T24:00:00Z"^^xsd:dateTime`
- **THEN** it gives `"42"^^xsd:integer`, `"1"^^xsd:integer` and the third literal unchanged, since `dateTime` is not in `ds`

#### Scenario: Equal values give equal canonical literals
- **WHEN** `vcanon [dateTime]` is applied to `"2026-01-01T24:00:00Z"^^xsd:dateTime` and `"2026-01-02T00:00:00Z"^^xsd:dateTime`
- **THEN** both give the same literal

#### Scenario: Round-trip theorems are axiom-clean
- **WHEN** the axioms of `Literal.dvalue?_vcanon`, `Literal.vcanon_eq_iff` and `DateTime.parse_canonical` are printed
- **THEN** they are among `propext`, `Classical.choice` and `Quot.sound`

### Requirement: Semantic value order
`DValue.Lt` SHALL order values within a kind: numbers as `Rat`, booleans with `false < true`, strings by code point, and `dateTime` values on the UTC timeline when their order is determinate. `DValue.compare?` SHALL decide it, and `DValue.compare?_spec` SHALL prove agreement, returning `none` for incomparable pairs.

#### Scenario: Numbers compare across integer and decimal
- **WHEN** `num 2` from `"2"^^xsd:integer` is compared with `num (3/2)` from `"1.5"^^xsd:decimal`
- **THEN** `compare?` gives `gt` and `DValue.Lt (num (3/2)) (num 2)` holds

#### Scenario: Indeterminate dateTime pairs are incomparable
- **WHEN** the values of `"2026-01-01T10:00:00"` and `"2026-01-01T10:00:00Z"` are compared
- **THEN** `compare?` gives `none`, and neither is `Lt` the other
