## ADDED Requirements

### Requirement: User finders
With `--finder FILE`, the search SHALL first run the user's Elpi program, which may propose rule steps for the query or sets of missing facts. Proposals SHALL be subject to the same checks as the built-in search's, including the predicates allowed by `--abduce`. When no proposal is accepted, the built-in search SHALL run and decide the verdict.

#### Scenario: A finder's proof is accepted
- **WHEN** a finder proposes the steps for Alice's read
- **THEN** the certificate passes `checkQuery` and the output names the finder

#### Scenario: A wrong finder changes nothing
- **WHEN** a finder proposes a step no rule allows
- **THEN** the proposal is reported as rejected, and the verdict is that of the search without a finder

### Requirement: Finders are confined
A finder SHALL have no access to files, processes, the network or the environment, and SHALL be stopped at a step budget and at a wall-clock limit. A finder that does not load SHALL be an input error.

#### Scenario: A finder that does not end
- **WHEN** a finder loops
- **THEN** it is stopped at the budget, the output says so, and the built-in search decides the verdict

#### Scenario: A finder reaches for a file
- **WHEN** a finder accumulates a file that is not an embedded library or calls a predicate for reading files
- **THEN** the command exits 3 and the file is not read

## MODIFIED Requirements

### Requirement: Rule search command line
`leanrdf-rules prove --data D --query Q --axioms R [--regime S] [--search demand|saturate] [--cert OUT] [--abduce IRI]… [--missing-dir DIR] [--finder FILE] [--timeout SECONDS] [--json]` SHALL exit 0 with an accepted certificate, 1 when not derived, 2 when a certificate was rejected or the search failed, and 3 on an input error, in the verdict vocabulary of `leanrdf-check`.

#### Scenario: Prove and check elsewhere
- **WHEN** `leanrdf-rules prove … --cert out.json` exits 0
- **THEN** `leanrdf-check --axioms` on `out.json` exits 0 with the theorem the first command named

#### Scenario: JSON for a refusal
- **WHEN** Dave's read is searched with `--abduce` and `--json`
- **THEN** the verdict is `not-derived`, and `missing` has each set's triples, comparisons and certificate
