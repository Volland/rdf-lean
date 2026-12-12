## 1. Values

- [ ] 1.1 New `LeanRDF/Xsd/Recognized.lean`: `DType` with `DType.iri`, `DValue`, `Literal.dvalue?`, `DValue.InSpace` with a decision procedure; annotate `Literal.dvalue?` with `@tg: implements:: [[openspec:xsd-values#Recognized datatypes and their values]]`
- [ ] 1.2 `LeanRDF/Xsd/Lexical.lean`: prove that every decimal `parseDecimal` returns has a finite expansion, so `canonicalDecimal?` is `some` on it
- [ ] 1.3 `LeanRDF/Xsd/DateTime.lean`: `DateTime.parse_canonical`, including the `24:00:00` case; if it does not close, drop `dateTime` from `DType` and record it under task 6.4
- [ ] 1.4 `LeanRDF/Xsd/Recognized.lean`: `Literal.vcanon`, `Literal.dvalue?_vcanon`, `Literal.vcanon_eq_iff`; annotate `vcanon` with `@tg: implements:: [[openspec:xsd-values#Canonical literals of values]]`
- [ ] 1.5 `LeanRDF/Xsd/Compare.lean`: `DValue.Lt`, `DValue.compare?`, `DateTime.compare?_spec`, `DValue.compare?_spec`; annotate `DValue.compare?` with `@tg: implements:: [[openspec:xsd-values#Semantic value order]]`

## 2. Semantics

- [ ] 2.1 New `LeanRDF/Semantics/Xsd.lean`: `XsdInterp ds` with `IL_xsd_none`, `IL_xsd_some`, `IL_xsd_eq`; annotate with `@tg: implements:: [[openspec:rdf-semantics#XSD interpretations]]`
- [ ] 2.2 `XsdRDFConditions`, `XsdRDFSConditions`, `XsdInterp.IsRDF`, `XsdInterp.IsRDFS`, and the core predicate `XsdCore ds` on `SimpleInterp` with `IsRDF.toCore` and `IsRDFS.toCore`; annotate with `@tg: implements:: [[openspec:rdf-semantics#XSD semantic conditions]]`
- [ ] 2.3 `Graph.DEntailsOver`, `RDFEntailsOver`, `RDFSEntailsOver`; `DEntails.over`, `RDFEntails.over`, `RDFSEntails.over`, the three `.mono` lemmas and `RDFEntailsOver.toRDFS`; annotate with `@tg: implements:: [[openspec:rdf-semantics#Entailment over recognized datatypes]]`
- [ ] 2.4 `Literal`- and `Term`-level `vnorm`, `Graph.vnorm`, `XsdInterp.satisfies_vnorm`; annotate with `@tg: implements:: [[openspec:rdf-semantics#Value normalization]]`
- [ ] 2.5 `Tests/Semantics/SmallModel.lean`: a parameter `ds` that interprets well-typed literals of `ds` as their `vcanon`; check that `ds = []` is definitionally today's model and that `owl/OwlTests/Model.lean` builds unchanged
- [ ] 2.6 New `Tests/Semantics/XsdModel.lean`: the RDFS `XsdInterp` over five datatypes, the satisfied graph and the non-entailment, kernel proofs without `native_decide`; annotate the model with `@tg: implements:: [[openspec:rdf-semantics#XSD semantics is not vacuous]]`

## 3. Rules, guards and checking

