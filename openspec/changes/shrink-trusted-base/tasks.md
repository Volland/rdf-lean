## 1. Measure first

- [ ] 1.1 In a scratch test, time `decide +kernel` on a list copy of `checkQuery` for generated `rdfs11` chains of 4 to 128 nodes under `rdfsRules`, `owlRules` and `owlELRules`; also confirm that `String` equality in the `stringLiteral`, `langLiteral` and `dirLangLiteral` guards reduces under `decide +kernel` (if not, make `Guard.kernelSafe` false for all guards); record the times, fix the bounds of `Certificate.isSmallK`, and write them into the decision *Small certificates by fixed bounds*
- [ ] 1.2 Confirm that `decide +kernel` on the kernel checker of 1.1 depends only on `propext`, `Classical.choice` and `Quot.sound`; record the observation in the constraint *String slicing is opaque to the kernel* together with the stuck `containerIndex?` and `Xsd.isStringLexical` cases

## 2. Kernel checker

- [ ] 2.1 `LeanRDF/Cert/Kernel.lean`: `Guard.kernelSafe`, `checkNodeK`, `checkCertK`, `checkK`, `checkQueryK`, `Certificate.isSmallK`; import it from `LeanRDF.lean`; annotate with `@tg: implements:: [[openspec:kernel-check#Kernel checker]]` and `[[openspec:kernel-check#Small certificates]]`
- [ ] 2.2 `checkNodeK_ok` (node by node, through `Graph.mem_ofList`), `checkK_ok`, `checkQueryK_ok` (through `Graph.mem_toList` and `Std.HashSet.contains_ofList`); annotate `[[openspec:kernel-check#Kernel checker refines the checker]]`
- [ ] 2.3 `checkK_sound`, `checkQueryK_sound`, `checkQueryK_sound_rdf`, `checkQueryK_sound_simple` as corollaries of `check_sound` and `checkQuery_sound*`; annotate `[[openspec:kernel-check#Kernel checker soundness]]`
- [ ] 2.4 `check/LeanRDFCheck/Kernel.lean`: `checkRegimeK` (with the well-formedness check for `simple` as a list check) and `checkRegimeK_sound` through `checkQueryK_ok` and `checkRegime_sound`; annotate `[[openspec:kernel-check#Kernel checker soundness]]`
- [ ] 2.5 Pin the axioms of `checkK_ok`, `checkQueryK_ok`, `checkK_sound`, `checkQueryK_sound`, `checkQueryK_sound_rdf`, `checkQueryK_sound_simple` in `Tests/Cert/Axioms.lean` and of `checkRegimeK_sound` in `check/CheckTests/Regime.lean`, each with `#guard_msgs`

## 3. Tests on the kernel path

- [ ] 3.1 `Tests/Cert/Kernel.lean`: one test per scenario of `Kernel checker`, `Kernel checker refines the checker` and `Small certificates`, each with `@tg: verifies:: [[openspec:kernel-check#<Requirement>#<Scenario>]]` directly above it; the agreement scenario runs `checkQueryK` and `checkQuery` over the corpus in the `check/` test driver
- [ ] 3.2 Move `x_type_C` and `g_entails_q` (`Tests/Cert/Check.lean`), the certificate theorems of `Tests/Entailment/Propositions.lean`, and the kernel-safe ones of `owl/OwlTests/Rules.lean`, `EL.lean` and `Clash.lean` that are within the bounds, to `checkK_sound`, `checkQueryK_sound` or the OWL corollaries with `decide +kernel`; keep their theorem names and statements; annotate `[[openspec:kernel-check#Kernel proofs in tests]]` and the scenarios of `Kernel checker soundness`
- [ ] 3.3 Add a `#print axioms` pin with `#guard_msgs` for `g_entails_q` and `reified_is_proposition`, showing no `native_decide` axiom; annotate `[[openspec:kernel-check#Kernel checker soundness#A kernel proof of RDFS entailment]]` and `[[openspec:kernel-check#Kernel proofs in tests#Proposition certificates are kernel-checked]]`
- [ ] 3.4 Add `-- native: <reason>` above every remaining `native_decide` (`hash-index` for countermodels, SHACL and statements, `guard` for `FullRules.lean` and `Cert/Clash.lean`, `string-op` for `Semantics/Rdf12.lean`, `parsed-data` for `check/CheckTests/Regime.lean` and the `elpi/BridgeTests/` theorems, `size` where a certificate is over the bounds)
- [ ] 3.5 `scripts/native_decide.py` and its step in the `core` CI job; tests for both scenarios; annotate the script with `# @tg: implements:: [[openspec:kernel-check#Reasons for native_decide]]` and the tests with `verifies` for each scenario

## 4. Kernel replay

