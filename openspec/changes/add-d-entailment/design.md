## Context

- `DInterp` (`LeanRDF/Semantics/Interpretation.lean`) recognizes D₀ = `{xsd:string, rdf:langString, rdf:dirLangString}` with abstract injective value fields `strVal`, `langVal`, `dirLangVal`. `RDFConditions`, `RDFSConditions`, `RDFSCore` and `RDFCore` (`LeanRDF/Semantics/RDFS.lean`) and the four relations in `LeanRDF/Semantics/Entails.lean` are stated over it.
- `Literal.value?` (`LeanRDF/Xsd/Value.lean`) maps literals of `xsd:string`, `boolean`, `integer` and its derived types, `decimal`, `double`, `float` and `dateTime` to `XsdValue`. Proven: `parseInteger_canonical`, `parseDecimal_canonical`, `parseBoolean_canonical`, `compare_integer_iff`, `compare_decimal_iff`. `DateTime` stores the local fields and the offset; `24:00:00` is read as the next day ([[decisions#Exact XSD values with proven canonical forms]]).
- Rules are Horn rules with guards (`Guard`, `Guard.Holds`, `Guard.check`, `Guard.check_sound`). GrdfD1 types a literal in object position only ([[simplifications#Datatype rules see asserted positions only]]). Rules are generated into Elpi from Lean ([[decisions#Rules generated from Lean]]).
- `checkQuery rules g q c` checks fact nodes by membership in `g`. `Derives` is syntactic.
- Clash rules (`ClashRule`, `SoundIn`) are matched in Lean. `dClashString` covers an ill-typed `xsd:string` in object position.
- Countermodels are `Presentation`s over `CDom`; `dinterp` sets `IL l := some (.lit (normLit l))`, and a literal whose tag is not lowercase gets sort 0 because no `IL` produces it.
- The W3C RDF 1.2 semantics suite skips 9 tests: `opaque-literal` and `malformed-literal` need `xsd:integer`; seven need `rdf:JSON`. The manifest lists the recognized datatypes of each test (`mf:recognizedDatatypes`), and `index.txt` carries them in its sixth column.

## Goals / Non-Goals

**Goals:**
- Entailment, clash and countermodel theorems for D-, RDF- and RDFS-entailment recognizing any subset `ds` of five XSD datatypes, with values from `LeanRDF.Xsd`.
- Every existing theorem keeps its statement and its strength.
- Value comparison usable in rules, with a semantic meaning.
- The two `xsd:integer` tests of the W3C suite run.

**Non-Goals:**
- `rdf:JSON`, `xsd:double`, `xsd:float`, the derived integer types (`xsd:int`, `xsd:long`, …), `xsd:date` and the other XSD types. See *rdf:JSON stays unrecognized*.
- A `d` regime in `leanrdf-check`. D-entailment is `--rules simple --datatypes …`.
- Making the base relations (`RDFSEntails`, …) recognize the new datatypes. They stay over D₀.
- Datatype entailments that need reasoning about value spaces beyond membership, such as `xsd:integer rdfs:subClassOf xsd:decimal`, which RDFS does not entail.

## Decisions

### Recognized datatypes as a parameter of a separate interpretation

`XsdInterp (ds : List DType) extends DInterp` adds the value conditions for the datatypes in `ds`. The relations `DEntailsOver ds`, `RDFEntailsOver ds` and `RDFSEntailsOver ds` quantify over it. `DInterp` and the four existing relations do not change.

- **Alternative rejected:** add the new datatypes to `DInterp`. A fixed larger D shrinks the class of interpretations behind every existing theorem: `Derives.sound`, `checkQuery_sound` and the OWL theorems would keep their text and prove less. That weakens soundness statements, which this project does not do.
- **Alternative rejected:** a fixed D₁ with all five types. A W3C test lists its own recognized datatypes; an entailment over D₁ is weaker than one over the test's smaller D, so a positive test would be proven only for a larger D than it states.
- **Reason:** `RDFSEntails.over : g.RDFSEntails h → g.RDFSEntailsOver ds h` and `RDFSEntailsOver.mono : ds ⊆ ds' → g.RDFSEntailsOver ds h → g.RDFSEntailsOver ds' h` follow from inclusion of the classes. A positive result is stated for exactly the `ds` it needs, and a refutation over all five types refutes over every subset and over D₀. Motivated by [[constraints#RDF 1.2 RDF interpretations]] (D is a parameter of the spec's entailment relations) and [[decisions#Layered interpretations with a core]]; amends [[decisions#Three recognized datatypes with abstract values]].

### Value equality as a relation on literals

`XsdInterp ds` has three fields, for literals `l`, `l'` whose datatypes are in `ds`:

```
IL_xsd_none : l.dvalue? = none → I.IL l = none
IL_xsd_some : l.dvalue? = some v → ∃ x, I.IL l = some x
IL_xsd_eq   : l.dvalue? = some v → l'.dvalue? = some v' → (I.IL l = I.IL l' ↔ v = v')
```

The value space of `d` is `{x | ∃ l v, l.datatype ∈ ds ∧ l.dvalue? = some v ∧ v.InSpace d ∧ I.IL l = some x}`, where `DValue.InSpace v d := ∃ lex, (Literal.typed lex d.iri).dvalue? = some v`. `XsdRDFConditions.typed_class` states `ICEXT(I(d))` is that set for each `d ∈ ds`, and `XsdRDFSConditions.datatypes` states `I(d) ∈ ICEXT(I(rdfs:Datatype))`.

- **Alternative rejected:** a field `xsdVal : DValue → Dom` with `IL l = l.dvalue?.map xsdVal`, as `strVal` does. `DValue.num` ranges over all rationals, and a model must then give `1/3`, which no decimal literal has, an injective value. That needs an injective encoding of every rational into the model's carrier.
- **Reason:** for these five datatypes every value has a lexical form, so the value space *is* the image of the lexical mapping, and a relation on literals states exactly §7.1 without a value function. Motivated by [[constraints#XSD datatypes]] and [[constraints#Ill-typed literals have no denotation]].

### Canonical literals as values

`Literal.vcanon ds l` is the canonical literal of `l`'s value when `l.datatype ∈ ds` and `l` is well-typed, and `l` otherwise. An integer-valued number becomes `xsd:integer` when `integer ∈ ds`, and `xsd:decimal` otherwise. Models interpret a well-typed literal of `ds` as the element `lit (vcanon ds l)`, and give a literal that is not its own canonical form sort 0, as they do for a tag that is not lowercase. Two theorems carry the construction:

```
theorem Literal.dvalue?_vcanon (h : l.dvalue? = some v) : (l.vcanon ds).dvalue? = some v
theorem Literal.vcanon_eq_iff (h : l.dvalue? = some v) (h' : l'.dvalue? = some v') :
    l.vcanon ds = l'.vcanon ds ↔ v = v'
```

They rest on round trips: the existing `parseInteger_canonical`, `parseDecimal_canonical` and `parseBoolean_canonical`, the new `DateTime.parse_canonical` (`DateTime.parse s = some d → DateTime.parse d.canonical = some d`) and a new lemma that every parsed decimal has a finite expansion, so `canonicalDecimal?` is defined on it.

- **Alternative rejected:** a new carrier constructor `val (v : DValue)`. The small-model family's carrier is `Term` ([[decisions#Small models become free triple-term extensions]]), and the OWL model is built on it; a new carrier would rebuild both.
- **Reason:** canonical literals are terms already, so `CDom` and `Term` serve unchanged, and kind purity of the new sort kinds is proven the same way as for lowercased tags. Motivated by [[decisions#Exact XSD values with proven canonical forms]] and [[decisions#Countermodels as finite presentations]].

### Checking modulo values by normalizing the graphs

`Graph.vnorm ds` applies `vcanon ds` to every literal, inside triple terms too. `XsdInterp.satisfies_vnorm : I.Satisfies (g.vnorm ds) ↔ I.Satisfies g` follows from `IL_xsd_eq` and `dvalue?_vcanon` by induction on terms. The checker is reused on normalized graphs:

```
def checkQueryOver (ds) (rules) (g q : Graph) (c : Certificate) :=
  checkQuery rules (g.vnorm ds) (q.vnorm ds) c
theorem checkQueryOver_sound (h : checkQueryOver ds (rdfsRulesOver ds) g q c = .ok ()) :
    g.RDFSEntailsOver ds q
theorem checkQueryOver_sound_rdf (h : checkQueryOver ds (rdfRulesOver ds) g q c = .ok ()) :
    g.RDFEntailsOver ds q
theorem checkQueryOver_sound_d (hq : ∀ t ∈ q, t.WellFormed)
    (h : checkQueryOver ds RDFS.simpleRules g q c = .ok ()) : g.DEntailsOver ds q
```

- **Alternative rejected:** accept a fact node whose conclusion equals a triple of `g` up to values. `Derives` would need a value-aware base case, and every soundness proof over `Derives` would change.
- **Alternative rejected:** a "same value" rule. Its head would need a literal that is not in the body, which the Horn format does not allow.
- **Reason:** `checkQuery`, `Derives`, the certificate format and its proofs are unchanged. The Elpi bridge saturates the normalized graph. Motivated by [[decisions#Horn rules matched by the checker]] and [[decisions#Graph queries with instance mappings]].

### Datatype rules and guards

`Guard.valueIn v d` holds when `σ v` is a literal whose value is in the value space of `d`. GrdfD1 for `d ∈ ds` is generated in object position (`?x ?a ?l`), subject position (`?l ?a ?y`) and, under RDFS, inside a proposition (`<<( ?a ?b ?l )>> rdf:type rdfs:Proposition` and the subject form), with head `?l rdf:type d`. `GrdfD1-decimal-of-integer` types an integer literal `xsd:decimal` when both are in `ds`. `rdfRulesOver ds = rdfRules ++ datatypeRulesOver ds` and `rdfsRulesOver ds = rdfsRules ++ datatypeRulesOver ds ++ propositionDatatypeRulesOver ds ++ (datatype axioms for ds)`. Soundness is proven against `XsdCore ds`, a `SimpleInterp` predicate with the value and class conditions, derived from `XsdInterp.IsRDF` and `IsRDFS`.

The same position variants for the three base datatypes are part of `rdfsRulesOver ds` for every `ds`, including `[]`, and are sound under `RDFSCore`. Under RDFS every denoting triple term is typed `rdfs:Proposition` by the Grdfs14 rules, so literals at any depth are typed. The RDF regime has no proposition typing, so there a literal inside a triple term is still not typed.

### rdfsRules stays frozen

`rdfsRules` is not changed by this change; the base-datatype position variants go into `rdfsRulesOver` only.

- **Alternative rejected:** add the variants to `rdfsRules`. `rulesDigest rdfsRules` is bound in the envelope of every recorded `rdfs` certificate (`check/CheckTests/data/pets-*.json`, `cats-clash*.json`), so each would be rejected with `envelope: rules digest mismatch`; and the completeness proofs of `add-rdfs-decision-procedure` (V1), which are about the closure under `rdfsRules`, would have to be redone.
- **Reason:** the change stays additive: no recorded envelope, no verdict and no proof over `rdfsRules` moves. Switching the default `rdfs` regime to `rdfsRulesOver []` is a separate, deliberate step for a release: it re-binds the corpus with `--emit-envelope` ([[decisions#Rules digest from a canonical rendering]]) and lets V1 drop its "literals asserted as objects" fragment condition in the same step.

- **Alternative rejected:** a guard "the literal occurs at any depth" with a head that names it. The head variable would not occur in the body.
- **Reason:** the proposition rules already reach every depth, and the new rules piggyback on them. Motivated by [[constraints#RDF 1.2 entailment patterns]] (rdfD1 applies to every literal that appears) and [[decisions#Rules generated from Lean]].

### Comparison guards over exact values

`Guard.valueCompare (op : CmpOp) (a b : GArg)`, with `CmpOp := lt | le | eq | ne | ge | gt` and `GArg := var n | lit l`. `Holds` is defined through the semantic order `DValue.Lt`: `<` on `Rat` for numbers, `false < true` for booleans, the code-point order for strings, and the XSD 1.1 partial order for `dateTime` (`timeline` order when the pair is determinate). `check` uses `DValue.compare?`, and `Guard.check_sound` covers it through `compare_decimal_iff` and a new `DateTime.compare?_spec`. No rule of `rdfsRulesOver` uses it; it is for domain rules and policies.

- **Alternative rejected:** reuse `XsdValue.compare?`, which promotes to floats for `double`. Doubles are not recognized, and float comparison is not proven.
- **Reason:** comparisons in rules mean what they say about the values the interpretation gives. Motivated by [[constraints#XSD datatypes]].

The bridge cannot compare values in Elpi ([[constraints#cmp_term orders only numbers and strings]]). Rule heads reuse body terms, so the literals of a closure are those of the input; the bridge precomputes `valueIn` and comparison facts for them. The facts are untrusted: the checker re-decides every guard.

### Ill-typed literals clash at any depth

`Guard.containsIllTyped ds v` holds when a literal of a datatype in `ds` with no value occurs in `σ v` at any depth. Clash rules `d-clash-s`, `d-clash-p` and `d-clash-o` (`?s ?p ?o` with the guard on one position) are sound in `XsdCore ds`: a term that contains a non-denoting literal does not denote (induction on `denote`), so the triple is false. They form `dClashRulesOver ds`, used under D, RDF and RDFS.

```
theorem checkClash_sound_over_rdf (h : checkClash (rdfRulesOver ds) (dClashRulesOver ds) g c = .ok ()) :
    ¬ ∃ I : XsdInterp ds, I.IsRDF ∧ I.Satisfies g
```

and `checkClash_sound_over_d` and `checkClash_sound_over_rdfs` likewise. `malformed-literal` has its ill-typed literal inside a triple term, so the depth matters.

- **Reason:** motivated by [[constraints#Ill-typed literals have no denotation]] and [[decisions#Clash rules are a separate rule kind]].

### Countermodels over recognized datatypes

`SortKind` gains `integer`, `decimal` (non-integer numbers), `boolean` and `dateTime`. `kindOfLit` reads the kind from the value; `litNormal` is false for a literal of a recognized datatype that is not its own `vcanon`. `Presentation.dinterpOver ds hw : XsdInterp ds` sets `IL l := some (lit (vcanon ds l))` on well-typed literals of `ds` and `none` on ill-typed ones. New sort-level conditions: the class of `d` is exactly the sorts of the kinds in `d`'s value space (`decimal` covers the `integer` and `decimal` kinds), and under RDFS each `d` is an `rdfs:Datatype`. `checkCountermodelOver ds r g q P` runs `checkCountermodel` and these conditions.

```
theorem checkCountermodelOver_sound_rdfs (h : checkCountermodelOver ds .rdfs g q P b = .ok ()) :
    ¬ g.RDFSEntailsOver ds q
```

with `_rdf`, `_simple` (as `¬ g.DEntailsOver ds q`) and `checkCountermodelOver_consistent`. By `RDFSEntails.over`, acceptance also gives `¬ g.RDFSEntails q`.

- **Reason:** motivated by [[decisions#Sort-level conditions with lifting lemmas]]; amends [[decisions#REFUTED is relative to the recognized datatypes]]: a REFUTED verdict names the `ds` it was checked over, and holds for every subset of it and for D₀.

### rdf:JSON stays unrecognized

`rdf:JSON` (RDF 1.2 Concepts, Appendix A.3) has numbers as `xsd:double` values. Kind purity needs a proven round trip from value to lexical form and back, and for doubles LeanRDF has only tested round trips (`canonicalDouble`). Its seven W3C tests stay in the expected-not-run list, with the reason narrowed.

- **Alternative rejected:** model `rdf:JSON` values by their canonical text, with the round trip assumed. It would be an unproven step inside the trusted conditions.
- **Reason:** motivated by [[decisions#Axiom-clean library]]. A later change can add `rdf:JSON` with `xsd:double` once double round trips are proven.

### The suite runner reads the recognized datatypes

For each test, the runner reads `ds` from `index.txt`. A positive test of regime `simple` with a non-empty `ds` is D-entailment, checked by `checkQueryOver ds simpleRules` (`checkQueryOver_sound_d`); of `RDF` or `RDFS`, by `checkQueryOver ds` with the regime's `Over` rules. A test whose result is `false` passes when a clash certificate over `ds` is accepted under its regime. Negative tests get `checkCountermodelOver ds`.

- **Reason:** motivated by [[constraints#RDF 1.2 semantics test suite]] and [[decisions#The W3C semantics suite in the bridge package]].

## Constraints

- RDF 1.2 Semantics §7.1, §7.2, §8 and §9 ([[constraints#RDF 1.2 RDF interpretations]], [[constraints#RDF 1.2 RDFS conditions]]) bind `rdf-semantics#XSD interpretations`, `#XSD semantic conditions` and `#Entailment over recognized datatypes` (must).
- XSD 1.1 Part 2 §3.3.1, §3.3.2, §3.3.3, §3.3.7 and §3.4.13 ([[constraints#XSD datatypes]]) bind `xsd-values#Recognized datatypes and their values` and `#Canonical literals of values` (must).
- RDF 1.2 Semantics §7.1 ([[constraints#Ill-typed literals have no denotation]]) binds `inconsistency#Ill-typed literal clashes` (must).
- RDF 1.2 Semantics §8.1.1 and §9.2.1 ([[constraints#RDF 1.2 entailment patterns]]) bind `rdfs-entailment#Datatype rules over recognized datatypes` and `#Datatype typing in every position` (must).
- The W3C RDF 1.2 semantics suite ([[constraints#RDF 1.2 semantics test suite]], [[constraints#W3C negative entailment tests]]) binds `rdf-semantics#RDF 1.2 semantics conformance` and `countermodels#Negative entailment conformance` (must).
- lean-elpi's `cmp_term` ([[constraints#cmp_term orders only numbers and strings]]) binds the decision *Comparison guards over exact values* (must): comparisons are precomputed outside Elpi.

## Risks / Trade-offs

- **Proof size.** `DateTime.parse_canonical` involves calendar arithmetic and the `24:00:00` rule. → It is integer arithmetic over `daysFromCivil`; if it proves too costly, `dateTime` is left out of `DType` for this change and recorded in the simplification. The other four types do not depend on it.
- **Two parallel semantic layers.** `DInterp` and `XsdInterp` with two families of relations and theorems. → Each `Over` theorem is one line from a generic lemma over a class `C`, as the regime theorems are today. The bridge lemmas `.over` and `.mono` connect them.
- **Countermodel checks grow.** Four new kinds and one class condition per datatype. → They are linear in the sorts.
- **The small model gains a parameter.** `Tests/Semantics/SmallModel.lean` and the OWL model build on it. → `ds = []` gives today's model definitionally, so the OWL proofs need no change; only `XsdModel.lean` instantiates other `ds`.
- **Elpi facts for comparisons are quadratic in the numeric literals of the input.** → They are generated only when a rule with a comparison guard is in the rule list.
- **Positive certificates over normalized graphs.** A certificate is about `g.vnorm ds`, not `g`. Its fact nodes may show `"42"` where the data says `"042"`. → The verdict prints the theorem over `g`; `--datatypes` is required to check such a certificate, and without it the checker rejects it, as before.

## Open Questions

- Should `leanrdf-check` default `--datatypes` to all five types when the data contains a literal of one of them? This change keeps the default empty, so existing verdicts are unchanged.
- `rdf:JSON` and `xsd:double`: a follow-up change after double round trips are proven, or a stated assumption?
