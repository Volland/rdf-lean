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

/-! ## List components -/

private def lists (component : String) : String := s!"ex:S sh:targetNode ex:l ; {component} ."

-- @tg: verifies:: [[openspec:shacl12-core#List components#The empty list has length zero]] {level: unit}
#guard reports "ex:S sh:targetNode rdf:nil ; sh:minListLength 1 ." ""
  [("MinListLength", "<http://www.w3.org/1999/02/22-rdf-syntax-ns#nil>")]
#guard reports "ex:S sh:targetNode rdf:nil ; sh:maxListLength 0 ." "" []

-- @tg: verifies:: [[openspec:shacl12-core#List components#A cyclic or branching list is not a list]] {level: unit}
#guard reports (lists "sh:minListLength 0") "ex:l rdf:first 1 ; rdf:rest ex:l ." [("MinListLength", ex "l")]
#guard reports (lists "sh:uniqueMembers false")
  "ex:l rdf:first 1, 2 ; rdf:rest rdf:nil ." [("UniqueMembers", ex "l")]
#guard reports (lists "sh:uniqueMembers false") "ex:l rdf:first 1 ; rdf:rest ( 1 ) ." []

/-! ## Unique values -/

private def keys (props : String) : String := s!"ex:S sh:targetClass ex:R ; sh:uniqueValuesFor {props} ."
private def lit (v : String) : String := s!"<{v}>"

-- @tg: verifies:: [[openspec:shacl12-core#Unique values#Two records share an identifier]] {level: unit}
#guard reports (keys "ex:id") "ex:a a ex:R ; ex:id \"7\" . ex:b a ex:R ; ex:id \"7\" . ex:c a ex:R ; ex:id \"8\" ."
  [("UniqueValuesFor", ""), ("UniqueValuesFor", "")]

-- @tg: verifies:: [[openspec:shacl12-core#Unique values#A key of two properties]] {level: unit}
#guard reports (keys "( ex:country ex:number )")
  "ex:a a ex:R ; ex:country \"fi\" ; ex:number 1 . ex:b a ex:R ; ex:country \"fi\" ; ex:number 2 ." []

-- @tg: verifies:: [[openspec:shacl12-core#Unique values#Equal numbers of different datatypes differ]] {level: unit}
#guard reports (keys "ex:id") "ex:a a ex:R ; ex:id \"4\"^^xsd:integer . ex:b a ex:R ; ex:id \"04\"^^xsd:byte ." []

-- @tg: verifies:: [[openspec:shacl12-core#Unique values#Keys behind sh:node]] {level: unit}
#guard reports "ex:O sh:targetNode ex:out ; sh:node ex:S . ex:S sh:targetClass ex:R ; sh:uniqueValuesFor ex:id ."
  "ex:a a ex:R ; ex:id 1 . ex:out ex:id 1 ." [("Node", ex "out")]

/-! ## Closing by types -/

private def student : String := "ex:s a ex:Student ; ex:name \"S\" ."
private def people (closed : String) : String :=
  s!"ex:Student a rdfs:Class, sh:NodeShape ; rdfs:subClassOf ex:Person ; sh:closed {closed} ; \
     sh:ignoredProperties ( rdf:type ) . \
     ex:Person a rdfs:Class, sh:NodeShape ; sh:property [ sh:path ex:name ] ."

-- @tg: verifies:: [[openspec:shacl12-core#Closing by types#Properties of a superclass are allowed]] {level: unit}
#guard reports (people "sh:ByTypes") student []
#guard reports (people "true") student [("Closed", "\"S\"")]

-- @tg: verifies:: [[openspec:shacl12-core#Collection of properties by type#A cyclic class hierarchy]] {level: unit}
#guard reports "ex:A a rdfs:Class, sh:NodeShape ; rdfs:subClassOf ex:B ; sh:closed sh:ByTypes ;
    sh:targetNode ex:x . ex:B a rdfs:Class, sh:NodeShape ; rdfs:subClassOf ex:A ;
    sh:property [ sh:path ex:p ] ." "ex:x a ex:A ; ex:p 1 ." []

/-! ## Some value conforms -/

private def duck : String := "ex:S sh:targetNode ex:a, ex:b ; sh:property [ sh:path ex:tends ; sh:someValue [ sh:class ex:Duck ] ] ."

-- @tg: verifies:: [[openspec:shacl12-core#Some value conforms#One conforming value is enough]] {level: unit}
#guard reports duck "ex:d a ex:Duck . ex:a ex:tends ex:d, ex:goat . ex:b ex:tends ex:goat ."
  [("SomeValue", "")]

-- @tg: verifies:: [[openspec:shacl12-core#Some value conforms#No value does not conform]] {level: unit}
#guard reports "ex:S sh:targetNode ex:a ; sh:property [ sh:path ex:tends ; sh:someValue [ sh:class ex:Duck ] ] ."
  "" [("SomeValue", "")]

/-! ## List components: the member shape -/

private def members : String := "ex:S sh:targetNode ex:a ; sh:property [ sh:path ex:l ; sh:memberShape [ sh:nodeKind sh:IRI ] ] ."

-- @tg: verifies:: [[openspec:shacl12-core#List components#A member violates the member shape]] {level: unit}
#guard reports "ex:S sh:targetNode \"x\" ; sh:memberShape [ sh:nodeKind sh:IRI ] ." "" [("MemberShape", "\"x\"")]
#guard reports members "ex:a ex:l ( ex:Alice ex:Bob ) ." []
#guard reports members "ex:a ex:l \"x\" ." [("MemberShape", "\"x\"")]

/-! ## Reifier shapes -/

private def sourced (required : String) : String :=
  s!"ex:S sh:targetNode ex:alice ; sh:property [ sh:path ex:age ; sh:reifierShape ex:Sourced {required} ] . \
     ex:Sourced a sh:NodeShape ; sh:property [ sh:path ex:source ; sh:minCount 1 ] ."

private def age (n : Nat) : String := s!"\"{n}\"^^<http://www.w3.org/2001/XMLSchema#integer>"

-- @tg: verifies:: [[openspec:shacl12-core#Reifier shapes#A claim without a source is reported]] {level: unit}
#guard reports (sourced "") "ex:alice ex:age 30 {| ex:date \"2026-12-23\" |} ." [("ReifierShape", age 30)]

-- @tg: verifies:: [[openspec:shacl12-core#Reifier shapes#Every reifier must conform]] {level: unit}
#guard reports (sourced "")
  "ex:alice ex:age 30 . ex:r1 rdf:reifies <<( ex:alice ex:age 30 )>> ; ex:source ex:d . \
   ex:r2 rdf:reifies <<( ex:alice ex:age 30 )>> ." [("ReifierShape", age 30)]

-- @tg: verifies:: [[openspec:shacl12-core#Required reification#A bare claim is reported when reification is required]] {level: unit}
#guard reports (sourced "; sh:reificationRequired true") "ex:alice ex:age 30 ." [("ReifierShape", age 30)]
#guard reports (sourced "") "ex:alice ex:age 30 ." []

-- @tg: verifies:: [[openspec:shacl12-core#Required reification#Required reification without a shape is refused]] {level: unit}
#guard refused "ex:S sh:targetNode ex:x ; sh:property [ sh:path ex:p ; sh:reificationRequired true ] ."
  "sh:reificationRequired"

#guard refused "ex:S sh:targetNode ex:x ; sh:reifierShape [] ." "no sh:path that is an IRI"
#guard refused "ex:S sh:targetNode ex:x ; sh:property [ sh:path [ sh:inversePath ex:p ] ; sh:reifierShape [] ] ."
  "no sh:path that is an IRI"

/-! ## Recursion through a reifier shape -/

private def provenance : String :=
  "ex:Claim sh:targetNode ex:a ; sh:property [ sh:path ex:source ; sh:reifierShape ex:Provenance ;
     sh:reificationRequired true ] .
   ex:Provenance a sh:NodeShape ; sh:property [ sh:path ex:source ; sh:reifierShape ex:Provenance ;
     sh:reificationRequired true ] ."

/-- Two claims, each reified, whose reifiers give each other as sources. -/
private def cycle : String :=
  "ex:a ex:source ex:b . ex:r1 rdf:reifies <<( ex:a ex:source ex:b )>> ; ex:source ex:c .
   ex:r2 rdf:reifies <<( ex:r1 ex:source ex:c )>> ; ex:source ex:d .
   ex:r3 rdf:reifies <<( ex:r2 ex:source ex:d )>> ."

-- a cycle: the reifier of the last claim is the first reifier
private def closedCycle : String :=
  "ex:a ex:source ex:b . ex:r1 rdf:reifies <<( ex:a ex:source ex:b )>> ; ex:source ex:c .
   ex:r2 rdf:reifies <<( ex:r1 ex:source ex:c )>> ; ex:source ex:e .
   ex:r1 rdf:reifies <<( ex:r2 ex:source ex:e )>> ."

/-- The schema is stratified, and the report has no undetermined focus node. -/
private def decided (shapes data : String) (conforms : Bool) : Bool :=
  match readSchema (ttl shapes) with
  | .error _ => false
  | .ok σ =>
    let rep := validateSchema (ttl data) σ
    σ.stratify?.isSome && rep.undetermined.isEmpty && rep.conforms == conforms

-- @tg: verifies:: [[openspec:shacl12-core#Theorems keep their statements#Recursion through a reifier shape]] {level: unit}
#guard decided provenance closedCycle true
#guard decided provenance cycle true
#guard decided provenance "ex:a ex:source ex:b ." false

/-! ## Explicit shape targets -/

private def person : String := "ex:PersonShape sh:property [ sh:path ex:name ; sh:minCount 1 ] ."

-- @tg: verifies:: [[openspec:shacl12-core#Explicit shape targets#The data names its shape]] {level: unit}
#guard reports person "ex:alice sh:shape ex:PersonShape . ex:bob ex:age 1 ." [("MinCount", "")]

#guard reports "ex:C a sh:ShapeClass ; sh:in ( ex:ok ) ." "ex:ok a ex:C . ex:no a ex:C ." [("In", ex "no")]

/-- The pairs of `missingShapes`. -/
private def missing (shapes data : String) : List (String × String) :=
  match readSchema (ttl shapes) with
  | .ok σ => (missingShapes (ttl data) σ).map fun (x, s) => (x.toNTriples, s.toNTriples)
  | .error _ => [("unread", "")]

#guard missing person "ex:alice sh:shape ex:Missing ." == [(ex "alice", ex "Missing")]
#guard missing person "ex:alice sh:shape ex:PersonShape ." == []

/-! ## Settings per constraint -/

/-- The components and severities of the report of both validators. -/
private def severities (shapes data : String) : List (String × String) :=
  let brief (rs : List Result) := rs.map fun r =>
    (((r.component.val.splitOn "#").getLastD "").replace "ConstraintComponent" "",
     ((r.severity.toNTriples.splitOn "#").getLastD "").replace ">" "")
  match readShapes (ttl shapes), readSchema (ttl shapes) with
  | .ok S, .ok σ =>
    let a := brief (validate (ttl data) S).results
    if a == brief (validateSchema (ttl data) σ).results then a else [("differ", "")]
  | _, _ => [("unread", "")]

private def counts : String := "ex:S sh:targetNode ex:x ; sh:property [ sh:path ex:p ;
  sh:minCount 1 {| sh:severity sh:Warning |} ; sh:maxCount 1 ] ."

-- @tg: verifies:: [[openspec:shacl12-core#Settings per constraint#One constraint is a warning]] {level: unit}
#guard severities counts "" == [("MinCount", "Warning")]
#guard severities counts "ex:x ex:p 1, 2 ." == [("MaxCount", "Violation")]

-- @tg: verifies:: [[openspec:shacl12-core#Settings per constraint#One constraint is deactivated]] {level: unit}
#guard reports "ex:S sh:targetNode ex:x ; sh:property [ sh:path ex:p ; sh:minCount 1 {| sh:deactivated true |} ] ."
  "" []

-- @tg: verifies:: [[openspec:shacl12-core#Settings per constraint#A deactivated reference]] {level: unit}
#guard reports "ex:S sh:targetNode ex:x ; sh:property ex:P {| sh:deactivated true |} .
  ex:P sh:path ex:p ; sh:minCount 1 ." "" []

-- @tg: verifies:: [[openspec:shacl12-core#Settings per constraint#An unsupported parameter may be deactivated]] {level: unit}
#guard reports "ex:S sh:targetNode ex:x ; sh:singleLine true {| sh:deactivated true |} ." "" []

-- @tg: verifies:: [[openspec:shacl12-core#Refused settings#Two severities on one constraint are refused]] {level: unit}
#guard refused "ex:S sh:targetNode \"x\" ; sh:pattern \"a\" {| sh:severity sh:Info |} ;
  sh:flags \"i\" {| sh:severity sh:Warning |} ." "shacl#severity>"

-- @tg: verifies:: [[openspec:shacl12-core#Refused settings#A severity on a property reference is refused]] {level: unit}
#guard refused "ex:S sh:targetNode ex:x ; sh:property ex:P {| sh:severity sh:Info |} . ex:P sh:path ex:p ."
  "shacl#severity> on a reifier of its <http://www.w3.org/ns/shacl#property>"

-- @tg: verifies:: [[openspec:shacl12-core#Refused settings#A debug constraint under negation is refused]] {level: unit}
#guard refused "ex:S sh:targetNode ex:x ; sh:not [ sh:class ex:C {| sh:severity sh:Debug |} ] ." "shacl#Debug>"

-- @tg: verifies:: [[openspec:shacl12-core#Every severity counts#A debug result fails validation]] {level: unit}
#guard severities "ex:S sh:targetNode ex:x ; sh:class ex:C {| sh:severity sh:Debug |} ." "" == [("Class", "Debug")]

/-! ## Constant extra and default values -/

private def adult : String := "ex:S sh:targetNode ex:x ; sh:property [ sh:path ex:age ; sh:defaultValue 0 ;
  sh:minCount 1 ; sh:minInclusive 18 ] ."

private def int (n : Nat) : String := s!"\"{n}\"^^<http://www.w3.org/2001/XMLSchema#integer>"

-- @tg: verifies:: [[openspec:shacl12-core#Constant extra and default values#A default value is validated]] {level: unit}
#guard reports adult "" [("MinInclusive", int 0)]

-- @tg: verifies:: [[openspec:shacl12-core#Constant extra and default values#A default value is not used beside a value]] {level: unit}
#guard reports adult "ex:x ex:age 20 ." []

-- @tg: verifies:: [[openspec:shacl12-core#Constant extra and default values#A computed default is refused]] {level: unit}
#guard refused "ex:S sh:targetNode ex:x ; sh:property [ sh:path ex:p ; sh:defaultValue [ sh:path ex:q ] ] ."
  "shacl#defaultValue>"
#guard refused "ex:S sh:targetNode ex:x ; sh:values ex:a ." "shacl#values>"
#guard refused "ex:S sh:targetNode ex:x ; sh:property [ sh:path [ sh:inversePath ex:p ] ; sh:values ex:a ] ."
  "shacl#values>"
#guard refused "ex:S sh:targetNode ex:x ; sh:property [ sh:path ex:p ; sh:values ex:a, ex:b ] ." "shacl#values>"

-- the constant is a value beside the path's, once, and a node the data does not have
#guard reports "ex:S sh:targetNode ex:x ; sh:property [ sh:path ex:p ; sh:values ex:new ; sh:maxCount 1 ] ."
  "ex:x ex:p ex:old ." [("MaxCount", "")]
#guard reports "ex:S sh:targetNode ex:x ; sh:property [ sh:path ex:p ; sh:values ex:new ; sh:maxCount 1 ] ."
  "ex:x ex:p ex:new ." []
-- and it is validated by a referenced shape there
#guard reports "ex:S sh:targetNode ex:x ; sh:property [ sh:path ex:p ; sh:values ex:new ; sh:node ex:T ] .
  ex:T sh:class ex:C ." "" [("Node", ex "new")]

end LeanRDF.Shacl.Tests12
