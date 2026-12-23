## 1. Domain rules in Elpi

- [ ] 1.1 Regime rules followed by domain rules in `program`, with the names checked, annotated `implements`; verified by the scenarios of *Domain rules in Elpi*
- [ ] 1.2 `leanrdf-rules prove` with `--search saturate`; verified by *Prove and check elsewhere*

## 2. Goal-directed search

- [ ] 2.1 `Demand.lean`: binding patterns, demand rules, premise order, the fall-back; verified by `#guard` cases on the NDA rules, rdfs7 and rdfs9
- [ ] 2.2 `rdf.demand` facts in the driver and read-back without them; verified by *Demand facts do not appear*
- [ ] 2.3 Agreement with saturation on the corpus and on random rule sets; verified by a test that runs in CI within a minute
- [ ] 2.4 Benchmark both searches in `scripts/bench/`; verified by a recorded table

## 3. Missing facts

- [ ] 3.1 `Abduce.lean` and its Elpi program: abducible predicates, comparisons as constraints, depth and count limits, minimality; verified by the scenarios of *Missing facts*
- [ ] 3.2 A certificate and an envelope for every set; verified by *A conditional certificate is not accepted for the data*

## 4. User finders

- [ ] 4.1 `Finder.lean`: load through the pure API, the `finder.*` signatures, steps to certificate, the fall-back; verified by the scenarios of *User finders* and *Finders are confined*
- [ ] 4.2 The child process, fuel and the wall-clock limit; verified by *A finder that does not end*
- [ ] 4.3 A test that pins the names of the builtins a finder can call, so that a lean-elpi upgrade that adds one fails until it is reviewed

## 5. Example and docs

- [ ] 5.1 `examples/domain-rules/`: "what Dave needs", recorded in the job that has Elpi; verified by `scripts/examples.sh`
- [ ] 5.2 `site/content/docs/domain-rules.md` and `cli.md`, CHANGELOG; tg.md: the decisions with `motivated_by` edges and simplifications (search completeness is tested, not proven), `rule-search` in the `openspec:` frontmatter; `tg check`, `tg ontology check` and `tg trace rule-search --gaps` pass
