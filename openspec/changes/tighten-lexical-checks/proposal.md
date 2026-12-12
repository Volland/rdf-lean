## Why

Three checks on the lexical level are weaker than the W3C texts, and each is recorded as a simplification:
- `checkClash_sound_rdfs` proves that no RDFS interpretation *with well-typed strings* satisfies the graph ([[simplifications#Well-typed strings as an assumption of the RDFS clash theorem]]). RDF 1.2 Semantics §7.1 makes "an ill-typed `xsd:string` literal denotes nothing" part of every D-interpretation, but `DInterp` states it nowhere, so the theorem carries `DInterp.IsWellTyped` as an extra assumption.
- Parsers check IRIs against the N-Triples `IRIREF` production and a scheme prefix, not against RFC 3987 ([[simplifications#IRIs checked only by the N-Triples grammar]]).
- Parsers check language tags for subtag length only, not against the BCP 47 grammar ([[simplifications#Language tags checked only for subtag length]]). `en-a-b`, a singleton without an extension subtag, is accepted.

The first is a gap in a theorem's statement; the other two are gaps in input validation. All three are small, and closing them removes three simplifications.

## What Changes

- `DInterp` gains the field `strVal_lex : ∀ s, Xsd.isStringLexical s = false → I.strVal s = none`. The new theorem `DInterp.isWellTyped : ∀ I : DInterp, I.IsWellTyped` follows from it and `IL_str`.
- `checkClash_sound_rdfs` loses the assumption. Its statement becomes `checkClash RDFS.rdfsRules rdfsClashRules g c = .ok () → ¬ ∃ I : DInterp, I.IsRDFS ∧ I.Satisfies g`, which is strictly stronger. `Regime.Inconsistent .rdfs` in `leanrdf-check` follows.
- `Xsd.isXmlChar` and `Xsd.isStringLexical` move from `LeanRDF/Entailment/Rule.lean` to `LeanRDF/Core/Literal.lean`, with the same names, so the semantics can use them.
- The models that build a `DInterp` make `strVal` and `IL` undefined on ill-typed strings: `Presentation.interp` and `Presentation.dinterp` (an ill-typed string literal gets sort 0, like a literal whose tag is not lowercase), the small-model family in `Tests/Semantics/SmallModel.lean`, and the OWL test model built on it.
- A new module `LeanRDF/Core/Rfc3987.lean` with `Rfc3987.isAbsoluteIri : String → Bool`, the `IRI` production of RFC 3987 §2.2 (`scheme ":" ihier-part [ "?" iquery ] [ "#" ifragment ]`). It is tested on vectors from RFC 3986 and RFC 3987 and on the W3C syntax suites, not proven.
- A new module `LeanRDF/Core/Bcp47.lean` with `Bcp47.WellFormed : String → Prop`, an inductive transcription of the `Language-Tag` production of BCP 47 §2.1 (`langtag`, `privateuse`, `grandfathered`, case-insensitive), the decider `Bcp47.isWellFormed`, and the theorem `Bcp47.isWellFormed_iff : Bcp47.isWellFormed s = true ↔ Bcp47.WellFormed s`.
- The N-Triples, N-Quads, Turtle and TriG parsers reject an IRI that `Rfc3987.isAbsoluteIri` rejects (after relative resolution in Turtle and TriG), and a language tag that `Bcp47.isWellFormed` rejects. The canonical serializers refuse the same. `isWritableIRI` and `isLangTag` in `LeanRDF/Parse/NTriples/Chars.lean` delegate to the new checks.
- The `IRI` type and the `Literal.lang` and `Literal.dirLang` constructors stay unvalidated in the core, so terms built by API, not by a parser, are not checked. A narrower simplification records this.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `rdf-semantics`: D-interpretations make `strVal` undefined exactly on ill-typed strings.
- `inconsistency`: the datatype clash and the RDFS clash theorem without `IsWellTyped`.
- `countermodels`: presentation interpretations with no value for ill-typed strings.
- `rdf-core`: RFC 3987 IRI and BCP 47 language-tag checks.
- `ntriples`: the N-Triples and N-Quads parsers and serializers apply them.
- `turtle`: the Turtle and TriG parsers apply them.

## Impact

**Roadmap:** Ontology/verification track, item O6. No hard dependency. `add-d-entailment` (O1) generalizes the ill-typed condition to the new recognized datatypes in its own interpretation structure; it does not change `DInterp.strVal`, so the two changes compose in either order. `add-triple-term-sorts` (O5) and O1 also modify `countermodels#Presentation interpretations` or nearby requirements; whichever change is archived second rebases its delta.

**Code:**
- `LeanRDF/Semantics/Interpretation.lean` (`strVal_lex`), `LeanRDF/Core/Literal.lean` (the moved lexical-space functions), `LeanRDF/Entailment/Rule.lean`, `LeanRDF/Entailment/Clash.lean` (`DInterp.isWellTyped`), `LeanRDF/Cert/Clash.lean` (`checkClash_sound_rdfs`), `check/LeanRDFCheck/Regime.lean`;
- `LeanRDF/Model/Presentation.lean`, `LeanRDF/Model/Interp.lean`, `LeanRDF/Model/Index.lean`, `LeanRDF/Model/Lift.lean` (kind purity of `string` sorts);
- `Tests/Semantics/SmallModel.lean`, `owl/OwlTests/Model.lean`, `Tests/Cert/Clash.lean`, `Tests/Core/Axioms.lean`;
- new `LeanRDF/Core/Rfc3987.lean`, `LeanRDF/Core/Bcp47.lean`; `LeanRDF/Parse/NTriples/Chars.lean`, `LeanRDF/Parse/NTriples/Parser.lean`, `LeanRDF/Parse/Turtle/Parser.lean`, the N-Quads and TriG parsers through them; new `Tests/Core/Rfc3987.lean`, `Tests/Core/Bcp47.lean`.

**tg.md sections touched:**
- binding decisions: [[decisions#The datatype clash is about xsd:string only]], [[decisions#Literals are typed or language-tagged]], [[decisions#Small-model family for vacuity]], [[decisions#The extended model stays a model]], [[decisions#Countermodels as finite presentations]], [[decisions#Recursive-descent N-Triples parser]], [[decisions#Triple terms parsed by restricted productions]], [[decisions#Axiom-clean library]];
- binding constraints: [[constraints#Ill-typed literals have no denotation]], [[constraints#RDF 1.2 RDF interpretations]], [[constraints#IRIs are RFC 3987 IRIs]], [[constraints#Directional language-tagged strings]], [[constraints#RDF 1.2 N-Triples grammar]], [[constraints#Turtle 1.2 grammar]];
- new decisions: *Ill-typed strings in every D-interpretation*, *Lexical checks at the syntax boundary*, *BCP 47 proven, RFC 3987 tested*;
- removed simplifications: [[simplifications#Well-typed strings as an assumption of the RDFS clash theorem]], [[simplifications#IRIs checked only by the N-Triples grammar]], [[simplifications#Language tags checked only for subtag length]];
- new simplification: *Lexical checks only at the syntax boundary*;
- amended decision: [[decisions#The datatype clash is about xsd:string only]] (the fallback is no longer used).

**Requirements:**
- added: `rdf-core#IRI conformance`, `rdf-core#Language tag conformance`, `ntriples#Lexical checks in N-Triples and N-Quads`, `turtle#Lexical checks in Turtle and TriG`;
- modified: [[openspec:rdf-semantics#D-interpretations]], [[openspec:inconsistency#Datatype clash]], [[openspec:inconsistency#Clash checker soundness]], [[openspec:countermodels#Presentation interpretations]];
- depends on: [[openspec:ntriples#W3C conformance]], [[openspec:turtle#W3C conformance]], [[openspec:turtle#RDF 1.2 Turtle conformance]], which must still pass.
