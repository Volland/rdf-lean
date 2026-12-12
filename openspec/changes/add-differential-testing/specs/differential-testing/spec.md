## ADDED Requirements

### Requirement: Seeded generation
The fuzzer SHALL draw every random choice from SplitMix64. Case `k` of a run with seed `s` SHALL depend only on `s`, `k`, the format and the generator version, and SHALL be the same on every platform. Every failure report SHALL give the seed, the case number, the format and the generator version.

#### Scenario: A case reruns by itself
- **WHEN** case 4,000 of seed `0x1EAF` for Turtle is generated in a full run and again with `--case 4000`
- **THEN** both documents are byte-identical

#### Scenario: The generator is fixed
- **WHEN** the first three SplitMix64 outputs for seed 0 are computed
- **THEN** they equal the published reference values of SplitMix64

### Requirement: Parser self-consistency
For every generated or mutated N-Triples, N-Quads, Turtle and TriG document that LeanRDF parses, serializing the graph or dataset with `Dataset.toNQuads` and parsing the result with `NQuads.parse` SHALL give a dataset with the same `toList`. Every LeanRDF parse SHALL end without an uncaught exception within 5 seconds, and every parse error SHALL carry a line and column.

#### Scenario: Turtle round-trips through N-Quads
- **WHEN** 1,000 generated Turtle documents with seed `0x1EAF` are parsed, serialized and parsed again
- **THEN** every accepted document gives the same `toList` twice, and every rejected one has a positioned error

### Requirement: Document differential against oxilite
For each generated or mutated N-Triples, N-Quads, Turtle and TriG case, the fuzzer SHALL load the document into a fresh oxilite store and read back every quad. Both engines SHALL agree on acceptance, and when both accept, the RDFC-1.0 canonical N-Quads of the two datasets SHALL be equal. A disagreement SHALL fail the run unless its minimized case is in `fuzz/known-differences.tsv`.

#### Scenario: Equal datasets up to blank-node labels
- **WHEN** both engines parse `_:a <http://e/p> _:b . _:b <http://e/p> _:a .`
- **THEN** their canonical N-Quads are equal, and the case passes

#### Scenario: A one-sided rejection fails the run
- **WHEN** LeanRDF rejects a generated document that oxilite loads, and its minimized case is not in `known-differences.tsv`
- **THEN** the run fails and reports the seed, the case, the minimized document and both outcomes

#### Scenario: A classified difference passes
- **WHEN** the minimized case of a disagreement is in `known-differences.tsv` with the class `oxilite-difference`
- **THEN** the run passes and lists it under classified differences in the report

### Requirement: SPARQL differential against oxilite
For each generated or mutated query, `parseQuery` and oxilite on an empty store SHALL agree on whether it parses. For an accepted `SELECT` query without `FROM` or `SERVICE`, the answers of `leanrdf-sparql` and oxilite on a generated dataset SHALL be equal as multisets up to blank-node renaming, as sequences under `ORDER BY`.

#### Scenario: A property path query agrees
- **WHEN** a generated query `SELECT ?x ?y WHERE { ?x <http://e/p>+ ?y }` runs on a generated chain
- **THEN** both engines give the same multiset of answers

#### Scenario: Non-parse errors are not compared
- **WHEN** oxilite fails a query with an error that is not a parse error
- **THEN** the case is reported as `oxilite-error` and does not fail the run

### Requirement: Certificate mutation
The fuzzer SHALL run `leanrdf-check` in process on generated certificates, each of which SHALL exit 0, and on structural mutants built to be rejected, each of which SHALL exit 2: a fact not in the graph, a forward premise, an unknown rule, a goal that is not a node, a conclusion with a fresh IRI, and a changed envelope digest.

#### Scenario: A forward premise is rejected
- **WHEN** a generated certificate has a node's premise changed to its own id
- **THEN** `leanrdf-check` exits 2

#### Scenario: A changed digest is rejected
- **WHEN** one hex digit of a version-2 certificate's `graph` digest is changed
- **THEN** `leanrdf-check` exits 2 with `envelope: graph digest mismatch`

#### Scenario: Generated certificates are accepted
- **WHEN** 500 certificates are generated from the chain templates with seed `0x1EAF`
- **THEN** `leanrdf-check` exits 0 on every one

### Requirement: Reader strictness
For byte mutants of recorded query certificates, `leanrdf-check` SHALL exit 0, 2 or 3, within 5 seconds, with at most 64 KiB of output. When it exits 0, Python's `json.loads`, rejecting `NaN`, `Infinity` and duplicate keys, SHALL accept the bytes, and `checkQuery` on `Certificate.parse` of the bytes SHALL accept.

#### Scenario: Truncated JSON is an input error
- **WHEN** a recorded certificate is cut in the middle of a string
- **THEN** `leanrdf-check` exits 3

#### Scenario: Non-JSON accepted by the reader fails the run
- **WHEN** a byte mutant that `json.loads` rejects is accepted by `leanrdf-check`
- **THEN** the run fails and reports the bytes and both outcomes

### Requirement: Minimized regression corpus
Each failure SHALL be minimized by delta debugging that keeps the same oracle and outcome pair, and written to `fuzz/corpus/<format>/` with its SHA-256, seed, case, oracle and each engine's outcome. `lake test` in `fuzz/` SHALL replay every corpus case without oxilite and fail when LeanRDF's outcome differs from the recorded one.

#### Scenario: A fixed bug stays fixed
- **WHEN** a corpus case recorded as a LeanRDF bug, fixed since, is replayed after the fix
- **THEN** its recorded expected outcome is the fixed one, and replay passes without oxilite

### Requirement: Fuzzing CI budget
A `fuzz` CI job SHALL run on every push and pull request without oxilite: corpus replay, 1,000 self-consistency cases per document format and 2,000 certificate cases with seed `0x1EAF`, within 15 minutes. A weekly workflow SHALL build oxilite at `fuzz/OXILITE_REV` and run 500 cases per format with the seed of the ISO week, within 60 minutes, as a check that is not required.

#### Scenario: The push job is deterministic
- **WHEN** the `fuzz` job runs twice on the same commit
- **THEN** both runs generate the same cases and give the same result

#### Scenario: The weekly run uploads its report
- **WHEN** the weekly workflow finishes
- **THEN** it uploads the report with the seed, the counts per format and oracle, every disagreement and the minimized cases

### Requirement: Fuzz command line
`lake exe leanrdf-fuzz` SHALL provide `parsers --oxilite PATH`, `certs` and `replay`, with `--seed S`, `--cases N`, `--format nt|nq|ttl|trig|rq`, `--case K` and `--exclude PRODUCTION`. It SHALL exit 0 when no unclassified failure is found and 1 otherwise. `scripts/fuzz.sh OXILITE` SHALL run `parsers` and `certs` with the same options.

#### Scenario: One case from a report
- **WHEN** `leanrdf-fuzz parsers --oxilite ox --seed 202650 --format trig --case 17` runs
- **THEN** it generates exactly case 17, compares it, and prints both outcomes
