## Purpose

Logic programming search for domain rules: Elpi derives only what a query needs under a regime and the user's rules, and says which facts are missing when the query is not derived. It is untrusted; every answer is a certificate the verified checker accepts.

## ADDED Requirements

### Requirement: Domain rules in Elpi
The Elpi search SHALL run under the rules of a regime (simple, rdf, rdfs, owl or el) followed by the domain rules, with clauses generated from the same rule list the checker uses. It SHALL refuse the domain rules the other tools refuse.

#### Scenario: A domain rule fires in Elpi
- **WHEN** Alice's read is searched under `rdfs` with `examples/domain-rules/rules.n3`
- **THEN** the certificate has a node with the rule `nda-holder`, and `leanrdf-check --axioms` accepts it

#### Scenario: Comparisons fire in Elpi
- **WHEN** a rule requires `?age math:notLessThan 60`
- **THEN** it fires for `60` and `75` and not for `59` or `"75"`

### Requirement: Goal-directed search
For a query, the search SHALL derive only facts that match a demand reached from the query through the rules, and SHALL terminate on recursive rules and cyclic data. It SHALL find a certificate whenever saturation of the same rules finds one within the same step budget, or report that the budget ended the search.

#### Scenario: Other individuals are not derived
- **WHEN** one contractor's read is searched among 1,000 contractors
- **THEN** no fact about another contractor is derived

#### Scenario: Recursive rules terminate
- **WHEN** `ex:exposedTo` is propagated by a recursive rule over a cyclic `ex:dependsOn` graph, and the query holds, and again when it does not
- **THEN** both searches end, with a certificate and with `not-derived`

#### Scenario: Answers agree with saturation
- **WHEN** the queries of the bridge's test corpus and of randomly generated rule sets are searched both ways
- **THEN** both find a certificate or both do not

### Requirement: Certificates cite only declared rules
A certificate from goal-directed search SHALL have only facts of the data and nodes named by a rule of the regime or a domain rule. Nothing SHALL be reported as proven unless `checkQuery` accepted the certificate under those rules.

#### Scenario: Demand facts do not appear
- **WHEN** a certificate from goal-directed search is read
- **THEN** each node is `fact` or a rule of the regime or the axioms file, and the envelope lists the axioms

#### Scenario: A wrong search is caught
- **WHEN** the search returns a certificate with a premise removed
- **THEN** the command exits 2 and reports nothing as proven

### Requirement: Missing facts
For a query that is not derived, given predicates to abduce, the search SHALL return sets of triples with those predicates such that the query is derivable from the data with each set, none containing another set of the result, smallest first, up to given limits. Each SHALL be returned only with a certificate that `checkQuery` accepts for the data with the set. The output SHALL say when a limit cut the search.

#### Scenario: What Dave needs
- **WHEN** Dave, a contractor whose NDA has expired, is refused `ex:spec42` and `ex:signed` and `ex:status` may be abduced
- **THEN** one set is that his NDA has the status `ex:Active`, and another is that he signed some `_:n` with the status `ex:Active`

#### Scenario: Only named predicates are suggested
- **WHEN** only `ex:status` may be abduced
- **THEN** no set has a triple with `ex:signed`, `ex:mayRead` or `rdf:type`

#### Scenario: Nothing would help
- **WHEN** no facts over the named predicates make the query derivable
- **THEN** the list is empty, and the output does not call the query false

### Requirement: Missing facts are not a proof
A result with missing facts SHALL have the verdict `not-derived` and exit code 1. The envelope of its certificates SHALL carry the digest of the data with the missing facts, so that checking one against the data alone fails.

#### Scenario: A conditional certificate is not accepted for the data
- **WHEN** `leanrdf-check` is given the data, the query and the certificate of a missing set
- **THEN** it exits 2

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

### Requirement: Rule search command line
`leanrdf-rules prove --data D --query Q --axioms R [--regime S] [--search demand|saturate] [--cert OUT] [--abduce IRI]… [--missing-dir DIR] [--finder FILE] [--timeout SECONDS] [--json]` SHALL exit 0 with an accepted certificate, 1 when not derived, 2 when a certificate was rejected or the search failed, and 3 on an input error, in the verdict vocabulary of `leanrdf-check`.

#### Scenario: Prove and check elsewhere
- **WHEN** `leanrdf-rules prove … --cert out.json` exits 0
- **THEN** `leanrdf-check --axioms` on `out.json` exits 0 with the theorem the first command named

#### Scenario: JSON for a refusal
- **WHEN** Dave's read is searched with `--abduce` and `--json`
- **THEN** the verdict is `not-derived`, and `missing` has each set's triples, comparisons and certificate