- [ ] 4.1 `check/LeanRDFCheck/Emit.lean`: Lean literal printing of `Term`, `Triple`, `Certificate`; the `--emit-lean` flag in `Cli.lean`, which writes a kernel theorem only when `isSmallK` holds; annotate `[[openspec:kernel-check#Kernel replay of recorded certificates]]`
- [ ] 4.2 `scripts/emit-kernel.sh`: regenerate `check/CheckTests/Kernel/*.lean` from `corpus.tsv`; add `CheckTests.Kernel` to the `CheckTests` globs; a CI step in the `check` job that regenerates and runs `git diff --exit-code`
- [ ] 4.3 Annotate the generated pet replay with `@tg: verifies:: [[openspec:kernel-check#Kernel replay of recorded certificates#The pet certificate is replayed in the kernel]]` (written by the emitter) and the CI step with `#A stale replay file fails CI`

## 5. Datalog export and cross-check

- [ ] 5.1 Read CertifyingDatalog's command line at the chosen commit; write `crosscheck/datalog/REV` and `crosscheck/datalog/run.sh` (clone, `lake exe cache get`, build, run graph validation on one file)
- [ ] 5.2 `LeanRDF/Cert/Datalog.lean`: guard predicates and facts, `tt/4` facts and atoms, fact vertices as predecessors, a `#guard` that every rule of `rdfsRules` is exported (and in `owl/`, of `owlRules` and `owlELRules`); remove the `SIMPLIFICATION:` comment; keep `@tg: implements:: [[openspec:certificates#CertifyingDatalog export]]`
- [ ] 5.3 Update the test of `Export has the GraphProblemInput shape` in `Tests/Cert/Check.lean` (program size `rdfsRules.length + 3`), and add tests for `Proposition rules are exported`, `A guard is exported as a fact` and `No rule is left out`, each with `@tg: verifies:: [[openspec:certificates#CertifyingDatalog export#<Scenario>]]`
- [ ] 5.4 `check/DatalogMain.lean` and `lean_exe «leanrdf-datalog»` (not a default target) in `check/lakefile.lean`
- [ ] 5.5 `check/CheckTests/data/datalog.tsv` with the expected outcome of every corpus and `examples/certificate-check/` certificate
- [ ] 5.6 The `datalog` CI job (cache of the CertifyingDatalog build and the Mathlib cache, `timeout-minutes: 60`); annotate the driver script with `# @tg: implements:: [[openspec:certificate-check#Datalog cross-check of the corpus]]` and each scenario with `verifies` on its check

## 6. Docs

- [ ] 6.1 `site/content/docs/certificates.md`: the kernel path, its bounds, and the full Datalog export; `site/content/docs/testing.md`: the `-- native:` reasons and the `datalog` job

## 7. tg.md

- [ ] 7.1 Record the decisions *A list checker for the kernel beside the hash-set checker*, *Kernel soundness by refinement*, *Kernel-safe guards only*, *Small certificates by fixed bounds*, *decide +kernel for concrete proofs*, *Kernel replay of recorded certificates*, *Guards and triple terms as Datalog facts* and *CertifyingDatalog on its own toolchain in CI* in `tg.md/decisions.md`, with `- motivated_by::` edges to [[constraints#String hash is opaque to the kernel]], [[constraints#CertifyingDatalog needs Mathlib]], [[constraints#Lean toolchain 4.37]] and [[decisions#Fast trusted code proven equal to its specification]], `- amends:: [[decisions#Axiom-clean library]]` on the first, and `- introduced_by::` the change
- [ ] 7.2 Add the constraint *String slicing is opaque to the kernel* to `tg.md/constraints.md` (`source:` Lean 4.37.0-rc1 core, `String.drop` and `String.toNat?`), with `- constrains:: [[openspec:kernel-check#Small certificates]] {strength: must}` and `- constrains::` the decision *Kernel-safe guards only*; add `- constrains:: [[openspec:kernel-check#Kernel checker]] {strength: must}` to [[constraints#String hash is opaque to the kernel]]
- [ ] 7.3 Update [[decisions#Axiom-clean library]] and [[decisions#Own certificate format with a Datalog export]]: the kernel path exists, and the export is run in CI
- [ ] 7.4 Remove [[simplifications#Proposition rules are not exported to Datalog]] from `tg.md/simplifications.md`, and fix every link to it
- [ ] 7.5 Add `kernel-check` to the `openspec:` frontmatter of `tg.md/decisions.md`; add `shrink-trusted-base` to `tg.md/changes.md`
- [ ] 7.6 Run `tg check`, `tg ontology check`, `tg trace kernel-check --gaps`, `tg trace certificates --gaps` and `tg trace certificate-check --gaps`, and close every gap