- [ ] 3.1 `LeanRDF/Entailment/Rule.lean`: `Guard.valueIn`, `Guard.containsIllTyped`, `Guard.valueCompare`, `CmpOp`, `GArg`; extend `Guard.Holds`, `Guard.check`, `Guard.check_sound`; annotate with `@tg: implements:: [[openspec:rdfs-entailment#Value guards]]`
- [ ] 3.2 `LeanRDF/Entailment/Rules.lean`: `datatypeRulesOver`, `propositionDatatypeRulesOver`, `GrdfD1-decimal-of-integer`, datatype axioms, `rdfRulesOver`, `rdfsRulesOver`; `LeanRDF/Entailment/Soundness.lean`: `rdfRulesOver_sound`, `rdfsRulesOver_sound` over `XsdCore ds`; annotate with `@tg: implements:: [[openspec:rdfs-entailment#Datatype rules over recognized datatypes]]`
- [ ] 3.3 `baseDatatypePositionRules`: GrdfD1 for the three base datatypes in subject position and inside propositions, sound under `RDFSCore`, included in `rdfsRulesOver ds` for every `ds`; annotate with `@tg: implements:: [[openspec:rdfs-entailment#Datatype typing in every position]]`; leave `rdfsRules` and its rule-count pin unchanged, and pin `rulesDigest rdfsRules` to the digest of the recorded `rdfs` envelopes
- [ ] 3.4 `LeanRDF/Cert/Check.lean`: `checkQueryOver`, `checkQueryOver_sound`, `checkQueryOver_sound_rdf`, `checkQueryOver_sound_d`; annotate with `@tg: implements:: [[openspec:certificates#Checking modulo values]]`
- [ ] 3.5 `LeanRDF/Entailment/Clash.lean`: `d-clash-s`, `d-clash-p`, `d-clash-o`, `dClashRulesOver`, soundness under `XsdCore ds` by induction on `denote`; `LeanRDF/Cert/Clash.lean`: `checkClash_sound_over_d`, `_rdf`, `_rdfs`; annotate with `@tg: implements:: [[openspec:inconsistency#Ill-typed literal clashes]]`
- [ ] 3.6 `elpi/LeanRDFElpi/Codegen.lean`: generate the new rules; the bridge precomputes `valueIn` and comparison facts from the input's literals, and saturates `g.vnorm ds`

## 4. Countermodels

- [ ] 4.1 `LeanRDF/Model/Presentation.lean`: the kinds `integer`, `decimal`, `boolean`, `dateTime`; `kindOfLit` from `dvalue?`; `litNormal` false on non-canonical literals of the new kinds; update the doc comment for `countermodels#Model presentations`
- [ ] 4.2 `LeanRDF/Model/Interp.lean`: `Presentation.dinterpOver ds`, with the three `IL_xsd_*` fields proven; `LeanRDF/Model/Index.lean`: the indexed forms and their `_eq` lemmas
- [ ] 4.3 `LeanRDF/Model/Lift.lean`: the class condition for each `d ∈ ds` and `rdfs:Datatype`, with lifting lemmas; `LeanRDF/Model/Check.lean`: `checkCountermodelOver`, `checkCountermodelOver_sound_simple`, `_rdf`, `_rdfs`, `checkCountermodelOver_consistent`; annotate with `@tg: implements:: [[openspec:countermodels#Countermodels over recognized datatypes]]`
- [ ] 4.4 `LeanRDF/Model/Canonical.lean`: one sort per literal of the query; `LeanRDF/Model/Json.lean`: the new kind names and an optional `datatypes` field
- [ ] 4.5 Regenerate the recorded countermodels and check that each is still accepted by `checkCountermodel`

## 5. Suite, command line and tests

- [ ] 5.1 `elpi/BridgeTests/Rdf12Semantics.lean`: read `ds` from the sixth column of `index.txt`; run positive tests through `checkQueryOver`, `false` results through clash certificates over `ds`; update `expected-not-run.txt` to the seven `json-*` tests; annotate the runner for `rdf-semantics#RDF 1.2 semantics conformance` (keep the existing annotations)
- [ ] 5.2 `elpi/BridgeTests/Countermodel.lean`: negative tests over `ds`; annotate for `countermodels#Negative entailment conformance`
- [ ] 5.3 `check/`: `--datatypes`, the verdict fields `theorem` and `datatypes`, exit 3 on unknown names; `datatypesNote` names `ds`; annotate the option parser with `@tg: implements:: [[openspec:certificate-check#Recognized datatypes option]]`
- [ ] 5.4 `Tests/Xsd/Values.lean`: one test per scenario of the three `xsd-values` requirements, each with `@tg: verifies:: [[openspec:xsd-values#<Requirement>#<Scenario>]]` directly above it
- [ ] 5.5 `Tests/Semantics/XsdModel.lean` and `Tests/Semantics/Basics.lean`: one test per scenario of the five added `rdf-semantics` requirements, each with its `@tg: verifies::` annotation
- [ ] 5.6 `Tests/Entailment/`: one test per scenario of `Value guards`, `Datatype rules over recognized datatypes`, and `Datatype typing in every position`, each with its `@tg: verifies::` annotation
- [ ] 5.7 `Tests/Cert/`: one test per scenario of `Checking modulo values` and `Ill-typed literal clashes`, each with its `@tg: verifies::` annotation
- [ ] 5.8 `Tests/Model/Countermodels.lean`: one test per scenario of `Countermodels over recognized datatypes` and the new scenario of `Model presentations`; the bridge runners carry the new scenarios of `RDF 1.2 semantics conformance` and `Negative entailment conformance`; each with its `@tg: verifies::` annotation
- [ ] 5.9 `check/` tests: one per scenario of `Recognized datatypes option`, each with its `@tg: verifies::` annotation
- [ ] 5.10 `Tests/Core/Axioms.lean`: pin the axioms of `Literal.dvalue?_vcanon`, `Literal.vcanon_eq_iff`, `DateTime.parse_canonical`, `DValue.compare?_spec`, `XsdInterp.satisfies_vnorm`, `RDFSEntails.over`, `rdfRulesOver_sound`, `rdfsRulesOver_sound`, the three `checkQueryOver_sound*`, the three `checkClash_sound_over_*`, the three `checkCountermodelOver_sound_*` and `checkCountermodelOver_consistent`
- [ ] 5.11 Check that every certificate and countermodel recorded before this change gets the same verdict without `--datatypes`

