## ADDED Requirements

### Requirement: Recognized datatypes option
`leanrdf-check --datatypes LIST` SHALL take a comma-separated list of `xsd:string`, `xsd:integer`, `xsd:decimal`, `xsd:boolean` and `xsd:dateTime`, check a certificate with `checkQueryOver`, a clash certificate with `dClashRulesOver`, and a countermodel with `checkCountermodelOver`, over that list. The verdict SHALL name the `Over` theorem and list the datatypes; with `--json`, in `theorem` and `datatypes`. Other names SHALL exit 3.

#### Scenario: A value certificate is proven over its datatypes
- **WHEN** `leanrdf-check --rules simple --datatypes xsd:integer` checks the `opaque-literal` data, query and certificate
- **THEN** it prints `Verdict: PROVEN`, names `checkQueryOver_sound_d` and `xsd:integer`, and exits 0

#### Scenario: Without the option nothing changes
- **WHEN** the certificate corpus of `Certificate corpus` is checked without `--datatypes`
- **THEN** every verdict and exit code is the same as before this change

#### Scenario: An unknown datatype is an input error
- **WHEN** `--datatypes xsd:double` is given
- **THEN** `leanrdf-check` exits 3 and names the datatype
