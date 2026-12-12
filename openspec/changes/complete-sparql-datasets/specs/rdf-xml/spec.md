## ADDED Requirements

### Requirement: XML reader
`LeanRDF.Xml.parse src` SHALL read an XML 1.0 document into elements with namespace-resolved names, attributes and text, handling character and predefined entity references, CDATA, comments, processing instructions, `xml:lang`, `xml:base` and internal general entities of a `DOCTYPE`. It SHALL reject ill-formed XML, undeclared prefixes and external entities with a `ParseError` carrying the line and column. The core SHALL stay dependency-free.

#### Scenario: Entities from the internal subset
- **WHEN** a document with `<!DOCTYPE rdf:RDF [ <!ENTITY ex "http://example.org/"> ]>` and `rdf:about="&ex;a"` is read
- **THEN** the attribute value is `http://example.org/a`

#### Scenario: Ill-formed XML is rejected
- **WHEN** a document whose third line closes `</a>` inside an open `<b>` is read
- **THEN** the result is a `ParseError` reporting line 3

#### Scenario: External entities are rejected
- **WHEN** a document declares `<!ENTITY x SYSTEM "file:///etc/passwd">` and uses `&x;`
- **THEN** the result is a `ParseError`, and no file is read

### Requirement: RDF XML parsing
`LeanRDF.RdfXml.parse src base` SHALL build the graph of an RDF/XML document by the grammar of RDF 1.1 XML Syntax §7: node and property elements, `rdf:about`, `rdf:ID`, `rdf:nodeID`, typed nodes, property attributes, `rdf:resource`, `rdf:datatype`, `rdf:li`, reification by `rdf:ID`, and `rdf:parseType` `Resource`, `Literal` and `Collection`. IRIs SHALL be resolved by RFC 3986 §5.2 against `xml:base` or `base`.

#### Scenario: Typed node with property attributes
- **WHEN** `<ex:Person rdf:about="http://example.org/a" ex:name="A"/>` is parsed inside `rdf:RDF`
- **THEN** the graph is `ex:a rdf:type ex:Person` and `ex:a ex:name "A"`

#### Scenario: Collections
- **WHEN** a property element with `rdf:parseType="Collection"` holding two node elements is parsed
- **THEN** the object is an `rdf:first`/`rdf:rest` list of the two nodes ending in `rdf:nil`

#### Scenario: Duplicate rdf:ID is rejected
- **WHEN** two elements use `rdf:ID="x"` against the same base
- **THEN** the result is a `ParseError`

#### Scenario: Generated blank nodes avoid document labels
- **WHEN** a document uses `rdf:nodeID="genid1"` and an anonymous node element
- **THEN** the document's `_:genid1` is kept, and the anonymous node gets another label

### Requirement: RDF 1.2 additions to RDF XML
`RdfXml.parse` SHALL read the RDF 1.2 additions to RDF/XML: triple terms as objects, reifiers given by `rdf:annotation` or `rdf:annotationNodeID` on a property element, language-tagged literals with a base direction from `its:dir`, and the version announcement, read as a hint. Every RDF 1.1 RDF/XML document SHALL give the same graph as without these additions.

#### Scenario: An annotated property element
- **WHEN** a property element `ex:p` with `rdf:resource="http://example.org/b"` and `rdf:annotationNodeID="r"` is parsed on subject `ex:a`
- **THEN** the graph has `ex:a ex:p ex:b` and `_:r rdf:reifies <<( ex:a ex:p ex:b )>>`

#### Scenario: A directional literal
- **WHEN** `<ex:p xml:lang="ar" its:dir="rtl">مرحبا</ex:p>` is parsed
- **THEN** the object is a directional language-tagged string with tag `ar` and direction `rtl`

### Requirement: RDF XML W3C conformance
`lake test` SHALL run the W3C RDF 1.1 and RDF 1.2 RDF/XML suites vendored in `Tests/data/rdf-xml/` and `Tests/data/rdf12-rdf-xml/`: every positive test SHALL give a graph isomorphic to its expected N-Triples, and every negative test SHALL be rejected, unless a skip list names it with the reason `xml-c14n`. A listed test that passes SHALL fail the run.

#### Scenario: RDF 1.1 suite
- **WHEN** the RDF 1.1 RDF/XML manifest runs
- **THEN** every test not on the skip list passes, and the skip list has no passing test

#### Scenario: RDF 1.2 suite
- **WHEN** the RDF 1.2 RDF/XML manifest runs
- **THEN** every test not on the skip list passes, and the skip list has no passing test
