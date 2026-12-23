## 1. Semantics

- [ ] 1.1 `Stratified.lean`: rules with negated groups, `Infers`, agreement with `Derives` without negation, annotated `implements`; verified by the scenarios of *Inference graph*
- [ ] 1.2 `MayMatch`, the stratification condition, `infers_strata_indep`; verified by an axiom pin

## 2. Checker

- [ ] 2.1 The certificate format, derivation check and closure check with a budget; verified by the three tampering scenarios
- [ ] 2.2 `stratum_exact`, `checkInference_sound`; verified by axiom pins and `trust/theorems.json`
- [ ] 2.3 `leanrdf-check --inference`, the envelope regime, the verdict `inferred`; the refusals in `check`, `gate` and `policy`; verified by *Closed-world verdicts are not entailments*

## 3. Reader and search

- [ ] 3.1 `NOT`, `NOT GROUND`, `WHERE GROUND` in the reader; verified by the scenarios of *Negation in SPARQL-RL files*
- [ ] 3.2 Elpi saturation by strata, the negation goal, certificates limited to the predicates negation reads; verified by *Three strata*
- [ ] 3.3 `leanrdf-rules infer`; verified by its exit codes

## 4. Conformance, example, docs

- [ ] 4.1 The W3C evaluation and stratification tests; verified by the runner of `sparql-rl`
- [ ] 4.2 `examples/stratified-rules/`: safe to deploy unless exposed; verified by `scripts/examples.sh`
- [ ] 4.3 Docs page, CHANGELOG; tg.md: a concept for the inference graph, the decisions with `motivated_by` edges, `stratified-rules` in the `openspec:` frontmatter; `tg check`, `tg ontology check` and `tg trace stratified-rules --gaps` pass
