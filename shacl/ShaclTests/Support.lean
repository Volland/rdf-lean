import LeanRDFShacl

/-! Scenarios of *Unsupported shapes are input errors* (`shacl-core`): the reader refuses what the
validator does not implement, instead of validating without it. Each refusal is checked with both
readers, and the message names the property. -/

namespace LeanRDF.Shacl.Tests

open LeanRDF Shacl Vocab

private def ttl (src : String) : Except String Graph :=
  (Turtle.parse ("@prefix ex: <http://example.org/> .\n@prefix sh: <http://www.w3.org/ns/shacl#> .\n" ++
    "@prefix rdf: <http://www.w3.org/1999/02/22-rdf-syntax-ns#> .\n" ++
    "@prefix rdfs: <http://www.w3.org/2000/01/rdf-schema#> .\n" ++
    "@prefix xsd: <http://www.w3.org/2001/XMLSchema#> .\n" ++ src)).mapError toString

/-- Both readers refuse the shapes graph, with a message that contains `what`. -/
private def refused (src what : String) : Bool :=
  let hit (e : String) := (e.splitOn what).length > 1
  match ttl src with
  | .error _ => false
  | .ok g => (match readShapes g with | .error e => hit e | .ok _ => false) &&
      (match readSchema g with | .error e => hit e | .ok _ => false)

/-- Both readers read the shapes graph, as `n` shapes with targets. -/
private def read (src : String) (n : Nat) : Bool :=
  match ttl src with
  | .error _ => false
  | .ok g => (match readShapes g with | .ok ss => ss.length == n | .error _ => false) &&
      (match readSchema g with | .ok _ => true | .error _ => false)

private def shape (body : String) : String := "ex:S a sh:NodeShape ; sh:targetNode ex:a ; " ++ body

-- @tg: verifies:: [[openspec:shacl-core#Unsupported shapes are input errors#A SHACL 1.2 parameter is refused]] {level: unit}
#guard refused (shape "sh:property ex:P . ex:P sh:path ex:age ; sh:reifierShape ex:R .") "shacl#reifierShape>"
#guard refused (shape "sh:property ex:P . ex:P sh:path ex:age ; sh:minListLength 1 .") "shacl#minListLength>"

-- @tg: verifies:: [[openspec:shacl-core#Unsupported shapes are input errors#A SPARQL constraint is refused]] {level: unit}
#guard refused (shape "sh:sparql [ sh:select \"SELECT $this WHERE { $this ?p ?o }\" ] .") "shacl#sparql>"

-- @tg: verifies:: [[openspec:shacl-core#Unsupported shapes are input errors#A misspelt parameter is refused]] {level: unit}
#guard refused (shape "sh:property [ sh:path ex:age ; sh:minCuont 5 ] .") "shacl#minCuont>"
-- the misspelt part may be the target, so a declared shape that no target reaches is checked too
#guard refused "ex:S a sh:NodeShape ; sh:targetClas ex:C ; sh:class ex:D ." "shacl#targetClas>"

-- @tg: verifies:: [[openspec:shacl-core#Unsupported shapes are input errors#A declared constraint component is refused]] {level: unit}
#guard refused (shape "ex:germanLabel true . ex:C a sh:ConstraintComponent ; sh:parameter [ sh:path ex:germanLabel ] .")
  "a parameter of the constraint component <http://example.org/C>"
-- a component that no shape uses changes nothing, and other vocabularies are not SHACL's
#guard read (shape "ex:note \"x\" . ex:C a sh:ConstraintComponent ; sh:parameter [ sh:path ex:germanLabel ] .") 1

-- @tg: verifies:: [[openspec:shacl-core#Unsupported shapes are input errors#A setting on a reified parameter is refused]] {level: unit}
#guard refused (shape "sh:property ex:P . ex:P sh:path ex:age ; sh:minCount 1 {| sh:severity sh:Warning |} .")
  "shacl#severity> on a reifier"

-- @tg: verifies:: [[openspec:shacl-core#Unsupported shapes are input errors#Unknown targets and entailment are refused]] {level: unit}
#guard refused "ex:S sh:targetWhere [ sh:class ex:C ] ; sh:nodeKind sh:IRI ." "shacl#targetWhere>"
#guard refused "ex:S sh:target [ sh:select \"SELECT ?this WHERE { ?this ?p ?o }\" ] ." "shacl#target>"
#guard refused "ex:S a sh:ShapeClass ; sh:nodeKind sh:IRI ." "shacl#ShapeClass>"
#guard refused (shape "sh:nodeKind sh:IRI . <http://example.org/> sh:entailment <http://www.w3.org/ns/entailment/RDFS> .")
  "shacl#entailment>"

-- @tg: verifies:: [[openspec:shacl-core#Unsupported shapes are input errors#A value with another meaning is refused]] {level: unit}
#guard refused (shape "sh:closed sh:ByTypes .") "not a boolean"
#guard refused (shape "sh:class ( ex:C ex:D ) .") "not an IRI"
#guard refused "ex:S a sh:NodeShape ; sh:targetNode [ sh:select \"…\" ] ." "not a target node"
#guard refused (shape "sh:property ex:Missing .") "has no sh:path"

-- @tg: verifies:: [[openspec:shacl-core#Unsupported shapes are input errors#Annotations and deactivated shapes are read]] {level: unit}
#guard read (shape "sh:property [ sh:path ex:age ; sh:name \"age\" ; sh:description \"d\" ; sh:order 1 ;
  sh:group ex:G ; sh:defaultValue 0 ; sh:minCount 1 ] .") 1
#guard read (shape "sh:property [ sh:path ex:age ; sh:minCuont 5 ; sh:deactivated true ] .") 1

private def field (out k : String) : Option Lean.Json :=
  (Lean.Json.parse out).toOption.bind fun j => (j.getObjVal? k).toOption

-- @tg: verifies:: [[openspec:shacl-core#Unsupported shapes are input errors#The command line exits with 3]] {level: e2e}
#eval show IO Unit from do
  let (code, out) ← runCommand ["validate", "--data", "ShaclTests/data/samples/people.ttl",
    "--shapes", "ShaclTests/data/samples/unsupported-shapes.ttl", "--json"]
  unless code == 3 && field out "verdict" == some (.str "input-error") &&
      (out.splitOn "shacl#reifierShape>").length == 2 do
    throw (IO.userError s!"exit {code}\n{out}")

end LeanRDF.Shacl.Tests
