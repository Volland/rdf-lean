## Context

- `SQuery.dataset : List (Bool × IRI)` holds the parsed dataset clauses, with `true` for `FROM NAMED`. `datasetClauses` in `Parser.lean` reads them.
- `execute D sq load` in `sparql/LeanRDFSparql/Run.lean` replaces `D` when `sq.dataset` is not empty. It loads each IRI, renames the blank nodes of the `k`-th graph with the prefix `g{k}_` (`renameBNodes`), and adds the triples as quads, in the default graph for `FROM` and in graph `i` for `FROM NAMED`. It then runs `Eval.runQuery` on the result. The loop has no specification. A repeated `FROM NAMED` IRI gives a named graph that holds two renamed copies.
- `runQuery_answer D q : Spec.Answer D q (Eval.runQuery D q)` holds for every dataset `D`. `Spec.evalN` reads the default graph through `D.defaultGraph`, and `GRAPH` through `D.graphNames` and `D.namedGraph`, defined in `LeanRDF/Core/Dataset.lean`.
- `runCommand` calls `execute D sq` with the default loader, which fails with `no loader`.
- `SparqlTests/W3C.lean` already runs the `FROM` tests through a loader: graphs from the test's own data first, then local files. `parseGraph` and `readExpected` return `.error "rdfxml"` for `.rdf` files.
- `scripts/SparqlDiff.lean` returns "not compared" for any query with dataset clauses, and for any test with RDF/XML data.
- The core package holds N-Triples, N-Quads, Turtle and TriG under `LeanRDF/Parse/`. They are hand-written recursive-descent parsers, with positions in errors and no dependencies. `LeanRDF.Turtle.resolve` implements RFC 3986 §5.2. `leanrdf-sparql` has its own small XML reader (`XmlNode` in `Results.lean`) for SPARQL XML results. It has no namespaces and no DTD.

## Goals / Non-Goals

**Goals:**
- §13.2 is a definition, and the evaluator theorem covers the dataset that a query's clauses name.
- Every W3C SPARQL 1.1 evaluation test runs, with an empty skip list, and every one is compared with oxilite.
- An RDF/XML reader that passes the W3C RDF/XML suites, so that later work (the OWL 2 test suite, `leanrdf-check`, `leanrdf-shacl`) can read RDF/XML too.