## 6. Docs and tg.md

- [ ] 6.1 `site/content/docs/entailment.md`, `countermodels.md`, `cli.md`: recognized datatypes, `Over` theorems, `--datatypes`, and what REFUTED means over `ds`
- [ ] 6.2 Record in `tg.md/decisions.md` the decisions of `design.md`: *rdfsRules stays frozen* (`- motivated_by:: [[decisions#Rules digest from a canonical rendering]]`), *Recognized datatypes as a parameter of a separate interpretation* (`- motivated_by:: [[constraints#RDF 1.2 RDF interpretations]] {weight: primary}`, `- amends:: [[decisions#Three recognized datatypes with abstract values]]`), *Value equality as a relation on literals* (`- motivated_by:: [[constraints#XSD datatypes]]`), *Canonical literals as values* (`- motivated_by:: [[decisions#Exact XSD values with proven canonical forms]]`), *Checking modulo values by normalizing the graphs* (`- motivated_by:: [[decisions#Horn rules matched by the checker]]`), *Ill-typed literals clash at any depth* (`- motivated_by:: [[constraints#Ill-typed literals have no denotation]]`), *Comparison guards over exact values* (`- motivated_by:: [[constraints#cmp_term orders only numbers and strings]]`) and *rdf:JSON stays unrecognized* (`- motivated_by:: [[decisions#Axiom-clean library]]`), each with an `introduced_by` edge to the section `add-d-entailment` that task 6.5 adds to `tg.md/changes.md`
- [ ] 6.3 Amend [[decisions#REFUTED is relative to the recognized datatypes]] (a REFUTED verdict names `ds`; it also refutes over D₀) and [[decisions#Exact XSD values with proven canonical forms]] (values now used by the semantics); add `- constrains::` edges with `{strength: must}` from [[constraints#RDF 1.2 RDF interpretations]], [[constraints#XSD datatypes]], [[constraints#Ill-typed literals have no denotation]], [[constraints#RDF 1.2 entailment patterns]] and [[constraints#RDF 1.2 semantics test suite]] to the requirements listed under Constraints in `design.md`
- [ ] 6.4 Narrow [[simplifications#Three recognized datatypes with abstract values]] to the base relations and the datatypes still not recognized (`rdf:JSON`, `xsd:double`, `xsd:float`, derived integer types, other XSD types), and [[simplifications#Datatype rules see asserted positions only]] to the default `rdf` and `rdfs` regimes (the `Over` rule lists type literals in every position under RDFS); keep `deviates_from::` and `explained_by::` edges pointing at the new decisions
- [ ] 6.5 Add `add-d-entailment` to `tg.md/changes.md`; add `xsd-values`, `rdfs-entailment`, `certificates`, `certificate-check` to the `openspec:` frontmatter of `tg.md/decisions.md` if missing
- [ ] 6.6 Run `tg check`, `tg ontology check`, and `tg trace xsd-values --gaps`, `tg trace rdf-semantics --gaps`, `tg trace rdfs-entailment --gaps`, `tg trace certificates --gaps`, `tg trace inconsistency --gaps`, `tg trace countermodels --gaps` and `tg trace certificate-check --gaps`, and close every gap
