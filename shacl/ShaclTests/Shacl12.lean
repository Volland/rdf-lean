import LeanRDFShacl

/-! Scenarios of the SHACL 1.2 Core components (`shacl12-core`). Each is checked with both
validators, which must report the same components and values. -/

namespace LeanRDF.Shacl.Tests12

open LeanRDF Shacl Vocab

def ttl (src : String) : Graph :=
  (Turtle.parse ("@prefix ex: <http://example.org/> .\n@prefix sh: <http://www.w3.org/ns/shacl#> .\n" ++
    "@prefix rdf: <http://www.w3.org/1999/02/22-rdf-syntax-ns#> .\n" ++
    "@prefix rdfs: <http://www.w3.org/2000/01/rdf-schema#> .\n" ++
    "@prefix xsd: <http://www.w3.org/2001/XMLSchema#> .\n" ++ src)).toOption.getD (Graph.ofList [])

/-- The short name of a result's component, and its value. -/
private def brief (r : Result) : String × String :=
  (((r.component.val.splitOn "#").getLastD "").replace "ConstraintComponent" "",
   (r.value.map Term.toNTriples).getD "")

/-- Both validators report exactly these components and values, up to order. -/
def reports (shapes data : String) (expected : List (String × String)) : Bool :=
  let G := ttl data
  let SG := ttl shapes
  let same (rs : List Result) :=
    let got := rs.map brief
    got.length == expected.length && expected.all got.contains && got.all expected.contains
  (match readShapes SG with | .ok S => same (validate G S).results | .error _ => false) &&
  (match readSchema SG with | .ok σ => same (validateSchema G σ).results | .error _ => false)

/-- Both readers refuse the shapes graph, with a message that contains `what`. -/
def refused (src what : String) : Bool :=
  let hit (e : String) := (e.splitOn what).length > 1
  (match readShapes (ttl src) with | .error e => hit e | .ok _ => false) &&
  (match readSchema (ttl src) with | .error e => hit e | .ok _ => false)

private def ex (n : String) : String := s!"<http://example.org/{n}>"

/-! ## Unions of classes, datatypes and node kinds -/

-- @tg: verifies:: [[openspec:shacl12-core#Unions of classes, datatypes and node kinds#Either datatype is accepted]] {level: unit}
#guard reports "ex:S sh:targetNode \"a\", \"a\"@en, 1 ; sh:datatype ( xsd:string rdf:langString ) ." ""
  [("Datatype", "\"1\"^^<http://www.w3.org/2001/XMLSchema#integer>")]

-- @tg: verifies:: [[openspec:shacl12-core#Unions of classes, datatypes and node kinds#Class lists and class values differ]] {level: unit}
#guard reports "ex:S sh:targetNode ex:x ; sh:class ( ex:A ex:B ) ." "ex:x a ex:A ." []
#guard reports "ex:S sh:targetNode ex:x ; sh:class ex:A, ex:B ." "ex:x a ex:A ." [("Class", ex "x")]

#guard refused "ex:S sh:targetNode ex:x ; sh:nodeKind ( sh:IRIOrLiteral sh:BlankNode ) ." "a combined node kind"
#guard refused "ex:S sh:targetNode ex:x ; sh:class ( ex:A \"B\" ) ." "not an IRI"

/-! ## Root classes -/

-- @tg: verifies:: [[openspec:shacl12-core#Root classes#A class outside the hierarchy is reported]] {level: unit}
#guard reports "ex:S sh:targetNode ex:Animal, ex:Dog, ex:Plant ; sh:rootClass ex:Animal ."
  "ex:Dog rdfs:subClassOf ex:Mammal . ex:Mammal rdfs:subClassOf ex:Animal ."
  [("RootClass", ex "Plant")]

/-! ## Triple terms and base directions -/

private def reified : String := "ex:r rdf:reifies <<( ex:a ex:p ex:b )>> . ex:q ex:p ex:i, _:n, \"l\" ."

-- @tg: verifies:: [[openspec:shacl-core#Triple terms in validation#nodeKind TripleTerm accepts only triple terms]] {level: unit}
#guard reports "ex:S sh:targetNode ex:r ; sh:property [ sh:path rdf:reifies ; sh:nodeKind sh:TripleTerm ] ."
  reified []
#guard reports "ex:S sh:targetNode ex:i, \"l\" ; sh:nodeKind sh:TripleTerm ." reified
  [("NodeKind", ex "i"), ("NodeKind", "\"l\"")]

-- @tg: verifies:: [[openspec:shacl12-core#Unique languages with base direction#Directions are distinct]] {level: unit}
#guard reports "ex:S sh:targetNode ex:a ; sh:property [ sh:path ex:p ; sh:uniqueLang true ] ."
  "ex:a ex:p \"A\"@ar, \"A\"@ar--ltr, \"A\"@ar--rtl ." []
#guard reports "ex:S sh:targetNode ex:a ; sh:property [ sh:path ex:p ; sh:uniqueLang true ] ."
  "ex:a ex:p \"A\"@ar--ltr, \"B\"@ar--ltr ." [("UniqueLang", "")]

/-! ## Property pairs over paths -/

-- @tg: verifies:: [[openspec:shacl12-core#Property pairs over paths#Equals follows a path]] {level: unit}
#guard reports "ex:S sh:targetNode ex:a ; sh:property [ sh:path ex:managerName ; sh:equals ( ex:manager ex:name ) ] ."
  "ex:a ex:managerName \"Ann\" ; ex:manager ex:m . ex:m ex:name \"Ann\", \"Bo\" ." [("Equals", "\"Bo\"")]

-- @tg: verifies:: [[openspec:shacl12-core#Property pairs over paths#Subset of a property]] {level: unit}
#guard reports "ex:S sh:targetNode ex:a ; sh:property [ sh:path ex:primaryEmail ; sh:subsetOf ex:email ] ."
  "ex:a ex:primaryEmail ex:x, ex:y ; ex:email ex:x ." [("SubsetOf", ex "y")]

end LeanRDF.Shacl.Tests12
