## Why

The semantics recognizes three datatypes, `xsd:string`, `rdf:langString` and `rdf:dirLangString`, with abstract values ([[simplifications#Three recognized datatypes with abstract values]]). Every other literal is interpreted only through `IL`, so `"042"^^xsd:integer` and `"42"^^xsd:integer` are unrelated terms to every rule and interpretation, and `"c"^^xsd:integer` is not ill-typed. Since `add-xsd-values`, `LeanRDF.Xsd` computes exact values for queries and validation (`Literal.value?`, `XsdValue.compare?`, proven canonical forms), but entailment does not use them.

This blocks three things:
- numeric and temporal conditions in rules, which policy decisions (F9) need ("age ≥ 18", "expires before");
- the two W3C RDF 1.2 semantics tests that need `xsd:integer` (`opaque-literal`, `malformed-literal`);
- refutations relative to a larger D: today REFUTED says "with D = {xsd:string, rdf:langString, rdf:dirLangString}" ([[decisions#REFUTED is relative to the recognized datatypes]]).

This change recognizes `xsd:string`, `xsd:integer`, `xsd:decimal`, `xsd:boolean` and `xsd:dateTime` in the semantics, with the proven `LeanRDF.Xsd` values. It is roadmap feature F8.

## What Changes

- **Values.** A new type `Xsd.DType` (`string | integer | decimal | boolean | dateTime`), a value type `Xsd.DValue` (`str | num (q : Rat) | bool | dateTime`), and `Literal.dvalue?`, built on `Literal.value?`. Integers and decimals share `num`, since the value space of `xsd:integer` is a subset of that of `xsd:decimal`. `Literal.vcanon ds` maps a well-typed literal of a datatype in `ds` to the canonical literal of its value. Round trips are proven for all five types; `DateTime.parse_canonical` and a lemma that parsed decimals have a finite expansion are new.
- **Interpretations.** The existing `DInterp` and its entailment relations do not change. A new structure `XsdInterp (ds : List DType) extends DInterp` adds: a well-typed literal of a datatype in `ds` denotes, two such literals denote the same element exactly when their values are equal, and an ill-typed one denotes nothing. New conditions `XsdInterp.IsRDF` and `XsdInterp.IsRDFS` add `ICEXT(I(d))` = the value space of `d` for each `d ∈ ds`, and `d rdf:type rdfs:Datatype` under RDFS.
- **Entailment over `ds`.** New relations `Graph.DEntailsOver ds`, `Graph.RDFEntailsOver ds` and `Graph.RDFSEntailsOver ds`. Each existing relation implies its `Over` form (`RDFSEntails.over` and the others), and the `Over` forms are monotone in `ds`. Every existing theorem keeps its statement and its strength.
- **Rules.** A guard `valueIn v d` (the value of `v` is in the value space of `d`), a guard `containsIllTyped ds v` (an ill-typed literal of `ds` occurs in `v` at any depth), and comparison guards `valueCompare op a b` over values. GrdfD1 rules for each `d ∈ ds` in subject and object position, inside propositions under RDFS, and `GrdfD1-decimal-of-integer`. `rdfRulesOver ds` and `rdfsRulesOver ds`, each proven sound for its `Over` relation. `rdfsRulesOver ds`, for every `ds` including `[]`, also has GrdfD1 in subject position and inside propositions for the three base datatypes. `rdfsRules` itself does not change, so the `rdfs` rules digest bound in recorded envelopes stays valid.
- **Checking.** `Graph.vnorm ds` replaces every literal of `ds` by its canonical literal, inside triple terms too, and `XsdInterp.satisfies_vnorm` proves that this preserves satisfaction. `checkQueryOver ds rules g q c := checkQuery rules (g.vnorm ds) (q.vnorm ds) c` with `checkQueryOver_sound`, `checkQueryOver_sound_rdf` and `checkQueryOver_sound_d`. The checker itself, `Derives` and the certificate format are unchanged.
- **Clashes.** Clash rules `d-clash-s`, `d-clash-p` and `d-clash-o` with the guard `containsIllTyped ds`, and `checkClash_sound_over_d`, `_rdf` and `_rdfs`: an accepted certificate gives `¬ ∃ I : XsdInterp ds, …`.
- **Countermodels.** Literal sort kinds for `integer`, `decimal`, `boolean` and `dateTime`. `Presentation.dinterpOver ds` is an `XsdInterp ds` whose literal values are canonical literals. `checkCountermodelOver ds` checks the new sort-level conditions, and `checkCountermodelOver_sound_rdfs` gives `¬ g.RDFSEntailsOver ds q`, hence `¬ g.RDFSEntails q`. The finder gives every literal of the query its own sort.
- **Command line.** `leanrdf-check --datatypes LIST` checks a certificate, a clash certificate or a countermodel over `ds`, and names the `Over` theorem and `ds` in the verdict. Without the option, behaviour is unchanged.
- **W3C suite.** `opaque-literal` is certified under D-entailment over `{xsd:integer}`, and `malformed-literal` gets an accepted clash certificate under RDF over `{xsd:integer}`. The seven `rdf:JSON` tests stay in the expected-not-run list.
- **Elpi.** Guards and the new rules are generated from Lean as before; the bridge precomputes `valueIn` and comparison facts for the literals of the input.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `xsd-values`: recognized datatypes, their values, canonical literals with round-trip theorems, and value comparison as a semantic order.
- `rdf-semantics`: XSD interpretations, their conditions, entailment over recognized datatypes, value normalization, non-vacuity, and the suite runner.
- `rdfs-entailment`: value guards, datatype rules over recognized datatypes, and GrdfD1 in every position for the base datatypes inside `rdfsRulesOver`. The `RDFS rule set` requirement is not modified.
- `certificates`: checking modulo values.
- `inconsistency`: clashes of ill-typed literals at any depth.
- `countermodels`: presentations over recognized datatypes, and the negative tests that need them.
- `certificate-check`: the `--datatypes` option.

## Impact

**Roadmap:** Ontology/verification track, item O1 (roadmap F8). No hard dependency. Because `rdfsRules` is not changed, the proofs of `add-rdfs-decision-procedure` (V1) over `rdfsRules` and the recorded `rdfs` envelopes are not affected. `add-policy-decisions` (F9) can use the comparison guards once this lands. `tighten-lexical-checks` (O6) makes `DInterp.strVal` partial; this change does not touch `DInterp`, so the two compose in either order. `add-triple-term-sorts` (O5) also modifies `countermodels#Model presentations` and `#Negative entailment conformance`; whichever change is archived second rebases its delta. `add-rdfs-decision-procedure` (V1) decides over D₀ first; an `Over` variant can follow.

**Code:**
- new `LeanRDF/Xsd/Recognized.lean` (`DType`, `DValue`, `Literal.dvalue?`, `Literal.vcanon`, round trips), `LeanRDF/Xsd/DateTime.lean` (`parse_canonical`), `LeanRDF/Xsd/Lexical.lean` (finite expansion of parsed decimals), `LeanRDF/Xsd/Compare.lean` (`DValue.compare?`);
- new `LeanRDF/Semantics/Xsd.lean` (`XsdInterp`, conditions, `Over` relations, `vnorm`); `LeanRDF/Entailment/Rule.lean` (guards), `LeanRDF/Entailment/Rules.lean` and `Soundness.lean` (new rules, `rdfsRulesOver`), `LeanRDF/Entailment/Clash.lean`, `LeanRDF/Cert/Check.lean` and `LeanRDF/Cert/Clash.lean` (`Over` theorems);
- `LeanRDF/Model/{Presentation,Interp,Index,Lift,Check,Canonical,Json}.lean`;
- `check/LeanRDFCheck/{Regime,Verdict}.lean` and the CLI; `elpi/LeanRDFElpi/Codegen.lean` and the bridge; `elpi/BridgeTests/Rdf12Semantics.lean`, `Countermodel.lean`, `data/rdf12-semantics/expected-not-run.txt`;
- `Tests/Semantics/SmallModel.lean` (a parameter `ds`; `ds = []` is today's model), new `Tests/Semantics/XsdModel.lean`, `Tests/Xsd/Values.lean`, `Tests/Entailment/`, `Tests/Cert/`, `Tests/Model/Countermodels.lean`, `Tests/Core/Axioms.lean`;
- `site/content/docs/entailment.md`, `countermodels.md`, `cli.md`.

**tg.md sections touched:**
- binding decisions: [[decisions#Three recognized datatypes with abstract values]], [[decisions#REFUTED is relative to the recognized datatypes]], [[decisions#Exact XSD values with proven canonical forms]], [[decisions#Layered interpretations with a core]], [[decisions#Horn rules matched by the checker]], [[decisions#Rules generated from Lean]], [[decisions#Clash rules are a separate rule kind]], [[decisions#Countermodels as finite presentations]], [[decisions#Sort-level conditions with lifting lemmas]], [[decisions#The W3C semantics suite in the bridge package]], [[decisions#Semantics tested against vacuity]], [[decisions#Elpi finds, Lean checks]], [[decisions#Axiom-clean library]];
- binding constraints: [[constraints#RDF 1.2 RDF interpretations]], [[constraints#RDF 1.2 RDFS conditions]], [[constraints#RDF 1.2 entailment patterns]], [[constraints#XSD datatypes]], [[constraints#Ill-typed literals have no denotation]], [[constraints#RDF 1.2 semantics test suite]], [[constraints#W3C negative entailment tests]], [[constraints#cmp_term orders only numbers and strings]];
- new decisions: *rdfsRules stays frozen*, *Recognized datatypes as a parameter of a separate interpretation*, *Value equality as a relation on literals*, *Canonical literals as values*, *Checking modulo values by normalizing the graphs*, *Ill-typed literals clash at any depth*, *Comparison guards over exact values*, *rdf:JSON stays unrecognized*;
- amended decision: [[decisions#REFUTED is relative to the recognized datatypes]] (REFUTED names the `ds` it was checked over);
- narrowed simplifications: [[simplifications#Three recognized datatypes with abstract values]], [[simplifications#Datatype rules see asserted positions only]] (for the `Over` rule lists only; the default `rdfs` regime keeps it, see design *rdfsRules stays frozen*).

**Requirements:**
- added: `xsd-values#Recognized datatypes and their values`, `#Canonical literals of values`, `#Semantic value order`; `rdf-semantics#XSD interpretations`, `#XSD semantic conditions`, `#Entailment over recognized datatypes`, `#Value normalization`, `#XSD semantics is not vacuous`; `rdfs-entailment#Value guards`, `#Datatype rules over recognized datatypes`, `#Datatype typing in every position`; `certificates#Checking modulo values`; `inconsistency#Ill-typed literal clashes`; `countermodels#Countermodels over recognized datatypes`; `certificate-check#Recognized datatypes option`;
- modified: [[openspec:rdf-semantics#RDF 1.2 semantics conformance]], [[openspec:countermodels#Model presentations]], [[openspec:countermodels#Negative entailment conformance]];
- depends on: [[openspec:xsd-values#Lexical-to-value mapping]], [[openspec:xsd-values#Canonical forms]], [[openspec:xsd-values#dateTime comparison]], [[openspec:certificates#Checker soundness]], [[openspec:inconsistency#Clash checker soundness]], [[openspec:countermodels#Countermodel soundness]].
