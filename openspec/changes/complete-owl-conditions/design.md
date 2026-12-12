## Context

- `OWLConds I` (`owl/LeanRDFOwl/Semantics.lean`) has one field per condition a rule uses. For `rdfs:domain`, `rdfs:range`, `rdfs:subPropertyOf` and `owl:equivalentProperty` it keeps rule-shaped consequences of the "iff" (`domain_sub`, `eqProp_of_sub`, …), not the extensional reverse direction. Lists appear only through `ListOf` in `intersection` and `propertyChain`; cardinality only for zero and one, through the literals `zero` and `one`.
- `DInterp.IsOWL I := I.IsRDFS ∧ OWLConds I.toSimpleInterp` and `Graph.OWLEntails` quantify over `DInterp`, whose recognized datatypes are `xsd:string`, `rdf:langString` and `rdf:dirLangString` ([[simplifications#Three recognized datatypes with abstract values]]).
- OWL 2 RDF-Based Semantics: Definition 4.2 makes an OWL 2 RDF-Based interpretation one that meets the conditions of Section 5. The comprehension conditions are informative (Section 8) and are not part of the definition. Definition 4.1 requires the datatype map to contain the OWL 2 datatypes of Section 3.3 with their facets.
- Section 5 has fifteen subsections: 5.1 parts of the universe, 5.2 vocabulary classes, 5.3 vocabulary properties, 5.4 Boolean connectives, 5.5 enumerations, 5.6 property restrictions, 5.7 datatype restrictions, 5.8 the RDFS vocabulary, 5.9 equivalence and disjointness, 5.10 n-ary disjointness, 5.11 property chains, 5.12 inverses, 5.13 property characteristics, 5.14 keys, 5.15 negative property assertions. Some docstrings in `Semantics.lean` cite a neighbouring subsection (for example `sameAs` as §5.10; it is §5.9).
- The RDFS countermodels already say what they are relative to: `datatypesNote` is printed with every refutation.

## Goals / Non-Goals

**Goals:**
- A transcription of §5 that a reviewer can read table by table against the specification.
- `OWLCondsFull → OWLConds` as a theorem, so the soundness of the OWL rules for the full semantics is proven, not argued.
- A model of the full conditions, so they are not contradictory.
- A base that a later OWL countermodel checker can check presentations against.

**Non-Goals:**
- Facets and datatype restrictions (§5.7), and the OWL 2 datatype map of Definition 4.1.
- The comprehension conditions.
- An OWL countermodel checker or finder.
- Changing `OWLConds`, `OWLEntails`, any rule, or the checker's verdicts.

## Decisions

### Full conditions as a separate structure

`OWLCondsFull` is new and sits beside `OWLConds`; it does not replace it.

```lean
-- new, owl/LeanRDFOwl/Full.lean
structure OWLCondsFull (I : SimpleInterp) : Prop where
  universe        : Full.Universe I          -- §5.1
  vocabClasses    : Full.VocabClasses I      -- §5.2, Table 5.2
  vocabProps      : Full.VocabProps I        -- §5.3, Table 5.3
  boolean         : Full.Boolean I           -- §5.4
  enumeration     : Full.Enumeration I       -- §5.5
  restrictions    : Full.Restrictions I      -- §5.6
  rdfsVocab       : Full.RDFSVocab I         -- §5.8
  equivalence     : Full.Equivalence I       -- §5.9
  nary            : Full.NAry I              -- §5.10
  chains          : Full.Chains I            -- §5.11
  inverse         : Full.Inverse I           -- §5.12
  characteristics : Full.Characteristics I   -- §5.13
  keys            : Full.Keys I              -- §5.14
  npa             : Full.NPA I               -- §5.15
def DInterp.IsOWLFull (I : DInterp) : Prop := I.IsRDFS ∧ OWLCondsFull I.toSimpleInterp
def Graph.OWLFullEntails (g h : Graph) : Prop :=
  ∀ I : DInterp, I.IsOWLFull → I.Satisfies g → I.Satisfies h
```

Each section structure has one field per row of the specification's table, named after the vocabulary term, with a docstring quoting the row. An "iff" row is one `↔` field. Sequences use `ListOf`, as `OWLConds` does.

```lean
-- examples of rows, new
-- §5.8: ⟨p, c⟩ ∈ IEXT(I(rdfs:domain)) iff p ∈ IP, c ∈ IC, ∀ x y, ⟨x, y⟩ ∈ IEXT(p) → x ∈ ICEXT(c)
domain : ∀ p c, I.IEXT (I.IS rdfs.domain) p c ↔
  I.IP p ∧ I.IC c ∧ ∀ x y, I.IEXT p x y → I.InClass x c
-- §5.4: for a sequence cs of classes denoted by l:
--   ⟨z, l⟩ ∈ IEXT(I(owl:unionOf)) iff z ∈ IC, ICEXT(z) = ⋃ ICEXT(c)
unionOf : ∀ z l cs, ListOf I l cs → (∀ c ∈ cs, I.IC c) →
  (I.IEXT (I.IS unionOf) z l ↔ I.IC z ∧ ∀ y, I.InClass y z ↔ ∃ c ∈ cs, I.InClass y c)
```

- **Alternative rejected:** strengthen `OWLConds` to the full conditions. Every existing rule proof would then work against a larger structure, the vacuity model would have to satisfy every condition at once, and every downstream user who builds an `OWLConds` value would break.
- **Alternative rejected:** a flat structure with one field per row (about 150 fields). The section structures follow the specification's layout, so the review of each table is local.
- **Reason:** the rule side keeps its small, rule-shaped interface; the full side is a separate, reviewable transcription, joined by one theorem. Motivated by [[decisions#OWL 2 RL as sound rules over a subset of the RDF-Based conditions]] and [[decisions#Layered interpretations with a core]]; bound by [[constraints#OWL 2 RDF-Based Semantics]].

### The full conditions imply the rule conditions

```lean
-- new, owl/LeanRDFOwl/FullImplies.lean
theorem OWLCondsFull.toOWLConds {I : DInterp} (hR : I.IsRDFS)
    (h : OWLCondsFull I.toSimpleInterp) : OWLConds I.toSimpleInterp
theorem DInterp.IsOWLFull.toIsOWL {I : DInterp} : I.IsOWLFull → I.IsOWL
theorem Graph.OWLEntails.toFull {g q : Graph} : g.OWLEntails q → g.OWLFullEntails q
-- check/LeanRDFCheck/Regime.lean, new
theorem checkRegime_owl_full {r g q c} (hr : r = .owl ∨ r = .el)
    (h : checkRegime r g q c = .ok ()) : g.OWLFullEntails q
theorem checkRegimeClash_owl_full {r g c} (hr : r = .owl ∨ r = .el)
    (h : checkRegimeClash r g c = .ok ()) : ¬ ∃ I : DInterp, I.IsOWLFull ∧ I.Satisfies g
```

The proof of `toOWLConds` is one lemma per field of `OWLConds`. Most are a projection of a full row. The rule-shaped fields need a short argument from the extensional rows: `domain_sub` from `rdfsVocab.domain` and `rdfsVocab.subClassOf`; `eqProp_of_sub` from `equivalence.equivalentProperty` and `rdfsVocab.subPropertyOf`; `maxCard1` and `maxQCard1` from `AtMost … 1`; `maxCard0` and `maxQCard0` from `AtMost … 0`; `axioms` from Table 5.2 (`owl:Thing`, `owl:Nothing` are classes) and Table 5.3 (the annotation properties are in `IOAP`). `IP_iff` comes from the RDFS interpretation, which is why the theorem takes `I.IsRDFS`.

If a field of `OWLConds` does *not* follow, that is a soundness finding about the existing library, not a proof obligation to weaken: the field is corrected in `OWLConds` and its rules re-proven, in this change.

- **Alternative rejected:** state soundness of each rule directly against `OWLCondsFull` and drop `OWLConds`. It would redo every rule proof for no gain in what is proven.
- **Reason:** one theorem turns every existing soundness result into one about the full conditions, with no change to their statements. Motivated by [[decisions#Regimes as a closed inductive with a soundness theorem]].

### Counting through lists of distinct values

```lean
-- new
def AtMost (I : SimpleInterp) (p x : I.Dom) (n : Nat) : Prop :=
  ∀ ys : List I.Dom, ys.Nodup → (∀ y ∈ ys, I.IEXT p x y) → ys.length ≤ n
def AtLeast (I : SimpleInterp) (p x : I.Dom) (n : Nat) : Prop :=
  ∃ ys : List I.Dom, ys.Nodup ∧ ys.length = n ∧ ∀ y ∈ ys, I.IEXT p x y
-- and AtMostQ, AtLeastQ with an extra class c: y ∈ ICEXT(c)
def nni (n : Nat) : Literal := .typed (toString n) ⟨xsd ++ "nonNegativeInteger"⟩
```

`#{y | ⟨x, y⟩ ∈ IEXT(p)} ≤ n` is `AtMost I p x n`; `≥ n` is `AtLeast I p x n`; `= n` is both. These are exact for infinite extensions too. The rows of §5.6 for `owl:maxCardinality`, `owl:minCardinality`, `owl:cardinality` and their qualified forms (`owl:onClass`, `owl:onDataRange`) quantify over `k : Nat` and `n` with `I.IL (nni k) = some n`.

- **Alternative rejected:** a `Finset`-based count. The core and `leanrdf-owl` require no Mathlib (Mathlib enters only with the external CertifyingDatalog cross-check, [[constraints#CertifyingDatalog needs Mathlib]]), and extensions may be infinite.
- **Reason:** lists of distinct values state the count with the core's `List.Nodup`, and give `maxCard1` and `maxCard0` of `OWLConds` with a few lines each.

### Full conditions relative to the recognized datatypes

§5.7 is not transcribed. The datatype side of §5.2–§5.6 (`rdfs:Datatype`, data ranges, `owl:onDataRange`, `owl:datatypeComplementOf`) is transcribed over the datatypes `DInterp` recognizes, and numbers and `owl:hasSelf`'s `"true"^^xsd:boolean` are read through canonical literals. A row that needs a value space LeanRDF does not have is stated over `I.IL` of canonical literals only.

So `OWLFullEntails` is OWL 2 RDF-Based entailment relative to D = {`xsd:string`, `rdf:langString`, `rdf:dirLangString`}, without facets. This is recorded as the simplification *OWL 2 full conditions relative to LeanRDF's datatypes* (`impact: scope`), which deviates from [[constraints#OWL 2 RDF-Based Semantics]] (Definition 4.1) and [[constraints#XSD datatypes]].

- **Alternative rejected:** wait for `add-d-entailment` (O1). The object side of §5, which is what OWL 2 RL and EL rules use, does not need value spaces, and O1 does not add facets either.
- **Reason:** the object conditions become a theorem now; the datatype gap is the same one the RDFS regimes already state.

### OWL refutations need the full conditions

A later OWL countermodel checker must check a presentation against `OWLCondsFull`, never against `OWLConds` alone, and its verdict must name the datatypes as `datatypesNote` does. A model of `OWLConds` alone proves `¬ g.OWLEntails q`, which does not refute OWL 2 entailment, because `OWLConds` admits interpretations the specification does not.

- **Alternative rejected:** OWL countermodels against `OWLConds`. Their "refuted" would be a statement about LeanRDF's subset, which [[decisions#Demo never claims non-entailment]] forbids presenting as non-entailment.
- **Reason:** motivated by [[decisions#Countermodels as finite presentations]] and [[decisions#Demo never claims non-entailment]].

## Constraints

- [[constraints#OWL 2 RDF-Based Semantics]] (W3C Recommendation, 11 December 2012, Definitions 4.1 and 4.2, §5.1–§5.15) binds every field of `OWLCondsFull`. It now also `constrains` the new requirements.
- [[constraints#XSD datatypes]] binds the reading of `"n"^^xsd:nonNegativeInteger` and `"true"^^xsd:boolean` through canonical lexical forms.

## Risks / Trade-offs

- **Transcription errors.** A wrong row of `OWLCondsFull` is not caught by `toOWLConds` if `OWLConds` does not use it. → Each field quotes its table row; a review task compares all tables; the non-vacuity model catches contradictory rows; the countermodel catches a row that is too strong to allow a non-entailment the specification allows.
- **Model effort.** A model must satisfy every "iff" at once, including `rdfs:subClassOf` as inclusion of extensions and `owl:sameAs` as identity. → Build it with `Prop`-valued extensions defined by the conditions themselves on a small free carrier, as `OwlTests/Model.lean` does, and prove it without `native_decide`. This is the largest task; it may need the presentation lemmas of `add-countermodels`.
- **Merge order with `add-list-rule-expansion`.** Both change what `OWLConds` must be implied from. → Whichever lands second extends `toOWLConds`; the task list says so.
- **Expectations.** A reader may take `OWLFullEntails` for entailment with the OWL 2 datatype map. → The simplification, the docstring and the verdict text name the datatypes.

## Open Questions

- Should `OWLCondsFull` include the "IR ≠ ∅" style rows of §5.1 that `SimpleInterp` already ensures by construction, as redundant fields, or omit them with a lemma? This design omits them with a lemma, so that a model need not re-prove them.
