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

/-- The shapes with a target of their own: every other shape has only the `sh:shape` one. -/
private def targeted (ss : List Shape) : List Shape :=
  ss.filter fun s => s.targets.any (·.stated)

/-- Both readers read the shapes graph, as `n` shapes with targets. -/
private def read (src : String) (n : Nat) : Bool :=
  match ttl src with
  | .error _ => false
  | .ok g => (match readShapes g with | .ok ss => (targeted ss).length == n | .error _ => false) &&
      (match readSchema g with | .ok _ => true | .error _ => false)

private def shape (body : String) : String := "ex:S a sh:NodeShape ; sh:targetNode ex:a ; " ++ body

-- @tg: verifies:: [[openspec:shacl-core#Unsupported shapes are input errors#A SHACL 1.2 parameter is refused]] {level: unit}
#guard refused (shape "sh:property ex:P . ex:P sh:path ex:age ; sh:singleLine true .") "shacl#singleLine>"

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
#guard refused (shape "sh:property ex:P . ex:P sh:path ex:age ; sh:minCount 1 {| sh:severty sh:Warning |} .")
  "shacl#severty> on a reifier of its <http://www.w3.org/ns/shacl#minCount>"

-- @tg: verifies:: [[openspec:shacl-core#Unsupported shapes are input errors#Unknown targets and entailment are refused]] {level: unit}
#guard refused "ex:S sh:targetWhere [ sh:class ex:C ] ; sh:nodeKind sh:IRI ." "shacl#targetWhere>"
#guard refused "ex:S sh:target [ sh:select \"SELECT ?this WHERE { ?this ?p ?o }\" ] ." "shacl#target>"
#guard refused (shape "sh:nodeKind sh:IRI . <http://example.org/> sh:entailment <http://www.w3.org/ns/entailment/RDFS> .")
  "shacl#entailment>"

-- @tg: verifies:: [[openspec:shacl-core#Unsupported shapes are input errors#A value with another meaning is refused]] {level: unit}
#guard refused (shape "sh:closed ex:Other .") "not a boolean"
#guard refused (shape "sh:targetClass ( ex:C ex:D ) .") "not an IRI"
#guard refused "ex:S a sh:NodeShape ; sh:targetNode [ sh:select \"…\" ] ." "not a target node"
#guard read "ex:S a sh:NodeShape ; sh:targetNode _:b ; sh:nodeKind sh:BlankNode ." 1
#guard refused (shape "sh:property ex:Missing .") "has no sh:path"

-- @tg: verifies:: [[openspec:shacl-core#Unsupported shapes are input errors#Annotations and deactivated shapes are read]] {level: unit}
#guard read (shape "sh:property [ sh:path ex:age ; sh:name \"age\" ; sh:description \"d\" ; sh:order 1 ;
  sh:group ex:G ; sh:defaultValue 0 ; sh:minCount 1 ] .") 1
#guard read (shape "sh:property [ sh:path ex:age ; sh:minCuont 5 ; sh:deactivated true ] .") 1

/-! *Ill-formed shapes are input errors*, *Severities under negation* and *The verdict counts
what it checked* (`shacl-core`). -/

-- @tg: verifies:: [[openspec:shacl-core#Ill-formed shapes are input errors#An undeclared shape is checked]] {level: unit}
#guard refused "ex:S sh:targetNod ex:a ; sh:property [ sh:path ex:age ; sh:minCount 1 ] ." "shacl#targetNod>"

-- @tg: verifies:: [[openspec:shacl-core#Ill-formed shapes are input errors#A parameter declaration is not a shape]] {level: unit}
#guard read (shape "sh:nodeKind sh:IRI . ex:C a sh:ConstraintComponent ;
  sh:parameter [ sh:path ex:germanLabel ; sh:datatype xsd:boolean ; sh:optional true ] .") 1

-- @tg: verifies:: [[openspec:shacl-core#Ill-formed shapes are input errors#Several values are refused]] {level: unit}
#guard refused (shape "sh:severity sh:Info, sh:Warning ; sh:nodeKind sh:IRI .") "several values of <http://www.w3.org/ns/shacl#severity>"
#guard refused (shape "sh:deactivated true, false ; sh:nodeKind sh:IRI .") "several values of <http://www.w3.org/ns/shacl#deactivated>"
#guard refused (shape "sh:datatype xsd:string, xsd:integer .") "several values of <http://www.w3.org/ns/shacl#datatype>"
#guard refused (shape "sh:nodeKind sh:IRI, sh:Literal .") "several values of <http://www.w3.org/ns/shacl#nodeKind>"

-- @tg: verifies:: [[openspec:shacl-core#Ill-formed shapes are input errors#An unusable pattern is refused]] {level: unit}
#guard refused (shape "sh:pattern \"[\" .") "unusable pattern \"[\""
#guard refused (shape "sh:not [ sh:pattern \"[\" ] .") "unusable pattern \"[\""

-- @tg: verifies:: [[openspec:shacl-core#Ill-formed shapes are input errors#A path with two operators is refused]] {level: unit}
#guard refused (shape "sh:property [ sh:path [ sh:inversePath ex:p ; sh:zeroOrMorePath ex:q ] ] .")
  "a path with two operators"

-- @tg: verifies:: [[openspec:shacl-core#Ill-formed shapes are input errors#A reference to nothing is refused]] {level: unit}
#guard refused (shape "sh:node ex:Typo .") "refers to the shape <http://example.org/Typo>"
#guard read (shape "sh:not [] .") 1

-- @tg: verifies:: [[openspec:shacl-core#Ill-formed shapes are input errors#A qualified count without a shape is read]] {level: unit}
#guard read (shape "sh:property [ sh:path ex:age ; sh:qualifiedMinCount 5 ] .") 1

-- @tg: verifies:: [[openspec:shacl-core#Severities under negation#A debug shape under sh:not is refused]] {level: unit}
#guard refused (shape "sh:not [ sh:severity sh:Debug ; sh:class ex:C ] .") "shacl#Debug>"

-- @tg: verifies:: [[openspec:shacl-core#Severities under negation#Negation further up counts]] {level: unit}
#guard refused (shape "sh:not ex:N . ex:N sh:property [ sh:path ex:p ; sh:severity sh:Trace ; sh:minCount 1 ] .")
  "shacl#Trace>"

-- @tg: verifies:: [[openspec:shacl-core#Severities under negation#A debug shape outside negation is read]] {level: unit}
#guard read (shape "sh:node ex:N . ex:N sh:property [ sh:path ex:p ; sh:severity sh:Debug ; sh:minCount 1 ] .") 1
#guard match ttl (shape "sh:node ex:N . ex:N sh:property [ sh:path ex:p ; sh:severity sh:Debug ; sh:minCount 1 ] .") with
  | .ok g => (match readSchema g with
    | .ok σ => !(validateSchema g σ).conforms
    | .error _ => false)
  | .error _ => false

private def field (out k : String) : Option Lean.Json :=
  (Lean.Json.parse out).toOption.bind fun j => (j.getObjVal? k).toOption

-- @tg: verifies:: [[openspec:shacl-core#Unsupported shapes are input errors#The command line exits with 3]] {level: e2e}
#eval show IO Unit from do
  let (code, out) ← runCommand ["validate", "--data", "ShaclTests/data/samples/people.ttl",
    "--shapes", "ShaclTests/data/samples/unsupported-shapes.ttl", "--json"]
  unless code == 3 && field out "verdict" == some (.str "input-error") &&
      (out.splitOn "shacl#sparql>").length == 2 do
    throw (IO.userError s!"exit {code}\n{out}")

-- @tg: verifies:: [[openspec:shacl12-core#Explicit shape targets#A shape the shapes graph does not have]] {level: e2e}
#eval show IO Unit from do
  let (code, out) ← runCommand ["validate", "--data", "ShaclTests/data/samples/missing-shape.ttl",
    "--shapes", "ShaclTests/data/samples/no-shapes.ttl", "--json"]
  unless code == 3 && (out.splitOn "example.org/Missing>").length == 2 do
    throw (IO.userError s!"exit {code}\n{out}")

-- @tg: verifies:: [[openspec:shacl-core#The verdict counts what it checked#Nothing was checked]] {level: e2e}
#eval show IO Unit from do
  let (code, out) ← runCommand ["validate", "--data", "ShaclTests/data/samples/people.ttl",
    "--shapes", "ShaclTests/data/samples/no-shapes.ttl", "--json"]
  unless code == 0 && field out "shapes" == some (.num 0) && field out "focusNodes" == some (.num 0) do
    throw (IO.userError s!"exit {code}\n{out}")

end LeanRDF.Shacl.Tests
