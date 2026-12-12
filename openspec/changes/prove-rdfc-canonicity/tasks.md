## 1. Steps 2 to 4 as pure functions

- [ ] 1.1 `LeanRDF/Canon/Rdfc.lean`: `datasetBNodes`, `firstDegreeSignature`, `firstDegreeHash`, and `bnodeQuads`, `firstDegreeHashes`, `hashGroups` for steps 2 to 4; `canonicalLabelsWith` calls them and keeps step 5 unchanged; annotate with `@tg: implements:: [[openspec:rdf-canonicalization#Canonicity fragment decision]]`
- [ ] 1.2 Lemmas stating each function's result through `datasetBNodes`, `firstDegreeSignature` and `firstDegreeHash` (`bnodeQuads_spec`, `firstDegreeHashes_spec`, `hashGroups_spec`)
- [ ] 1.3 Run the W3C rdf-canon suite, `Tests/Canon/Scenarios.lean` and the certificate corpus of `check/CheckTests/data`, and confirm that every canonical output and digest is byte-identical

## 2. Lemmas

- [ ] 2.1 `LeanRDF/Core/Dataset.lean`: `toList` has no duplicates (`nodup_toList`); datasets with the same members have permuted `toList` (`toList_perm_of_mem_iff`)
- [ ] 2.2 `LeanRDF/Canon/Hash.lean`: `sortStrings_perm` (permuted lists sort equal); `termWith_renameBNodes` and `quadWith_renameBNodes` (labels read through a bijection)
- [ ] 2.3 `LeanRDF/Canon/Label.lean`: `c14n_injective`; `swapsFor_apply_get` (for an order without duplicates, the `i`-th node goes to `c14n i`); `renameBNodes_congr` (relabelings that agree on the blank nodes of a dataset give the same dataset)

## 3. Theorems

- [ ] 3.1 `FirstDegreeDistinct`, `firstDegreeDistinct` and `firstDegreeDistinct_iff`; `firstDegreeSignature_iso` and `firstDegreeDistinct_iso`
- [ ] 3.2 `canonicalLabelsWith_distinct` (no call of `hashNDegree`, the order is sorted by first-degree hash, the result is `.ok` for every limit)
- [ ] 3.3 `canonicalNQuadsWith_iso`; annotate with `@tg: implements:: [[openspec:rdf-canonicalization#Canonicity for distinct first-degree hashes]]`
- [ ] 3.4 `LeanRDF/Canon/Digest.lean`: `Dataset.digest_iso`, `Dataset.iso_ofGraph` and `Graph.digest_iso`
- [ ] 3.5 `canonicalNQuadsWith_iso_of_signatures`, with hash injectivity on the input's signatures as a hypothesis; annotate with `@tg: implements:: [[openspec:rdf-canonicalization#Canonicity from distinct first-degree signatures]]`
- [ ] 3.6 Update the module docstring of `Rdfc.lean` and `Label.lean`: the `-- SIMPLIFICATION:` comment stays, and the text says canonicity is proven on the fragment; annotate `canonical_iso` again with `[[openspec:rdf-canonicalization#Canonical isomorphism]]`

## 4. Tests

- [ ] 4.1 `Tests/Canon/Canonicity.lean` (new): one test per scenario of `Canonicity for distinct first-degree hashes`, `Canonicity from distinct first-degree signatures` and `Canonicity fragment decision`, each with `@tg: verifies:: [[openspec:rdf-canonicalization#<Requirement>#<Scenario>]]` directly above it
- [ ] 4.2 Pin with `#guard_msgs` the axioms of `canonicalLabelsWith_distinct`, `firstDegreeSignature_iso`, `firstDegreeDistinct_iso`, `canonicalNQuadsWith_iso`, `Dataset.digest_iso`, `Graph.digest_iso` and `canonicalNQuadsWith_iso_of_signatures`; annotate `[[openspec:rdf-canonicalization#Canonicity for distinct first-degree hashes#Canonicity theorems are axiom-clean]]` and `[[openspec:rdf-canonicalization#Canonicity from distinct first-degree signatures#Injectivity is a hypothesis]]`
- [ ] 4.3 The theorem for the three-node example, with `native_decide` on `firstDegreeDistinct sha256` only (no `native_decide` in `LeanRDF/`); annotate `[[openspec:rdf-canonicalization#Canonicity for distinct first-degree hashes#Isomorphic copies get equal digests by proof]]`
- [ ] 4.4 `Tests/Canon/Scenarios.lean`: a relabeled and reordered copy of a W3C dataset outside the fragment; annotate `[[openspec:rdf-canonicalization#Canonical isomorphism#Canonicity beyond the fragment is tested]]`
- [ ] 4.5 `Tests/Canon/W3C.lean`: count the evaluation tests in the fragment, compare with the recorded count, print it; annotate `[[openspec:rdf-canonicalization#RDFC-1.0 conformance#The proven fragment is counted]]`

## 5. tg.md

- [ ] 5.1 Record the decisions *Canonicity proven where first-degree hashes are distinct*, *No hash assumption on the fragment; injectivity as a hypothesis of the corollary*, *Steps 2 to 4 of RDFC as pure functions* and *The fragment as a Boolean the tools can report* in `tg.md/decisions.md`, with `- motivated_by::` edges to [[decisions#RDFC-1.0 written in the core, with an isomorphism theorem]], [[decisions#Digests over RDFC-1.0 canonical N-Quads]] and [[decisions#Fast trusted code proven equal to its specification]], and `- introduced_by::` the change; add `- constrains::` edges from [[constraints#RDFC-1.0]] to the first and third decisions `{strength: must}`
- [ ] 5.2 Narrow [[simplifications#Canonicity is tested, not proven]]: canonicity is proven for datasets whose first-degree hashes are distinct (`canonicalNQuadsWith_iso`), and tested beyond; give the W3C count; add `- explained_by::` the decision *Canonicity proven where first-degree hashes are distinct*. Leave [[simplifications#Canonical labels for blank nodes in triple terms]] as it is, and add one sentence that the theorems cover the extension as implemented
- [ ] 5.3 Add a `prove-rdfc-canonicity` section to `tg.md/changes.md` (item V3, capability `rdf-canonicalization`, `- status:: proposed`), and `- changed_by::` the change on [[simplifications#Canonicity is tested, not proven]] and [[decisions#RDFC-1.0 written in the core, with an isomorphism theorem]]
- [ ] 5.4 Run `tg check`, `tg ontology check` and `tg trace rdf-canonicalization --gaps`, and close every gap
