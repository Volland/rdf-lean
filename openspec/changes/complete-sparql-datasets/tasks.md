## 1. XML and RDF/XML in the core

- [ ] 1.1 `LeanRDF/Parse/Xml/Reader.lean` (new): `LeanRDF.Xml.parse`, namespace resolution, entity and character references, CDATA, comments, processing instructions, internal `DOCTYPE` entities, rejection of external entities, line and column in errors; no new `require`; annotate with `@tg: implements:: [[openspec:rdf-xml#XML reader]]`
- [ ] 1.2 `LeanRDF/Parse/RdfXml/Parser.lean` (new): `LeanRDF.RdfXml.parse src base` by RDF 1.1 XML Syntax §7, IRIs through `LeanRDF.Turtle.resolve`, literals through the Core smart constructors, generated blank nodes that avoid document labels, `rdf:ID` uniqueness, and the XML-literal canonicalization needed by the suite; annotate `[[openspec:rdf-xml#RDF XML parsing]]`
- [ ] 1.3 The RDF 1.2 additions (triple terms, `rdf:annotation`, `rdf:annotationNodeID`, `its:dir`, the version announcement), checked against the RDF 1.2 XML Syntax current at implementation time; annotate `[[openspec:rdf-xml#RDF 1.2 additions to RDF XML]]`
- [ ] 1.4 Vendor the W3C RDF 1.1 and RDF 1.2 RDF/XML suites in `Tests/data/rdf-xml/` and `Tests/data/rdf12-rdf-xml/` with their licence and index (`scripts/w3c-index.py`); `Tests/RdfXml/W3C.lean` and `W3C12.lean` with a skip list allowing only `xml-c14n`; annotate `[[openspec:rdf-xml#RDF XML W3C conformance]]`

## 2. Query datasets

- [ ] 2.1 `sparql/LeanRDFSparql/Dataset.lean` (new): `renameApart`, `fromIris`, `namedIris`, `queryDataset`; annotate `[[openspec:sparql-algebra#Query datasets]]`
- [ ] 2.2 `queryDataset_nil`, `renameApart_injective`, `mem_defaultGraph_queryDataset`, `mem_graphNames_queryDataset`, `mem_namedGraph_queryDataset`, `namedGraph_queryDataset_iso` (through `Graph.Iso` with the injective renaming); annotate `[[openspec:sparql-algebra#Query datasets]]`
- [ ] 2.3 `Run.lean`: `loadGraphs`, `executeRows`, `execute` as load-then-`executeRows`; `executeRows_answer` from `runQuery_answer`; annotate `[[openspec:sparql-algebra#Evaluator over the query dataset]]`

## 3. Command line, W3C run and differential run

- [ ] 3.1 `Run.lean`: `loadDataset` reads `.rdf`; the loader of `runCommand` resolves a clause IRI against the store's named graphs, then `file:` IRIs by extension, and otherwise fails with exit 3; annotate `[[openspec:sparql-syntax#SPARQL command line]]`
- [ ] 3.2 `SparqlTests/W3C.lean`: `parseGraph` and `readExpected` read `.rdf` with `RdfXml.parse`; remove `rdfxml` from `allowedReasons` and the ten lines from `data/skip.txt`; annotate `[[openspec:sparql-syntax#SPARQL W3C conformance]]`
- [ ] 3.3 `scripts/SparqlDiff.lean`: load dataset-clause graphs into the oxilite store as named graphs, read RDF/XML data, drop both "not compared" exits; regenerate `sparql/diff-report.md` with oxilite; annotate `[[openspec:sparql-syntax#Differential run against oxilite]]`

## 4. Tests

- [ ] 4.1 `Tests/RdfXml/Parse.lean` (new): one test per scenario of `XML reader`, `RDF XML parsing` and `RDF 1.2 additions to RDF XML`, each with `@tg: verifies:: [[openspec:rdf-xml#<Requirement>#<Scenario>]]` directly above it; annotate the two W3C runs with the scenarios of `[[openspec:rdf-xml#RDF XML W3C conformance]]`
- [ ] 4.2 `sparql/SparqlTests/Datasets.lean` (new): one test per scenario of `Query datasets` and `Evaluator over the query dataset`, with `@tg: verifies:: [[openspec:sparql-algebra#<Requirement>#<Scenario>]]`
- [ ] 4.3 `SparqlTests/Algebra.lean`: pin with `#guard_msgs` the axioms of `queryDataset_nil`, `renameApart_injective`, `mem_defaultGraph_queryDataset`, `mem_graphNames_queryDataset`, `mem_namedGraph_queryDataset`, `namedGraph_queryDataset_iso` and `executeRows_answer`, beside `runQuery_answer`; annotate the two axiom scenarios
- [ ] 4.4 Command-line tests for `FROM` a file, `FROM` a store graph, a remote `FROM` (exit 3) and RDF/XML data; the W3C subquery scenario; the report scenarios; each with `@tg: verifies:: [[openspec:sparql-syntax#<Requirement>#<Scenario>]]`

## 5. tg.md and docs

- [ ] 5.1 Record the decisions *The dataset of a query is a pure function*, *FROM resolves in the store first, then in files* and *RDF/XML in the core package on its own XML reader* in `tg.md/decisions.md`, with `- motivated_by::` edges to [[decisions#A proven reference evaluator for SPARQL]], [[decisions#LeanRDF is the proof layer for oxilite]], [[decisions#Dependency-free core package]], [[decisions#Recursive-descent N-Triples parser]] and [[constraints#SPARQL algebra]], and `- introduced_by::` the change
- [ ] 5.2 Add the Constraints *SPARQL datasets*, *RDF/XML grammar* and *XML 1.0 and Namespaces in XML* to `tg.md/constraints.md`, each with `source:` and `- constrains::` edges to the requirements named in the design
- [ ] 5.3 Update [[decisions#SPARQL syntax, extensions and the W3C suite]] (no skips, every test compared, new counts) and [[decisions#W3C inconsistency tests selected by the clash search]] (LeanRDF now reads RDF/XML; the offline conversion stays until a follow-up), each with `- changed_by::` the change
- [ ] 5.4 `tg.md/simplifications.md`: no section is removed, since none records `FROM` or RDF/XML; add *XML literals without full exclusive canonicalization* (`source:: RDF 1.1 XML Syntax §7.2.17`, `impact:: scope`, `- deviates_from::` the *RDF/XML grammar* constraint) only if a W3C test is skipped with `xml-c14n`
- [ ] 5.5 Add a section on RDF/XML to the file that explains the parsers, with `rdf-xml` in its `openspec:` frontmatter; add `complete-sparql-datasets` to `tg.md/changes.md`; update `site/content/docs/sparql.md`, `site/content/docs/testing.md` and the V6 row of `docs/ROADMAP.md`
- [ ] 5.6 Run `tg check`, `tg ontology check`, `tg trace rdf-xml --gaps`, `tg trace sparql-algebra --gaps` and `tg trace sparql-syntax --gaps`, and close every gap
