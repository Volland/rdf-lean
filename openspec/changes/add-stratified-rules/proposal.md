## Why

Real rule sets say "unless": a component is safe to deploy unless it is exposed; a default applies unless a value is given. In SPARQL-RL this is `NOT` and `NOT GROUND`. LeanRDF refuses them, rightly: under open-world entailment the absence of a triple proves nothing, so no theorem `g ∪ R ⊨ q` can come from it.

There is a precise claim to prove instead: `q` is in the *inference graph* that SPARQL-RL defines for this data and these rules. This change adds that judgement, with its own certificate, checker, theorem and verdict wording, so that a closed-world answer is never mistaken for an entailment.

## What Changes

- **A new judgement:** `Infers R g t`, the stratified (perfect) model of rules with negation over a data graph.
- **A new certificate:** for each stratum the claimed set of facts, with derivations showing that nothing is extra and a closure check showing that nothing is missing. An absent fact is then certified absent.
- **Reader:** `NOT`, `NOT GROUND` and `WHERE GROUND` in `.srl` files, with the stratification condition of the draft.
- **Search:** Elpi saturates stratum by stratum, with negation as failure over finished strata only.
- **Tools:** `leanrdf-rules infer` finds; `leanrdf-check --inference` checks, with the verdict `inferred`.

## Capabilities

### New Capabilities

- `stratified-rules`: rules with negation, their inference graph, certificates and tools.

### Modified Capabilities

None. `--axioms` keeps refusing rules with negation.

## Impact

**Depends on:** `add-sparql-rl-rules`. Only the search (task group 4) needs `add-elpi-rule-search`; the semantics, the checker and the reader can land before it.

**Code:** `LeanRDF/Entailment/Stratified.lean`, `LeanRDF/Cert/Stratified.lean` (new, trusted), `LeanRDF/Parse/Rules/SparqlRL.lean`, `check/LeanRDFCheck/`, `elpi/LeanRDFElpi/`, `trust/`.

**tg.md sections touched:** [[decisions#Elpi finds, Lean checks]], [[decisions#Domain rules are trusted axioms]], [[decisions#Absence by countermodel, not by query]], [[changes#add-stratified-rules]].
