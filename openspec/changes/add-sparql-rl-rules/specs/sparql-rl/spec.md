## Purpose

Rule sets written in SPARQL 1.2 RL, read as domain rules: which rules have a reading as axioms, how they are translated and named, and what is refused, so that a certificate under them proves entailment.

## ADDED Requirements

### Requirement: Certifiable fragment
The reader SHALL accept rule sets of `RULE` with triple patterns and supported filters in the body and triple templates in the head, `DATA` blocks, and `PREFIX`, `BASE` and `VERSION`. Blank nodes in a body SHALL be read as variables of that rule. Rules SHALL satisfy the draft's well-formedness conditions, and every variable of a head or filter SHALL be bound by a pattern before it.

#### Scenario: A recursive rule set is read
- **WHEN** the rules `{ ?x :exposedTo ?v } WHERE { ?x :hasVulnerability ?v }` and `{ ?x :exposedTo ?v } WHERE { ?x :dependsOn ?y . ?y :exposedTo ?v }` are read
- **THEN** the result is two rules, equal to those the N3 reader gives for the same rules

#### Scenario: A body blank node is a variable
- **WHEN** a body has `?x :signed [ :status :Active ]`
- **THEN** the rule has two body patterns that share a variable no other rule uses

#### Scenario: A filter before its variable is refused
- **WHEN** a filter mentions a variable that no earlier pattern binds
- **THEN** reading fails at the filter's position

### Requirement: Supported filters
A `FILTER` SHALL be read when it is a comparison `<`, `<=`, `>` or `>=` between variables and literals, `=` between a variable and a literal that has a value, or a conjunction of these. Any other filter SHALL be refused by name. For every solution an accepted filter SHALL hold exactly when SPARQL's effective boolean value of it is true.

#### Scenario: A numeric threshold
- **WHEN** `FILTER(?s >= 9.0)` is read
- **THEN** the rule has the value comparison `ge`, and it holds for `9.1` and `9` and not for `4.3`, `"9.1"` or an IRI

#### Scenario: Inequality is refused
- **WHEN** a body has `FILTER(?x != ?y)`
- **THEN** reading fails and says that `!=` also compares terms without a value

#### Scenario: Filters agree with the SPARQL evaluator
- **WHEN** each accepted comparison is evaluated on pairs of numbers, strings, booleans, dates, ill-typed literals, IRIs and blank nodes, as a guard and by `leanrdf-sparql`
- **THEN** the two agree on every pair

### Requirement: Unsupported constructs are refused by name
`NOT`, `NOT GROUND`, `WHERE GROUND`, `SET`, `GROUP`, `IMPORTS`, blank nodes or reifier syntax in a head, and a head triple term with variables SHALL be errors with a line, a column and the construct's name. A text outside the SPARQL-RL grammar SHALL be a syntax error, told apart from these. The tools SHALL exit 3.

#### Scenario: Negation is refused
- **WHEN** `leanrdf-check --axioms rules.srl` is given a rule with `NOT { … }`
- **THEN** it exits 3 with the position and says that `NOT` has no reading as an axiom

#### Scenario: A syntax error is told apart
- **WHEN** a rule lacks its `WHERE`
- **THEN** the error is a syntax error, not an unsupported construct

### Requirement: Rule names
A rule SHALL be named by its IRI, or `rule-N` by its position when it has none. A rule with `k > 1` head triples SHALL become `k` rules named `NAME#1` to `NAME#k` with the same body. Each triple of a `DATA` block SHALL become a rule without premises named `data-N`. The checks on names of domain rules SHALL apply.

#### Scenario: Two head triples
- **WHEN** `RULE ex:r { ?x a ex:A . ?x ex:p ?y } WHERE { ?x ex:q ?y }` is read
- **THEN** the rules are `http://example.org/r#1` and `http://example.org/r#2`

#### Scenario: A data triple is an axiom
- **WHEN** a certificate uses a triple of a `DATA` block that the data does not have
- **THEN** it is accepted, and the verdict lists `data-1` among the trusted rules

### Requirement: One digest for both syntaxes
Rule lists that are equal as rules SHALL have the same axioms digest, whichever syntax they were read from, and a certificate accepted under one SHALL be accepted under the other.

#### Scenario: An envelope made with N3 is checked with SPARQL-RL
- **WHEN** Alice's certificate of `examples/domain-rules/` is checked with the same rules and names in an `.srl` file
- **THEN** it is accepted with the digest of the `.n3` file

### Requirement: SPARQL-RL files as axioms
Every tool, MCP tool and wrapper function that takes `axioms` SHALL read a file with the extension `.srl` as SPARQL-RL and any other as before.

#### Scenario: Decide with SPARQL-RL rules
- **WHEN** `leanrdf-decide --axioms rules.srl` decides Alice's and Dave's reads
- **THEN** the verdicts, theorems and evidence are those of `rules.n3`

### Requirement: SPARQL-RL conformance
The W3C SPARQL-RL tests SHALL run at a pinned commit. For an evaluation test in the fragment, the closure under the rules without the base graph SHALL equal the expected inference graph. Every other test SHALL be refused for a construct it uses, or be a negative test that fails.

#### Scenario: No test is misread
- **WHEN** the pinned suite runs
- **THEN** each test passes or is refused by name, and none gives another graph
