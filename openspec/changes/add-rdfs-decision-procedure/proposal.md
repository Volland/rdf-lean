## Why

LeanRDF proves entailment with certificates and non-entailment with countermodels. Both come from untrusted search in Elpi, and when the search fails the answer is UNKNOWN. Nothing proves that the search *could* have succeeded. An agent cannot tell an UNKNOWN that means "too hard" from one that means "the tools have a gap". [[decisions#Demo never claims non-entailment]] exists because completeness is not proven.

For simple, RDF and RDFS entailment the gap can be closed on a stated fragment. The closure of a graph under the rules is finite. When the query has no instance in it, the canonical presentation of the closure ([[decisions#Canonical presentation from the closure]]) is the natural countermodel. [[decisions#Small-model family for vacuity]] noted that proving such a model correct "would amount to a completeness proof". This change makes that proof, for the inputs where it holds, and says exactly which inputs those are.

The simplifications that lose completeness are kept, not hidden. Container axioms are added only for `rdf:_n` used as predicates. GrdfD1 types only asserted objects. All triple terms share one sort. The calculus has no witness for the infinitely many literal values and `rdf:_n` that every interpretation has. Each of them becomes a condition of the fragment. Outside the fragment the procedure still runs, and an UNKNOWN names the condition that failed.

## What Changes

- New Lake package `decide/` (`leanrdf-decide`). It requires `leanrdf` and `leanrdf-check`, and has no Elpi.
- `LeanRDFDecide.Saturate`: saturation in Lean under a rule list. Rounds match rule bodies with the proven matcher of `LeanRDF.Cert.Match`, and the fuel is the number of triples over the finite term universe of the input and the rules. Theorems:
  - `saturate_sound`: every triple of the closure is derivable;
  - `saturate_closed`: the closure is closed under every rule whose guards check;
  - `saturate_fixpoint`: the fuel is always enough.
- `LeanRDFDecide.Certify`: a complete search for an instance of the query in the closure. Certificates for the query and for a clash are built from the saturation trace. `certifyQuery_accepted` and `certifyClash_accepted` prove that the existing checkers accept them.
- `LeanRDFDecide.Seeds`: the representative triples of the decision procedure. `rdf:_n` gets its axioms as triples, not by being used as a predicate.
- `decideEntailment r g q` for `r ∈ {simple, rdf, rdfs}`, and `decideRDFS := decideEntailment .rdfs`. It returns, in this order:
  - INCONSISTENT with a clash certificate (RDFS only);
  - PROVEN with a query certificate;
  - REFUTED with a presentation;
  - otherwise UNKNOWN with a reason.

  Every piece of evidence is checked by the existing trusted checkers.
- `Fragment r g q`, a decidable predicate with nine named conditions, and theorems:
  - soundness of each outcome, through `checkQuery_sound*`, `checkCountermodel_sound_*` and `checkClash_sound_rdfs`;
  - `decideEntailment_complete`: on the fragment the outcome is never UNKNOWN;
  - `entails_iff_proven` and `rdfsEntails_iff_proven`: on the fragment, entailment holds exactly when the outcome is PROVEN (for RDFS, given a well-typed RDFS model of the data).
- `LeanRDF.Model.Canonical.build` is restated as pure functions, so that the proofs can read its sorts, flags and table. Its output is byte-identical.
- `leanrdf-decide --data D --query Q [--rules simple|rdf|rdfs] [--json] [--evidence OUT.json] [--max-triples N] [--max-assignments N]`. It reports `proven`, `refuted`, `inconsistent` or `unknown` in the existing verdict vocabulary, with whether the input is in the fragment. Its evidence files are certificates and countermodels that `leanrdf-check` accepts on its own.
- Tests: the W3C RDF 1.2 semantics tests for simple, RDF and RDFS that are in the fragment are decided with the expected verdict. Generated inputs in the fragment never give UNKNOWN.

## Capabilities

### New Capabilities

- `entailment-decision`: Lean saturation, certificates from the closure, the decision function, its soundness, the fragment, completeness on the fragment, the command line and its conformance tests.

### Modified Capabilities

None. `countermodels`, `certificates`, `inconsistency` and `certificate-check` are used unchanged. `Canonical.build` keeps its output, so [[openspec:countermodels#Countermodel finder]] is unchanged.

## Impact

**Roadmap:** Ontology/verification track, item V1. It needs no pending change, but it should land after `tighten-lexical-checks` (O6) and `add-triple-term-sorts` (O5): both change the presentation layer that its completeness proof reads (`Presentation.dinterp`, `Canonical.build`), and landing first would make each of them re-prove this change's lemmas. Related changes:
- `add-triple-term-sorts` (O5) can drop part of the no-triple-terms condition of the fragment;
- `tighten-lexical-checks` (O6) makes INCONSISTENT imply entailment of every query, under the `RDFSEntails` of the library;
- `add-d-entailment` (O1) changes the semantics, and the completeness theorem must then be proven again for the new datatypes;
- `add-trust-manifest` (V4) lists the new theorems.

**Code:**
- new package: `decide/` (`lakefile.lean`, `lean-toolchain`, `LeanRDFDecide/{Saturate,Instance,Certify,Seeds,Fragment,Model,Decide,Cli}.lean`, `DecideMain.lean`, `DecideTests/`);
- `LeanRDF/Model/Canonical.lean` (`build` as pure functions, with lemmas), `LeanRDF/Cert/Match.lean` (completeness of `matchTPat` and `matchBody`), `LeanRDF/Entailment/Rule.lean` (`containerIndex?_member`);
- CI: the `decide/` job; docs: `site/content/docs/decide.md`.

**tg.md sections touched:**
- binding decisions: [[decisions#Elpi finds, Lean checks]], [[decisions#Demo never claims non-entailment]], [[decisions#One verdict vocabulary for every tool]], [[decisions#Regimes as a closed inductive with a soundness theorem]], [[decisions#Canonical presentation from the closure]], [[decisions#Exhaustive sort search for the query]], [[decisions#Countermodels as finite presentations]], [[decisions#Small-model family for vacuity]], [[decisions#Inconsistency is checked before entailment]], [[decisions#Fast trusted code proven equal to its specification]], [[decisions#Dependency-free core package]], [[decisions#Layers as packages in one repository]];
- related engines, not used: [[decisions#Lean-driven rounds over interned terms]], [[decisions#Transitive rules in Lean past a threshold]];
- binding constraints: [[constraints#Simple interpretations]], [[constraints#RDF 1.2 RDF interpretations]], [[constraints#RDFS interpretation conditions]], [[constraints#Entailed blank nodes are existential]], [[constraints#RDF 1.2 entailment patterns]], [[constraints#Triple-term denotation]];
- simplifications that become fragment conditions: [[simplifications#Container axioms only for occurring rdf:_n]], [[simplifications#Datatype rules see asserted positions only]], [[simplifications#All triple terms share one sort]], [[simplifications#Three recognized datatypes with abstract values]], [[simplifications#Well-typed strings as an assumption of the RDFS clash theorem]];
- new decisions: *A decision procedure that only produces checked evidence*, *Completeness relative to a decidable fragment*, *Representatives that add no facts to the data's vocabulary*, *Saturation in Lean with a universe bound*, *`Canonical.build` as pure functions*, *A decision package beside the checker*;
- a new simplification: *Entailment decided only on a fragment*.

**Requirements:**
- added: `entailment-decision#Lean saturation`, `#Certificates from the closure`, `#Decision function`, `#Decision soundness`, `#Decidable fragment`, `#Decision completeness`, `#Decision command line`, `#Decision conformance`;
- modified: none;
- depends on: [[openspec:certificates#Checker soundness]], [[openspec:countermodels#Model checker]], [[openspec:countermodels#Countermodel soundness]], [[openspec:inconsistency#Clash checker soundness]], [[openspec:rdfs-entailment#Regime rule sets]], [[openspec:certificate-check#Regimes]].
