## 1. Reader

- [ ] 1.1 `LeanRDF/Parse/Rules/SparqlRL.lean`: tokens and the full grammar, bounded like the N3 reader; verified by the W3C syntax tests, positive and negative
- [ ] 1.2 The fragment, blank nodes as variables, well-formedness, refusals by name, annotated `implements`; verified by the scenarios of *Certifiable fragment* and *Unsupported constructs are refused by name*
- [ ] 1.3 Filters to guards; verified by the agreement test against `leanrdf-sparql`
- [ ] 1.4 Names, split heads, data triples, and a lemma that a rule set is satisfied exactly when its split is; verified by its scenarios and an axiom pin

## 2. Tools

- [ ] 2.1 One rules loader by extension for `check`, `decide`, `policy`, `sparql`, `mcp`; verified by the digest and decide scenarios
- [ ] 2.2 Fuzz target for the reader in `fuzz/`; verified by the fuzz CI job

## 3. Conformance, example, docs

- [ ] 3.1 W3C SPARQL-RL runner at a pinned commit; verified by *No test is misread*
- [ ] 3.2 `examples/domain-rules/rules.srl` with recorded outputs; verified by `scripts/examples.sh domain-rules`
- [ ] 3.3 `site/content/docs/domain-rules.md`, CHANGELOG; tg.md: the constraint "SPARQL 1.2 RL", the decisions with `motivated_by` edges, `sparql-rl` in the `openspec:` frontmatter; `tg check`, `tg ontology check` and `tg trace sparql-rl --gaps` pass
