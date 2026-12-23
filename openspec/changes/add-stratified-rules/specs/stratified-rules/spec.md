## Purpose

Rules with stratified negation over a data graph, as SPARQL 1.2 RL defines them: a closed-world judgement separate from entailment, certificates that show what the rules derive and that nothing else is derived where a rule asks for absence, and tools that never call such an answer proven.

## ADDED Requirements

### Requirement: Stratified inference
`Infers R g t` SHALL hold when `t` is in the last stratum's model of a stratified rule set `R` over the data `g`: each stratum's model is the least set that contains the one below and is closed under the stratum's rules, with negated patterns read in the model below and `GROUND` patterns in `g`. It SHALL not depend on which valid stratification is chosen.

#### Scenario: Safe unless exposed
- **WHEN** `:app` and `:logger` are components, `:app` is critically exposed, and a rule gives `:safeToDeploy` to components that are `NOT` critically exposed
- **THEN** `:logger :status :safeToDeploy` is inferred and `:app :status :safeToDeploy` is not

#### Scenario: Positive rules agree with derivation
- **WHEN** `R` has no negation
- **THEN** `Infers R g t` holds exactly when `Derives R g t` does

#### Scenario: Adding data withdraws an inference
- **WHEN** `:logger :status :criticallyExposed` is added to the data
- **THEN** `:logger :status :safeToDeploy` is no longer inferred

### Requirement: Negation in SPARQL-RL files
For inference, the SPARQL-RL reader SHALL accept `NOT`, `NOT GROUND` and `WHERE GROUND` with triple patterns and supported filters inside. A variable that occurs only inside a negation SHALL be local to it. A rule set without a stratification SHALL be refused with the rules of a cycle through negation. As `--axioms` these constructs SHALL stay refused.

#### Scenario: A default value
- **WHEN** a rule gives `:tier :Standard` to accounts with `NOT GROUND { ?x :tier ?t }`
- **THEN** it fires for an account without a tier in the data and does not depend on itself

#### Scenario: A cycle through negation is refused
- **WHEN** `:p` is derived from `NOT :q` and `:q` from `NOT :p`
- **THEN** reading fails and names both rules

### Requirement: Inference certificates
A certificate SHALL give a stratum for each rule, the facts of each stratum that a negated pattern may read, and a derivation for each fact and for the query. The checker SHALL accept it only when the strata satisfy the stratification condition, every derivation step is a rule instance whose filters hold and whose negated patterns have no match, and the facts of each such stratum are closed under its rules.

#### Scenario: An omitted fact is caught
- **WHEN** the certificate for `:app :status :safeToDeploy` leaves `:app :status :criticallyExposed` out of its stratum
- **THEN** it is rejected, naming the rule instance whose head is missing

#### Scenario: An invented fact is caught
- **WHEN** a stratum lists a fact without a derivation
- **THEN** the certificate is rejected

#### Scenario: A wrong stratum is caught
- **WHEN** a rule has the same stratum as a rule it negates
- **THEN** the certificate is rejected

### Requirement: Omitted predicates are computed by the checker
The facts of a stratum MAY be limited to those a negated pattern depends on. The checker SHALL compute from the rules which facts these are, and SHALL not read it from the certificate. A pattern with a variable predicate SHALL depend on every fact.

#### Scenario: A certificate that omits a predicate is caught
- **WHEN** a certificate leaves out all facts of a predicate that a negated pattern reads through another rule, and says so
- **THEN** it is rejected, naming the predicate

#### Scenario: An unrelated predicate may be left out
- **WHEN** no negated pattern depends on `:label`, and the certificate has no fact with `:label`
- **THEN** it is accepted

### Requirement: Inference soundness
`checkInference_sound` SHALL prove that an accepted certificate gives `Infers R g t` for every query triple, and `stratum_exact` that each checked stratum is exactly the model of that stratum, for the triples negated patterns may read. Both SHALL use only Lean's standard axioms.

#### Scenario: Inference theorems are axiom-clean
- **WHEN** the axioms of `checkInference_sound`, `stratum_exact` and `infers_strata_indep` are printed
- **THEN** they are among `propext`, `Classical.choice` and `Quot.sound`

### Requirement: Closed-world verdicts are not entailments
An accepted inference certificate SHALL give the verdict `inferred` with `"semantics": "closed-world"`, never `proven`. Its envelope SHALL be rejected by the entailment checks, and an entailment envelope by the inference check. `leanrdf-policy` and `leanrdf-gate` SHALL not accept it as evidence.

#### Scenario: An inference is not a proof of entailment
- **WHEN** an inference certificate is given to `leanrdf-check` without `--inference`
- **THEN** it exits 2 and says that the certificate is closed-world

#### Scenario: The gate refuses closed-world evidence
- **WHEN** a delta marks a triple as derived with an inference certificate
- **THEN** the gate rejects it

### Requirement: Stratified search in Elpi
The Elpi search SHALL saturate the rules one stratum at a time and evaluate a negated pattern only over finished strata. `leanrdf-rules infer --data D --rules R.srl --query Q --cert OUT` SHALL exit 0 only when the checker accepted the certificate, 1 when the query is not in the inference graph, 2 when the certificate was rejected or the search failed, and 3 on an input error.

#### Scenario: Three strata
- **WHEN** exposure is recursive, critical exposure filters it, and safety negates that
- **THEN** the search finds a certificate for each component's status, and `leanrdf-check --inference` accepts it

#### Scenario: Absence from the inference graph
- **WHEN** the query is `:app :status :safeToDeploy`
- **THEN** the command exits 1, and its message does not call the triple false

### Requirement: Stratified conformance
The W3C SPARQL-RL evaluation and stratification tests whose rules use only supported constructs SHALL pass at the pinned commit: the triples `Infers` holds for, without those of the data, equal the expected inference graph, and unstratified rule sets are refused.

#### Scenario: The stratification tests pass
- **WHEN** the pinned stratification tests with supported constructs run
- **THEN** each is accepted or refused as its manifest says
