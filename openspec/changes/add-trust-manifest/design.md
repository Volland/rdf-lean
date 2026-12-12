## Context

- [[decisions#Axiom-clean library]] requires library theorems to use only `propext`, `Quot.sound` and `Classical.choice`. The rule is enforced by 61 `#print axioms` pins under `#guard_msgs`, in 16 test files: `Tests/Core/Axioms.lean`, `Tests/Cert/Axioms.lean`, `Tests/Entailment/Axioms.lean`, `Tests/Model/Countermodels.lean`, `owl/OwlTests/Axioms.lean`, `gate/GateTests/Axioms.lean`, `shacl/ShaclTests/Axioms.lean` and others. Each pin fails its package's build when the axioms change. Nothing fails when a new main theorem is added without a pin.
- On Lean 4.37.0-rc1, `native_decide` adds an auxiliary axiom per use, named `<decl>._native.native_decide.ax_<i>_<j>`. So a declaration depends on `native_decide` exactly when its axioms include such a name. There are 35 uses today, all in test files.
- `Lean.collectAxioms` (in `Lean.Util.CollectAxioms`) is what `#print axioms` runs. For imported declarations it reads a precomputed per-module table (`exportedAxiomsExt`), so it works on imported modules whose proof bodies are not exposed by the module system.
- The `perf/10x` audit wrote `docs/perf-10x/paranoid/comparator/<commit>/<pkg>/comparator.json` by hand, with 17 theorem names and the permitted axioms, and ran `lake comparator --paranoid` under six kernels in a container. That setup is in `docs/perf-10x/paranoid/setup/`.
- Executables: `leanrdf-check` (check), `leanrdf-sparql` (sparql), `leanrdf-shacl` (shacl), `leanrdf-sg` (statements) and `leanrdf-gate` (gate) report verdicts that stand for theorems. `leanrdf-demo`, `leanrdf-oxilite`, `leanrdf-classify` (elpi) and the benchmark helpers are untrusted finders ([[decisions#Elpi finds, Lean checks]]).
- `LeanRDF.Canon.sha256` (`LeanRDF/Canon/Sha256.lean`) computes SHA-256 of a string.

## Goals / Non-Goals

**Goals:**
- One JSON file that says, for one commit, which theorems are claimed, what each depends on, what depends on the compiler, and which sources the trusted tools were built from.
- Generated in CI, from the Lean environment, not written by hand.
- CI fails when a main theorem's axioms change, or when library code depends on an axiom outside the three.

**Non-Goals:**
- Signing, reproducible builds and SLSA provenance (the rest of F12).
- The EU AI Act and ISO/IEC 42001 mapping (the rest of F12).
- Running the paranoid comparator in CI. It needs a container with six kernels and takes long; this change only generates its configuration.
- Reducing the `native_decide` uses. That is `shrink-trusted-base` (V2).
- Proving that the executables' `main` reports what the theorems say. The manifest names the theorem each verdict stands for; the code that prints it stays tested, not proven.

## Decisions

### The manifest is generated from the environment

`leanrdf-trust manifest` imports the project's libraries and test libraries with `Lean.importModules`, and calls `Lean.collectAxioms` on each declaration it reports.

- **Alternative rejected:** run `lean` on a file of `#print axioms` commands and parse the messages. The message format is not an interface, and it changed in the past (it now names auxiliary `native_decide` axioms).
- **Alternative rejected:** a Python script over the pin files. It would only see what was pinned by hand.
- **Reason:** the manifest then says exactly what `#print axioms` says, from the same function. Motivated by [[decisions#Axiom-clean library]] and the new constraint *native_decide adds an axiom per use*.

### A declared list of main theorems

`trust/theorems.json` lists the main theorems: fully qualified name, package, a one-line claim, and the requirement they implement as `openspec:<capability>#<Requirement>`. It starts with:
- core: `LeanRDF.Cert.check_sound`, `checkQuery_sound`, `checkQuery_sound_rdf`, `checkQuery_sound_simple`, `checkClash_sound`, `checkClash_sound_rdfs`, `LeanRDF.Canon.canonical_iso`, `checkCountermodel_sound_simple`, `_rdf`, `_rdfs`, `checkCountermodel_consistent`;
- owl: `Derives.owl_sound`, `Derives.el_sound`, `checkClash_sound_owl`, `checkClash_explodes_owl`;
- sparql: `evalN_perm`, `runQuery_answer`;
- shacl: `validate_conforms`, `validate_sound`;
- statements: `decode_toRDF`, `toRDF_decode`, `criterion`, `kernel_greatest`;
- check: `checkRegime_sound`;
- gate: `admit_conforms`, `admit_derived`, `admit_consistent`, `reject_sound`, `checkModel_sound`.

The exact namespaces are taken from the existing pins when the file is written.

- **Alternative rejected:** every theorem of the library. Thousands of lemmas would bury the claims an auditor cares about.
- **Alternative rejected:** every theorem with an `implements` edge. Helper lemmas carry such edges too.
- **Reason:** the list is the project's claim, so it is written on purpose and reviewed. The `trust` job checks that every name resolves, so the list cannot go stale.

### native_decide found by its axioms

A declaration depends on `native_decide` when one of its axioms has the name component `_native` followed by `native_decide`. The generator scans every declaration of every project module, library and test, and lists those that do, with the module and the source position from the declaration ranges. When the line above the use has a `-- native: <reason>` comment (added by `shrink-trusted-base`), the reason is copied.

- **Alternative rejected:** `grep native_decide`. It counts comments and docstrings (five library docstrings mention it), and misses declarations that depend on a `native_decide` theorem indirectly.
- **Reason:** dependency through the axiom is the property that matters for trust. Motivated by the new constraint *native_decide adds an axiom per use*.

### Library code uses the three axioms only

For every declaration in a library module (not a test module) of the proven packages, the generator checks that its axioms are a subset of `propext`, `Classical.choice` and `Quot.sound`. Any other axiom fails the run: `sorryAx`, a `native_decide` axiom, or a user `axiom`.

- **Alternative rejected:** check only the main theorems. A helper lemma with `sorry` would be found only if a main theorem used it.
- **Reason:** this turns the rule of [[decisions#Axiom-clean library]] into a check of the whole library, not of 61 samples.

### A lock for the axiom part only

`trust/manifest.lock.json` holds the `theorems` and `nativeDecide` sections, sorted. The `trust` job regenerates them and fails on any difference, printing it. `leanrdf-trust manifest --update-lock` rewrites the lock. Digests, the commit and versions are not locked: they change with every commit.

- **Alternative rejected:** lock the whole manifest. Every commit would need a lock update.
- **Reason:** the lock makes a change of trust visible in review, as a diff of a small JSON file.

### Hand pins stay

The `#print axioms` pins in the test files are kept. The `trust` job checks that every pinned theorem is in the manifest's theorem list, with the same axioms.

- **Alternative rejected:** delete the pins and rely on the manifest. A package's own `lake test` would no longer catch an axiom change; only the `trust` job, which builds every package, would.
- **Reason:** the pins fail fast in the package that changed; the manifest gives the overview and catches what nobody pinned.

### Source digests per executable

For each trusted executable, the generator follows the imports of its root module (`CheckMain`, `SparqlMain`, the SHACL, statements and gate mains) within the project, and records each source file's path and `LeanRDF.Canon.sha256` of its contents, sorted by path. The executable's digest is the SHA-256 of the lines `<sha256>  <path>`, like `sha256sum` output. The manifest also records `lean-toolchain`, the SHA-256 of each `lake-manifest.json`, the git commit (from `GITHUB_SHA` or `git rev-parse HEAD`) and each package version.

- **Alternative rejected:** digests of the built binaries. They depend on the machine and the C compiler; reproducible builds are a separate F12 item.
- **Alternative rejected:** a digest of the whole repository. It would not say what a given executable contains.
- **Reason:** an auditor can rebuild from the listed sources and compare. The `trust` job cross-checks a sample of the file digests with `sha256sum`, so the unproven SHA-256 code is tested against coreutils. Constrained by [[constraints#SHA-256 (FIPS 180-4)]].

### A trust package above the proven packages

The generator is a new Lake package, `trust/` (`leanrdf-trust`), requiring the seven proven packages by path. It does not require `leanrdf-elpi`.

- **Alternative rejected:** put the generator in `check/`. `leanrdf-check` is the small trusted tool, and it would then require SPARQL, SHACL, statements and gate.
- **Reason:** follows [[decisions#Layers as packages in one repository]]. Motivated by [[constraints#Lake requires per package]]: only users of `leanrdf-trust` build all packages.

### Comparator configuration from the list

`leanrdf-trust comparator --out DIR` writes, per package, a `comparator.json` whose `theorem_names` are the `Challenge` copies (`<namespace>.Challenge.<name>`) of the theorems of `theorems.json` and `permitted_axioms` `propext`, `Quot.sound`, `Classical.choice`, in the format of `docs/perf-10x/paranoid/comparator/`. The challenge modules are still written by hand, since they copy a base statement.

- **Reason:** the comparator run and the manifest use one list of main theorems, so they cannot disagree on what is claimed.

## Constraints

- New: *native_decide adds an axiom per use*. On Lean 4.37.0-rc1 each `native_decide` adds `<decl>._native.native_decide.ax_<i>_<j>`. It constrains [[openspec:trust-manifest#native_decide dependencies]].
- [[constraints#Lean toolchain 4.37]] binds the format of those names and the `Lean.collectAxioms` API. A toolchain update must rerun the generator tests.
- [[constraints#Lake requires per package]] constrains *A trust package above the proven packages*.
- [[constraints#SHA-256 (FIPS 180-4)]] constrains [[openspec:trust-manifest#Trusted executables and source digests]].

## Risks / Trade-offs

- **Test libraries in another package.** The generator must import `Tests`, `OwlTests`, `SparqlTests`, `ShaclTests`, `StatementsTests`, `CheckTests` and `GateTests`, which Lake builds only on request. → The `trust` job builds them explicitly before running; module names are already distinct ([[decisions#Dependency-free core package]]).
- **Build time.** The job builds every package. → It reuses the caches of the package jobs and runs in parallel with them.
- **Auxiliary axiom names may change.** A new Lean version may name `native_decide` axioms differently, or go back to `Lean.ofReduceBool`. → The detector accepts both forms, and a generator test pins one known `native_decide` test theorem.
- **The list can be incomplete.** A new main theorem that nobody adds is not reported. → The library axiom check still covers it, and the review of a change that adds a soundness requirement asks for the list entry.

## Open Questions

- Should the manifest go into the release assets now? This change leaves `release` unchanged; the next release that bundles it can add the asset.
