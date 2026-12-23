import ShaclTests.Shacl12

/-! Scenarios of conditional shapes and targets by shape (`shacl12-conditional`). Each report is
checked with both validators. -/

namespace LeanRDF.Shacl.Tests12

open LeanRDF Shacl Vocab

/-- The focus nodes of the results of both validators. -/
def focused (shapes data : String) (expected : List String) : Bool :=
  let G := ttl data
  let SG := ttl shapes
  let same (rs : List Result) :=
    let got := (rs.map (·.focus.toNTriples)).eraseDups
    got.length == expected.length && expected.all got.contains
  (match readShapes SG with | .ok S => same (validate G S).results | .error _ => false) &&
  (match readSchema SG with
    | .ok σ => let rep := validateSchema G σ
      rep.undetermined.isEmpty && same rep.results && rep.conforms == expected.isEmpty
    | .error _ => false)

/-- The schema report: whether it conforms, the focus nodes of its results, the undetermined
focus nodes, and whether the schema is stratified. -/
def outcome (shapes data : String) : Option (Bool × List String × List String × Bool) :=
  match readSchema (ttl shapes) with
  | .ok σ =>
    let rep := validateSchema (ttl data) σ
    some (rep.conforms, (rep.results.map (·.focus.toNTriples)).eraseDups,
      (rep.undetermined.map (·.1.toNTriples)).eraseDups, σ.stratify?.isSome)
  | .error _ => none

private def ex (n : String) : String := s!"<http://example.org/{n}>"

/-! ## Conditional shapes -/

private def highRisk : String := "ex:S sh:targetClass ex:Claim ;
  sh:condition [ sh:property [ sh:path ex:risk ; sh:hasValue \"high\" ] ] ;
  sh:property [ sh:path ex:source ; sh:minCount 2 ] ."

-- @tg: verifies:: [[openspec:shacl12-conditional#Conditional shapes#A constraint applies under its condition]] {level: unit}
#guard focused highRisk "ex:h a ex:Claim ; ex:risk \"high\" ; ex:source ex:a .
  ex:l a ex:Claim ; ex:risk \"low\" ; ex:source ex:a ." [ex "h"]

-- @tg: verifies:: [[openspec:shacl12-conditional#Conditional shapes#Conditions hold behind sh:node]] {level: unit}
#guard focused "ex:S sh:targetNode ex:x ; sh:node ex:C .
  ex:C sh:condition [ sh:class ex:Claim ] ; sh:class ex:Sourced ." "ex:x ex:p ex:y ." []
#guard focused "ex:S sh:targetNode ex:x ; sh:node ex:C .
  ex:C sh:condition [ sh:class ex:Claim ] ; sh:class ex:Sourced ." "ex:x a ex:Claim ." [ex "x"]

private def inherited : String := "ex:S sh:targetNode ex:both, ex:sub ; sh:condition ex:Sub ;
    sh:class ex:Never .
  ex:Super a rdfs:Class, sh:NodeShape ; sh:property [ sh:path ex:a ; sh:minCount 1 ] .
  ex:Sub a rdfs:Class, sh:NodeShape ; rdfs:subClassOf ex:Super ;
    sh:property [ sh:path ex:b ; sh:minCount 1 ] ."

-- @tg: verifies:: [[openspec:shacl12-conditional#Conditional shapes#Conditions of superclasses apply]] {level: unit}
#guard focused inherited "ex:both ex:a 1 ; ex:b 2 . ex:sub ex:b 2 ." [ex "both"]

-- @tg: verifies:: [[openspec:shacl12-conditional#Conditional shapes#A shape that is its own condition]] {level: unit}
#guard outcome "ex:S sh:targetNode ex:x ; sh:condition ex:S ; sh:class ex:C ." "ex:x ex:p ex:y ." ==
  some (false, [], [ex "x"], false)

/-! ## Targets by shape -/

private def adults : String := "ex:S sh:targetWhere [ sh:class ex:Person ;
    sh:property [ sh:path ex:age ; sh:minCount 1 ; sh:minInclusive 18 ] ] ;
  sh:property [ sh:path ex:votedFor ; sh:minCount 1 ] ."

-- @tg: verifies:: [[openspec:shacl12-conditional#Targets by shape#Adults are selected]] {level: unit}
#guard focused adults "ex:a a ex:Person ; ex:age 30 . ex:m a ex:Person ; ex:age 12 ." [ex "a"]

-- @tg: verifies:: [[openspec:shacl12-conditional#Targets by shape#Predicates are not nodes]] {level: unit}
#guard focused "ex:S sh:targetWhere [ sh:nodeKind sh:IRI ] ; sh:class ex:C ." "ex:x ex:p \"l\" ."
  [ex "x"]

-- @tg: verifies:: [[openspec:shacl12-conditional#Targets by shape#An undetermined selection is not skipped]] {level: unit}
#guard outcome "ex:S sh:targetWhere ex:W ; sh:class ex:C . ex:W sh:not ex:W ." "ex:x ex:p \"l\" ." ==
  some (false, [], [ex "x", "\"l\""], false)
-- a node that conforms to the shape anyway is not listed
#guard outcome "ex:S sh:targetWhere ex:W ; sh:nodeKind sh:IRIOrLiteral . ex:W sh:not ex:W ."
  "ex:x ex:p \"l\" ." == some (true, [], [], false)

/-! ## Refusals -/

-- @tg: verifies:: [[openspec:shacl12-conditional#Keys and selected targets#A key over selected targets is refused]] {level: unit}
#guard refused "ex:S sh:targetWhere [ sh:class ex:C ] ; sh:uniqueValuesFor ex:id ." "a key over selected targets"

-- @tg: verifies:: [[openspec:shacl12-conditional#Severities in conditions and selections#A debug condition is refused]] {level: unit}
#guard refused "ex:S sh:targetNode ex:x ; sh:condition [ sh:class ex:C ; sh:severity sh:Debug ] ." "shacl#Debug>"
#guard refused "ex:S sh:targetWhere [ sh:class ex:C ; sh:severity sh:Debug ] ; sh:class ex:D ." "shacl#Debug>"
#guard refused "ex:S sh:targetWhere ex:W ; sh:class ex:D . ex:W sh:class ex:C {| sh:severity sh:Trace |} ."
  "shacl#Trace>"
-- a condition or selection has no settings and cannot be deactivated on its own
#guard refused "ex:S sh:targetNode ex:x ; sh:condition ex:C {| sh:deactivated true |} . ex:C sh:class ex:D ."
  "on a reifier of its <http://www.w3.org/ns/shacl#condition>"

end LeanRDF.Shacl.Tests12
