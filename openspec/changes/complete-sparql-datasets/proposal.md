## Why

The proven SPARQL evaluator answers a query over a given `Dataset`. `runQuery_answer D q` holds for every `D`. A query's own dataset clauses, `FROM` and `FROM NAMED` (SPARQL 1.1 §13.2), are handled outside the proof today:
- `execute` builds the dataset in a loop over a loader. No definition says which dataset §13.2 asks for, and no theorem says that `execute` builds it.
- `leanrdf-sparql query` passes no loader, so any query with `FROM` fails with `no loader`.
- `scripts/sparql-diff.sh` skips every query with a dataset clause. `sparql/diff-report.md` lists 14 tests as "not compared": 4 for a `FROM` clause (`bindings/graph-from-named-1`, `-2`, `-3`, `construct/constructwhere04`) and 10 subqueries whose data is RDF/XML (`subquery/subquery01` to `subquery10`).
- The same 10 subqueries are the whole W3C skip list (`sparql/SparqlTests/data/skip.txt`, reason `rdfxml`), because LeanRDF reads no RDF/XML.

This change defines the dataset of a query by §13.2 and proves that the evaluator answers over it. It loads `FROM` graphs from the command line, and adds an RDF/XML reader. After it, every W3C SPARQL 1.1 evaluation test runs, and every one is compared with oxilite.

## What Changes

- `queryDataset D clauses graphs` (new): a pure function, apart from loading, that builds the dataset of §13.2:
  - with no clauses, it is `D`;
  - otherwise, the default graph is the RDF merge of the `FROM` graphs, each renamed apart with `renameApart k`;
  - the named graphs are the `FROM NAMED` graphs, by IRI, each once;
  - with only `FROM NAMED`, the default graph is empty.
- Theorems about it: `queryDataset_nil`, `mem_defaultGraph_queryDataset`, `mem_namedGraph_queryDataset`, `mem_graphNames_queryDataset`, `namedGraph_queryDataset_iso` and `renameApart_injective`.
- `execute` is split into an IO step, which loads the clauses' graphs, and a pure step, `executeRows`, which builds `queryDataset` and runs `Eval.runQuery` on it. New theorem `executeRows_answer`: the rows satisfy `Spec.Answer (queryDataset D sq.dataset graphs) q`.
- `leanrdf-sparql query` resolves a `FROM` or `FROM NAMED` IRI first as a named graph of the `--location` dataset, as oxilite does, and then as a `file:` IRI read by extension. Any other IRI is an input error, exit 3. There is no network access.
- A new RDF/XML reader in the core package, `LeanRDF.RdfXml.parse src base` (new), on a new namespace-aware XML reader, `LeanRDF.Xml` (new). It follows the RDF 1.1 XML Syntax grammar (§7), with the RDF 1.2 additions, and is checked on the W3C RDF/XML suites vendored in `Tests/data/rdf-xml/` and `Tests/data/rdf12-rdf-xml/`.
- The W3C SPARQL run reads `.rdf` data and results with it. The `rdfxml` skip reason is removed, and the skip list becomes empty.
- The differential run compares `FROM` queries by loading their graphs into the oxilite store as named graphs. It compares RDF/XML tests through the new reader. `sparql/diff-report.md` is regenerated.

## Capabilities

### New Capabilities

- `rdf-xml`: the XML reader, RDF/XML parsing by the RDF 1.1 grammar with the RDF 1.2 additions, and W3C conformance.

### Modified Capabilities

- `sparql-algebra`: the dataset of a query and the evaluator theorem over it.
- `sparql-syntax`: the command line loads `FROM` graphs and RDF/XML, the W3C run has no `rdfxml` skip reason, and the differential run compares every evaluation test.

## Impact

**Roadmap:** Ontology/verification track, item V6. No dependency on other changes in this track. `add-differential-testing` (V5) fuzzes the parsers against oxilite. If it lands after this change, it should add RDF/XML to its list.

**Code:**
- core: `LeanRDF/Parse/Xml/Reader.lean` (new), `LeanRDF/Parse/RdfXml/Parser.lean` (new), `LeanRDF.lean` imports, `Tests/RdfXml/{Parse,W3C,W3C12}.lean` (new), `Tests/data/rdf-xml/`, `Tests/data/rdf12-rdf-xml/` (vendored, with their licence);
- sparql: `LeanRDFSparql/Dataset.lean` (new: `renameApart`, `queryDataset` and its theorems), `Run.lean` (`loadGraphs`, `executeRows`, `execute`, `loadDataset` with `.rdf`, the loader of `runCommand`), `SparqlTests/Algebra.lean` (pinned axioms), `SparqlTests/Datasets.lean` (new), `SparqlTests/W3C.lean`, `SparqlTests/data/skip.txt`;
- `scripts/SparqlDiff.lean`, `sparql/diff-report.md`;
- docs: `site/content/docs/sparql.md` (no longer "not supported: loading `FROM` graphs from the command line"), `site/content/docs/testing.md`, the V6 row of `docs/ROADMAP.md`.

**tg.md sections touched:**
- binding decisions: [[decisions#A proven reference evaluator for SPARQL]], [[decisions#SPARQL syntax, extensions and the W3C suite]], [[decisions#Dependency-free core package]], [[decisions#Recursive-descent N-Triples parser]], [[decisions#LeanRDF is the proof layer for oxilite]], [[decisions#Axiom-clean library]];
- binding constraints: [[constraints#SPARQL algebra]], [[constraints#SPARQL grammar]], [[constraints#RFC 3986 reference resolution]], [[constraints#Lake requires per package]];
- amended decisions: [[decisions#SPARQL syntax, extensions and the W3C suite]] (no skips, every test compared) and [[decisions#W3C inconsistency tests selected by the clash search]], whose "LeanRDF reads no RDF/XML" no longer holds;
- new decisions: *The dataset of a query is a pure function*, *FROM resolves in the store first, then in files*, *RDF/XML in the core package on its own XML reader*;
- new constraints: *SPARQL datasets* (SPARQL 1.1 §13), *RDF/XML grammar* (RDF 1.1 XML Syntax §7, RDF 1.2 XML Syntax), *XML 1.0 and Namespaces in XML*;
- new simplification: *XML literals without full exclusive canonicalization*, if any W3C `parseType="Literal"` test needs more than the subset implemented.

**Requirements:**
- added: [[openspec:sparql-algebra#Query datasets]], [[openspec:sparql-algebra#Evaluator over the query dataset]], [[openspec:rdf-xml#XML reader]], [[openspec:rdf-xml#RDF XML parsing]], [[openspec:rdf-xml#RDF 1.2 additions to RDF XML]], [[openspec:rdf-xml#RDF XML W3C conformance]];
- modified: [[openspec:sparql-syntax#SPARQL command line]], [[openspec:sparql-syntax#SPARQL W3C conformance]], [[openspec:sparql-syntax#Differential run against oxilite]];
- unchanged and relied on: [[openspec:sparql-algebra#Proven evaluator]] (`runQuery_answer`), [[openspec:turtle#IRI resolution]].