**Non-Goals:**
- Fetching graphs over the network. The command line reads the store and local files only.
- Proofs about the RDF/XML or XML parsers. Like the other parsers, they are tested, not proven ([[decisions#Recursive-descent N-Triples parser]]).
- RDF/XML output.
- Moving `Results.lean`'s XML reader onto the new core reader. That is possible later, and is not needed here.
- `.rdf` input in `leanrdf-check`, `leanrdf-shacl` and `leanrdf-gate`, and running the OWL 2 RDF/XML test suite directly. Both are follow-ups that this change enables.

## Decisions

### The dataset of a query is a pure function

Loading and building are split. `loadGraphs : (IRI → IO (Except String Graph)) → List (Bool × IRI) → IO (Except String (List (IRI × Graph)))` reads each distinct IRI once. Then a pure function builds the dataset:

```lean
-- new, sparql/LeanRDFSparql/Dataset.lean
def renameApart (k : Nat) (b : BlankNode) : BlankNode := ⟨s!"g{k}_" ++ b.label⟩
def queryDataset (D : Dataset) (cl : List (Bool × IRI)) (gs : List (IRI × Graph)) : Dataset
theorem queryDataset_nil : queryDataset D [] gs = D
theorem renameApart_injective : renameApart k b = renameApart k' b' → k = k' ∧ b = b'
-- default graph: the merge of the FROM graphs, the k-th distinct FROM IRI renamed with k
theorem mem_defaultGraph_queryDataset (h : cl ≠ []) :
    t ∈ (queryDataset D cl gs).defaultGraph ↔
      ∃ k i g, (fromIris cl)[k]? = some i ∧ gs.lookup i = some g ∧
        ∃ u ∈ g, t = u.renameBNodes (renameApart k)
theorem mem_graphNames_queryDataset (h : cl ≠ []) :
    n ∈ (queryDataset D cl gs).graphNames ↔ ∃ i, n = .iri i ∧ i ∈ namedIris cl ∧ gs.lookup i ≠ none
theorem mem_namedGraph_queryDataset (h : cl ≠ []) (hi : i ∈ namedIris cl) (hg : gs.lookup i = some g) :
    t ∈ (queryDataset D cl gs).namedGraph (.iri i) ↔ ∃ u ∈ g, t = u.renameBNodes (renameApart (named index of i))
theorem namedGraph_queryDataset_iso (h : cl ≠ []) (hi : i ∈ namedIris cl) (hg : gs.lookup i = some g) :
    Graph.Iso ((queryDataset D cl gs).namedGraph (.iri i)) g
```

`fromIris cl` and `namedIris cl` (new) are the distinct `FROM` and `FROM NAMED` IRIs, in order. Named graphs are renamed with indices after the `FROM` ones, so no two graphs share a blank node.

Then `executeRows` (new) is the pure part of `execute`, and its theorem covers the query's own dataset:

```lean
def executeRows (D : Dataset) (sq : SQuery) (gs : List (IRI × Graph)) (q : Query) : List Mapping :=
  Eval.runQuery (queryDataset D sq.dataset gs) q
theorem executeRows_answer (h : sq.toAlgebra = .ok q) :
    Spec.Answer (queryDataset D sq.dataset gs) q (executeRows D sq gs q)
```

`executeRows_answer` is `runQuery_answer` at the dataset `queryDataset D sq.dataset gs`. Its value is that the dataset is now a definition with membership theorems that match §13.2 line by line, instead of a loop.

- **Alternative rejected:** state the theorem over `execute` with an IO loader. Lean theorems cannot speak about `IO` results. The loader stays untrusted, like every parser.
- **Alternative rejected:** keep renaming by clause position `k` over all clauses. A repeated IRI then gives two copies. For `FROM NAMED` this breaks "one graph per name" (§13.2.2), and `namedGraph_queryDataset_iso` would be false.
- **Reason:** what the evaluator answers over is then a definition checked against §13.2, and the answer is a theorem about it. Motivated by [[decisions#A proven reference evaluator for SPARQL]] and [[constraints#SPARQL algebra]], and by the new constraint *SPARQL datasets*.

### FROM resolves in the store first, then in files

The command line's loader, for an IRI `i` of a dataset clause:
1. if the `--location` dataset has a named graph `i`, it uses it;
2. otherwise, if `i` is a `file:` IRI, it reads that file by extension (`.nt`, `.ttl`, `.rdf`; the default graph of `.nq` and `.trig`);
3. otherwise, it is an input error, exit 3, naming the IRI.

Relative IRIs in `FROM` are resolved against the query's base, which is `file://` plus the `--location` path. That is how `construct/constructwhere04` (`FROM <data.ttl>`) finds its file.

- **Alternative rejected:** dereference `http:` IRIs. It adds network access, and so non-determinism, to a reference tool, and the core has no HTTP client.
- **Alternative rejected:** files only. oxilite (Oxigraph) resolves `FROM` against the graphs of its store. The differential run needs both engines to read the same graphs.
- **Reason:** step 1 matches oxilite, step 2 matches the W3C harness, and step 3 keeps the tool offline. Motivated by [[decisions#LeanRDF is the proof layer for oxilite]].

The differential run loads each `FROM` and `FROM NAMED` file into the oxilite store as a named graph with its IRI, beside the test's data. Both engines then see the same store. The report's note column says when a test's graphs were loaded this way, since an oxilite difference may come from that setup.

### RDF/XML in the core package on its own XML reader

`LeanRDF.Xml` (new, `LeanRDF/Parse/Xml/Reader.lean`) reads XML 1.0 documents into elements with resolved namespace names. It handles:
- attributes, character and predefined entity references, CDATA, comments and processing instructions;
- `xml:lang` and `xml:base`;
- a `DOCTYPE` with internal general entity declarations, which RDF/XML files often use for namespace IRIs.

External entities and external DTD subsets are rejected.

`LeanRDF.RdfXml.parse src base` (new, `LeanRDF/Parse/RdfXml/Parser.lean`) builds a graph by the grammar of RDF 1.1 XML Syntax §7:
- node elements, `rdf:about`, `rdf:ID`, `rdf:nodeID`, typed nodes and property attributes;
- `rdf:resource`, `rdf:datatype`, `rdf:li`, and reification by `rdf:ID` on a property element;
- `rdf:parseType` `Resource`, `Literal` and `Collection`;
- the RDF 1.2 additions: triple terms, `rdf:annotation` and `rdf:annotationNodeID` for reifiers, base direction with `its:dir`, and the version announcement, read as a hint as in Turtle.

IRIs are resolved with `LeanRDF.Turtle.resolve`, and literals are built with the Core smart constructors. Generated blank nodes avoid document labels, as in Turtle. Errors carry line and column. The XML literal of `parseType="Literal"` is written by the exclusive canonicalization needed by the W3C tests. A test that needs more is skipped with the reason `xml-c14n` and recorded as a simplification.

- **Alternative rejected:** put the reader in `leanrdf-sparql`, beside its XML results reader. The OWL 2 test suite is RDF/XML ([[decisions#W3C inconsistency tests selected by the clash search]] converts it offline for this reason), and `leanrdf-owl` does not require `leanrdf-sparql`.
- **Alternative rejected:** a new package `leanrdf-rdfxml`. It would be one more lakefile for a parser of the same kind as the four in core, and every user would need another `require` ([[constraints#Lake requires per package]]).
- **Alternative rejected:** bind an external XML library. It would break [[decisions#Dependency-free core package]].
- **Reason:** RDF/XML is an RDF concrete syntax like N-Triples, Turtle and TriG, which the core holds under `Parse`. A hand-written XML reader keeps the core free of dependencies. Motivated by [[decisions#Dependency-free core package]] and [[decisions#Recursive-descent N-Triples parser]].

## Constraints

- New Constraint *SPARQL datasets*: SPARQL 1.1 Query §13 and §13.2. The default graph is the RDF merge of the `FROM` graphs, or empty when only `FROM NAMED` is given. The named graphs are the `FROM NAMED` graphs, one per IRI. Dataset clauses replace the service's dataset. It constrains [[openspec:sparql-algebra#Query datasets]] `{strength: must}`.
- New Constraint *RDF/XML grammar*: RDF 1.1 XML Syntax (W3C Recommendation, 25 February 2014) §2 and §7, and RDF 1.2 XML Syntax. It constrains [[openspec:rdf-xml#RDF XML parsing]] and [[openspec:rdf-xml#RDF 1.2 additions to RDF XML]] `{strength: must}`.
- New Constraint *XML 1.0 and Namespaces in XML*: XML 1.0 (Fifth Edition) §2 to §4, and Namespaces in XML 1.0. It constrains [[openspec:rdf-xml#XML reader]] `{strength: must}`.
- [[constraints#RFC 3986 reference resolution]] binds `xml:base`, `rdf:about`, `rdf:resource` and relative `FROM` IRIs.
- [[constraints#SPARQL algebra]] binds the evaluator, which is unchanged.

## Risks / Trade-offs

- **RDF/XML is a large grammar.** `rdf:ID` uniqueness, the reserved names, `rdf:li` numbering and the XML-literal canonicalization each have W3C negative tests. → The suite is vendored and run on every `lake test`, as for Turtle. A failure is either fixed or skipped with a named reason.
- **The RDF 1.2 XML additions may change.** → The RDF 1.2 suite is vendored at a fixed commit, and the requirement names that suite, not a draft.
- **oxilite differences from the setup.** Loading `FROM` files as named graphs is our choice for the run, not a W3C rule. → The report says how each such test was loaded, and a difference is a lead, as [[decisions#SPARQL syntax, extensions and the W3C suite]] already states.
- **A theorem that is close to its definition.** `executeRows_answer` is short, because the proof is in `runQuery_answer`. → The membership theorems carry the new content, and the scenarios test them on the W3C `FROM` cases.

## Open Questions

- The exact list of RDF 1.2 XML Syntax additions should be read from the version of the specification that is current when this is implemented, together with its test suite.
- Whether the four `FROM` tests show oxilite differences once compared. If they do, the differences are leads for oxilite, not changes to this design.
