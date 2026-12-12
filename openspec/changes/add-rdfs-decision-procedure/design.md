## Context

- `checkQuery rules g q c` with `checkQuery_sound`, `checkQuery_sound_rdf` and `checkQuery_sound_simple` proves entailment from an accepted certificate. `checkCountermodel r g q P budget` with `checkCountermodel_sound_rdfs`, `_rdf` and `_simple` proves non-entailment from an accepted `Presentation`. `checkClash RDFS.rdfsRules rdfsClashRules g c` with `checkClash_sound_rdfs` proves that `g` has no RDFS model with well-typed strings.
- The rule lists are `RDFS.simpleRules` (empty), `RDFS.rdfRules` and `RDFS.rdfsRules`. Every rule is range-restricted. Heads hold only body terms and rule constants, and `Grdfs14-in-*` take subterms. So the closure of a finite graph is a set of triples over a finite universe: the subterms of the graph and of the rule constants.
- Saturation exists only in `leanrdf-elpi`: the rounds of [[decisions#Lean-driven rounds over interned terms]] and the Lean pair closure of [[decisions#Transitive rules in Lean past a threshold]]. Both are untrusted and unproven, and the package requires lean-elpi. The countermodel finder (`findCountermodel`) adds `Canonical.repTriples q` to the data, saturates in Elpi, and calls `Canonical.build`.
- `Canonical.build` gives every IRI, blank node and literal value of the closure a sort of its own. It adds default sorts for unlisted IRIs (sort 0, also the sort of `repIri`), unlisted `rdf:_n` (the sort of `repCmp`), the four literal kinds and all triple terms. It is an `Id.run do` block over hash maps.
- `checkCountermodel` checks `WellFormed`, `RDFSorts` (rdf and rdfs), `RDFSSorts` (rdfs), `DataHolds g` and `QueryFails q`. `QueryFails` enumerates every assignment of resource sorts to the query's blank nodes, `irSorts.length ^ bnodes` of them, and fails over `budget`.
- RDFS completeness of rule calculi is delicate. As ter Horst observed (J. Web Semantics 3, 2005), the RDFS rules need generalized RDF and the axiomatic triples of the `rdf:_n` of both graphs. LeanRDF's rules are generalized. Its other simplifications ([[simplifications#Container axioms only for occurring rdf:_n]], [[simplifications#Datatype rules see asserted positions only]], [[simplifications#All triple terms share one sort]]) each lose completeness somewhere.

## Goals / Non-Goals

**Goals:**
- A total function that decides simple, RDF and RDFS entailment on a stated fragment, and runs on every input.
- Every outcome other than UNKNOWN carries evidence that the existing checkers accept. Their theorems give its meaning, and their statements do not change.
- A completeness theorem with a fragment that is decidable, named condition by condition, and traced to the simplification or model feature that needs it.
- No Elpi in the package, and no search in `leanrdf-check`.

**Non-Goals:**
- OWL 2 RL and EL. Their countermodels need the full OWL conditions (`complete-owl-conditions`, O3) and list rules (`add-list-rule-expansion`, O2).
- Closing the simplifications themselves: container axioms for every `rdf:_n`, GrdfD1 at every position, triple-term sorts (`add-triple-term-sorts`, O5), datatypes beyond three (`add-d-entailment`, O1). Each is a fragment condition here.
- New rules in `rdfsRules`. The rule digest of every recorded certificate would change.
- Speed comparable to the Elpi engine. The Lean saturation is for the decision procedure and its proofs. The demo and the finders keep Elpi.

## Decisions

### A decision procedure that only produces checked evidence

`decideEntailment r g q : Outcome` for `r : Model.CRegime`. `Outcome` (new) is `inconsistent (c : Certificate) | proven (c : Certificate) | refuted (P : Presentation) | unknown (reason : String)`. It runs:
1. `C_g := saturate (rulesOf r) g`;
2. for `rdfs`, a clash instance in `C_g`, which gives `inconsistent` with the certificate `certifyClash`;
3. an instance of `q` in `C_g` (`findInstance`), which gives `proven` with the certificate `certifyQuery`;
4. `C_m := saturate (rulesOf r) (g ∪ seeds r q)` and `P := Canonical.build C_m`, which gives `refuted P`;
5. after each of steps 2 to 4, the existing checker runs on the evidence. If the checker rejects, the procedure goes on, and in the end returns `unknown` with the checker's reason.

`rulesOf` and `Entails` (new) map `simple`, `rdf` and `rdfs` to the three rule lists and to `SimpleEntails`, `RDFEntails` and `RDFSEntails`. The soundness theorems are corollaries of the checkers' theorems:

```lean
theorem decideEntailment_proven (h : decideEntailment r g q = .proven c) : Entails r g q
theorem decideEntailment_refuted (h : decideEntailment r g q = .refuted P) : ¬ Entails r g q
theorem decideEntailment_inconsistent (h : decideEntailment r g q = .inconsistent c) :
    r = .rdfs ∧ ¬ ∃ I : DInterp, I.IsRDFS ∧ I.IsWellTyped ∧ I.Satisfies g
```

- **Alternative rejected:** a decider that returns a Boolean with a proof that it agrees with entailment. Its trust would rest on the whole proof of the procedure, and its answers could not be checked by `leanrdf-check` or by anyone else.
- **Reason:** the trusted base does not grow. A bug in the saturation, the instance search or the model construction shows up as UNKNOWN, never as a wrong verdict. Motivated by [[decisions#Elpi finds, Lean checks]], [[decisions#One verdict vocabulary for every tool]] and [[decisions#Regimes as a closed inductive with a soundness theorem]]. INCONSISTENT comes first, as in [[decisions#Inconsistency is checked before entailment]].

### Completeness relative to a decidable fragment

`Fragment r g q` (new) is a conjunction of nine conditions. Each is decidable, and `fragment? r g q : Bool` decides it with `fragment?_iff`. D8 and D9 read `C_g`, which the procedure computes anyway.

| | Condition | Regimes | Why it is needed |
|---|---|---|---|
| D1 | every triple of `q` is well-formed | simple | `checkQuery_sound_simple` needs it |
| D2 | no triple term occurs in `g` or `q` | all | [[simplifications#All triple terms share one sort]]; GrdfD1 and rdfs4 do not reach inside triple terms ([[simplifications#Datatype rules see asserted positions only]]) |
| D3 | every language tag in `g` and `q` is lowercase | all | `normLit` gives `"a"@EN` and `"a"@en` one sort; certificates compare terms |
| D4 | no IRI of `g` or `q` starts with `urn:leanrdf:model:` or is `Canonical.repCmp`, and no literal has a lexical form starting with `urn:leanrdf:model:` | all | the representatives must be fresh |
| D5 | every IRI of `g` or `q` that starts with `rdf:_` is some `rdf.member (n + 1)`, and is the predicate of a triple of `g` | rdf, rdfs | [[simplifications#Container axioms only for occurring rdf:_n]]; `memberSorts` holds every listed IRI that starts with `rdf:_` |
| D6 | every literal of `g` or `q` is the object of a triple of `g` | rdf, rdfs | [[simplifications#Datatype rules see asserted positions only]]; the datatype classes must hold every literal sort |
| D7 | every IRI of `q` occurs in `g` or in an axiomatic triple of `rdfsRules` | rdfs | `x rdf:type rdfs:Resource` is entailed for every IRI `x`, but rdfs4 types only the terms of `g` |
| D8 | in `C_g`, every `x rdf:type D` with `D` one of `xsd:string`, `rdf:langString`, `rdf:dirLangString` has `x` a literal of datatype `D` | rdf, rdfs | otherwise `g` puts a non-literal in a datatype class: either inconsistent with no clash rule to show it, or consistent only by equating an IRI with a value, which presentations cannot express ([[simplifications#Three recognized datatypes with abstract values]]) |
| D9 | every blank node of `q` is the subject or object of a triple of `q` whose predicate is an IRI `p`; for rdf and rdfs, `p` is in neither the `rdf:` nor the `rdfs:` namespace; for rdfs, no IRI of those namespaces is a subproperty of `p` in `C_g` | all | the calculus has no witness for the values every interpretation has: `_:b rdf:type xsd:string` is entailed by the empty graph, and nothing derives it; a blank node that only meets vocabulary could fall on a default sort |

The theorem:

```lean
theorem decideEntailment_complete {r : CRegime} {g q : Graph} (hf : Fragment r g q) :
    ∀ s, decideEntailment r g q ≠ .unknown s

theorem entails_iff_proven (hr : r ≠ .rdfs) (hf : Fragment r g q) :
    Entails r g q ↔ ∃ c, decideEntailment r g q = .proven c

theorem rdfsEntails_iff_proven (hf : Fragment .rdfs g q)
    (hm : ∃ I : DInterp, I.IsRDFS ∧ I.IsWellTyped ∧ I.Satisfies g) :
    g.RDFSEntails q ↔ ∃ c, decideRDFS g q = .proven c
```

The proof has five lemmas:
1. `certifyQuery_accepted` and `certifyClash_accepted`: an instance in `C_g` gives a certificate that the checker accepts. They need completeness of `matchTPat` and `matchBody` (`matchBody_complete`, new) and of `Guard.check` on container IRIs (`containerIndex?_member`, new).
2. `seeds_conservative`: under D2, D4 and D7, the triples of `C_m` that mention no representative term are exactly the triples of `C_g`.
3. `build_accepted_conditions`: under D2, D3, D5, D6 and D8, `Canonical.build C_m` is `WellFormed` and satisfies `RDFSorts` and `RDFSSorts`, by `saturate_closed`, field by field: rdfs2 and rdfs3 give `domain` and `range`, rdfs5 to rdfs13 the hierarchy fields, rdfD2 `IP_iff`, rdfs4 `resource`, GrdfD1 the three datatype classes, rdfs14a `proposition`, the axiom rules and the seeds `axioms` and `axioms_member`.
4. `build_dataHolds`: every triple of `g` is in `C_m`, so `DataHolds g`.
5. `build_queryFails`: under D2, D4 and D9, if `q` has no instance in `C_g`, then `QueryFails q`. Every query blank node is anchored to a sort of an atom of `C_g`. Sorts are one per atom except the triple sort, and under D2 the two triple terms of `C_m` (the rdfs14a witness and `repTriple`) have the same facts outside the representative vocabulary. A sort assignment that satisfies `q` therefore gives an instance in `C_g` by lemma 2.

The budget of `checkCountermodel` is set to `P.searchSize q`, so the query search never runs out inside `decideEntailment`.

- **Alternative rejected:** completeness for every input. It is false for the current rules. The empty graph RDFS-entails `_:b rdf:type xsd:string` and `rdf:_7 rdf:type rdfs:ContainerMembershipProperty`, and no derivation from the empty graph has either.
- **Alternative rejected:** a fragment stated only on `g` and `q`. D8 and the subproperty part of D9 depend on what the rules derive. Syntactic approximations of them would exclude common ontologies, such as any with `rdfs:range xsd:string`.
- **Alternative rejected:** witness rules in the style of rdfs14a, such as `"" rdf:type xsd:string`, added to `rdfsRules`. They would drop most of D9, but they change `rulesDigest` and so every recorded envelope. That is left as an open question.
- **Reason:** the theorem says exactly what it proves, and the decision of the fragment tells a user before the run whether UNKNOWN is possible. Motivated by [[decisions#Demo never claims non-entailment]], [[decisions#Small-model family for vacuity]] and [[decisions#Exhaustive sort search for the query]]. Constrained by [[constraints#Entailed blank nodes are existential]] and [[constraints#RDFS interpretation conditions]].

### Representatives that add no facts to the data's vocabulary

`seeds r q` (new) replaces `Canonical.repTriples q` in the decision procedure:
- the four literal representatives and `repTriple` are objects of `repProp`;
- every IRI of `q` is the subject of a `repProp` triple, as before;
- `repCmp` is never used as a predicate. For `rdf` it gets `repCmp rdf:type rdf:Property`. For `rdfs` it also gets `rdf:type rdfs:ContainerMembershipProperty`, `rdfs:domain rdfs:Resource` and `rdfs:range rdfs:Resource`. For `simple` it gets nothing.

`repTriples` used `repIri repCmp repLang` so that the container rules would fire for `repCmp`. That gave the default `rdf:_n` sort a non-empty extension. Then, whenever `g` makes `rdfs:member` a subproperty of `ex:p`, the model has an `ex:p` triple that `g` does not entail, and the query `_:a ex:p _:b` is wrongly satisfied.

- **Alternative rejected:** change `Canonical.repTriples` for the Elpi finder too. It would change the recorded countermodels of `leanrdf-elpi`. It can follow in a later change.
- **Reason:** with seeds, the default sorts carry only the facts that every interpretation forces, plus facts with the fresh `repProp`. That is what `seeds_conservative` and `build_queryFails` need. Refines [[decisions#Canonical presentation from the closure]].

### Saturation in Lean with a universe bound

`saturate rules g` runs naive rounds. Each round matches every rule body against the current set with `matchBody`, keeps the instances whose guards check, and records each new triple with its rule and premises, premises first. The number of rounds is at most `universe(g, rules).length ^ 3 + 1`. Each round before the fixpoint adds a triple, and every triple is over the universe (`saturate_subset_universe`). So the definition is structural on that fuel, and `saturate_fixpoint` proves the last round adds nothing.

```lean
theorem saturate_sound (h : t ∈ (saturate rules g).triples) : Derives rules g t
theorem saturate_closed (hr : r ∈ rules) (hg : ∀ gd ∈ r.guards, gd.check σ = true)
    (hb : ∀ b ∈ r.body, b.apply σ ∈ (saturate rules g).triples) :
    r.head.apply σ ∈ (saturate rules g).triples
```

- **Alternative rejected:** use the Elpi closure as input, checked entry by entry. The procedure would require lean-elpi, and completeness would depend on Elpi finding the whole closure, which nothing proves.
- **Alternative rejected:** semi-naive rounds, as in Elpi. The proof of closure is harder, and it can come later as a faster version proven equal to the naive one, as [[decisions#Fast trusted code proven equal to its specification]] does.
- **Reason:** termination is a theorem, not a budget, and `saturate_closed` is what the model lemmas need. Motivated by [[decisions#Dependency-free core package]] and [[decisions#Elpi finds, Lean checks]].

### `Canonical.build` as pure functions

`build` becomes a composition of named functions (`atomSorts`, `sortOfTerm`, `extTable`, `flags`, all new), each with a lemma about its result. The JSON of every recorded countermodel stays byte-identical.

- **Alternative rejected:** a second, list-based `buildSpec` with an equality proof. Nothing needs the old `do` block.
- **Reason:** the completeness proof reads the sorts, flags and table that `build` produces. Motivated by [[decisions#Fast trusted code proven equal to its specification]].

### A decision package beside the checker

The library and `leanrdf-decide` go in a new package `decide/`. It requires `leanrdf` and `leanrdf-check`, for `Verdict`, `Report` and the input readers, and has no Elpi. `leanrdf-check` stays a tool with no search. `leanrdf-decide` prints the verdict, the theorem, and whether the input is in the fragment. With `--evidence` it writes the certificate or countermodel, which `leanrdf-check` checks on its own.

The pure `decideEntailment` has no limits, and its completeness is about it. The executable adds `--max-triples` (default 2²², as the Elpi saturation) and `--max-assignments` (default 10⁶, as `checkCountermodel`). Hitting either gives `unknown` with the reason `resource limit`, which the report keeps apart from `outside the fragment`.

- **Alternative rejected:** a `decide` subcommand of `leanrdf-check`. The checker would then search, and its package description says it never does.
- **Alternative rejected:** the library in the core. The core would gain a saturation engine that nothing in it uses.
- **Reason:** follows [[decisions#Layers as packages in one repository]]. An agent installs the checker alone when it only checks evidence.

## Constraints

- RDF 1.2 Semantics §5 (simple interpretations and entailment), through [[constraints#Simple interpretations]] and [[constraints#Entailed blank nodes are existential]]: constrains `decideEntailment_complete` and `entails_iff_proven` with strength must.
- RDF 1.2 Semantics §8 and §9, through [[constraints#RDF 1.2 RDF interpretations]] and [[constraints#RDFS interpretation conditions]]: constrains `rdfsEntails_iff_proven` and the model lemmas with strength must.
- RDF 1.2 Semantics §8.1.1 and §9.2.1, through [[constraints#RDF 1.2 entailment patterns]]: the rule lists are used as they are.
- RDF 1.2 Semantics §5 on triple terms, through [[constraints#Triple-term denotation]]: binds D2.

## Risks / Trade-offs

- **Proof size:** the model lemmas cover every field of `RDFSorts` and `RDFSSorts` over the closure, and `build_queryFails` needs a careful account of the default sorts. This is the largest proof in the library so far. → It is split into the five lemmas above, each in its own module. The fragment may be adjusted while proving. Any change to D1 to D9 is made in this change's spec before it is archived.
- **The fragment is narrow for RDF 1.2 data:** D2 excludes every graph with triple terms, so most of the W3C RDF 1.2 semantics tests are outside it. → O5 relaxes part of D2. The test driver reports how many tests are in the fragment.
- **D9 excludes some natural queries,** such as `?x rdf:type ex:C` with `?x` blank and no other triple. → Outside the fragment the procedure still runs and often decides. The open question below would remove most of D9.
- **INCONSISTENT is relative to well-typed strings:** `RDFSEntails` quantifies over interpretations that need not be well-typed ([[simplifications#Well-typed strings as an assumption of the RDFS clash theorem]]), so INCONSISTENT does not imply entailment of the query. → The report says so. O6 removes the difference.
- **Cost:** saturation is polynomial and the instance search exponential in the query's blank nodes, as simple entailment is NP-complete. → The executable's limits, reported as `resource limit`.
- **Semantics changes:** O1 changes `DInterp`, after which the model lemmas must be proven again. → The completeness theorem is pinned in tests, so the break shows at once.

## Open Questions

- Should witness rules (`"" rdf:type xsd:string`, the same for the other two datatypes, and the axioms of one `rdf:_n`) join `rdfsRules` in a release that also bumps the rule digest? D9 would then shrink to the subproperty clause.
- Should `Canonical.repTriples` adopt the seeds, so that the Elpi finder gains the same guarantee?
