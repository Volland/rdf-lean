module
public import LeanRDFShacl.Validate
public import LeanRDFShacl.Schema
public import LeanRDFShacl.Support

@[expose] public section

/-!
# Reading a shapes graph

`readShapes` turns a shapes graph into the shapes that have targets (SHACL §2.1.3, including
implicit class targets), building the shapes they refer to on the way. A shape that refers to
itself, directly or through other shapes, is a read error (recursive shapes, §3.4), as is an
ill-formed parameter.

`readSchema` reads any shapes graph, recursive or not, into a `Schema`: every shape node
reachable from the shapes with targets is read once, numbered, and referred to by its index.
Both share `readRaw`, which reads one shape node with its references left as nodes. Reading is
untrusted: the theorems are about the shapes and schemas it returns. So nothing is dropped
silently: `checkShapesGraph` and `checkShape` (`Support.lean`) refuse what the validator does
not implement.
-/

namespace LeanRDF.Shacl

open Vocab

variable (G : Graph)

/-- The objects of `s p ?o`. -/
def objs (s : Term) (p : IRI) : List Term := valueNodes G (.pred p) s

/-- The subjects of `?s p o`. -/
def subjs (p : IRI) (o : Term) : List Term :=
  uniq ((G.toList.filter fun t => t.p == .iri p && t.o == o).map (·.s))

section

variable {G : Graph} (X : GIdx G)

/-- `objs` from the indexes of the graph. -/
def objsX (s : Term) (p : IRI) : List Term := valueNodesX X (.pred p) s

/-- `subjs` from the indexes of the graph. -/
def subjsX (p : IRI) (o : Term) : List Term :=
  uniqF (((X.byObj.get.getD o []).filter fun t => t.p == .iri p).map (·.s))

/-- The members of an RDF list, at most `fuel` long. -/
def readList : Nat → Term → Except String (List Term)
  | 0, t => .error s!"list too long at {t.toNTriples}"
  | n + 1, t =>
    if t == .iri rdf.nil then .ok [] else
    match objsX X t rdf.first, objsX X t rdf.rest with
    | [f], [r] => do return f :: (← readList n r)
    | _, _ => .error s!"ill-formed list at {t.toNTriples}"

private def listOf (t : Term) : Except String (List Term) := readList X (G.size + 1) t

/-- A path from its RDF form (§2.3.1), at most `fuel` deep. -/
@[no_expose] def readPath : Nat → Term → Except String Path
  | 0, t => .error s!"path too deep at {t.toNTriples}"
  | n + 1, t =>
    match t with
    | .iri p => .ok (.pred p)
    | .lit _ => .error "a literal is not a path"
    | .triple _ _ _ => .error "a triple term is not a path"
    | .bnode _ =>
      if !(objsX X t rdf.first).isEmpty then do
        let ms ← listOf X t
        return .seq (← ms.mapM (readPath n))
      else
      let ops := [sh.inversePath, sh.alternativePath, sh.zeroOrMorePath, sh.oneOrMorePath,
        sh.zeroOrOnePath].flatMap fun p => (objsX X t p).map (p, ·)
      match ops with
      | [] => .error s!"not a path: {t.toNTriples}"
      | [(op, v)] =>
        if op == sh.inversePath then return .inv (← readPath n v)
        else if op == sh.alternativePath then return .alt (← (← listOf X v).mapM (readPath n))
        else if op == sh.zeroOrMorePath then return .zeroOrMore (← readPath n v)
        else if op == sh.oneOrMorePath then return .oneOrMore (← readPath n v)
        else return .zeroOrOne (← readPath n v)
      | _ => .error s!"a path with two operators: {t.toNTriples}"

/-- A non-negative integer literal. -/
def natOf : Term → Except String Nat
  | t@(.lit l) => match l.value? with
    | some (.integer n) => if n < 0 then .error s!"negative count {t.toNTriples}" else .ok n.toNat
    | _ => .error s!"not an integer: {t.toNTriples}"
  | t => .error s!"not an integer: {t.toNTriples}"

/-- Whether a boolean parameter is on. A value that is not an `xsd:boolean` literal is an error:
it may ask for something else, as `sh:closed sh:ByTypes` does in SHACL 1.2. -/
private def flagOf (vs : List Term) : Except String Bool := do
  for v in vs do
    match v with
    | .lit l =>
      unless l.datatype == ⟨Xsd.ns ++ "boolean"⟩ do throw s!"not a boolean: {v.toNTriples}"
    | _ => throw s!"not a boolean: {v.toNTriples}"
  return vs.any isTrue

/-- A target node (§2.1.3.1): an IRI, a literal, or a blank node the shapes graph says nothing
about (one with triples is a node expression, which LeanRDF does not evaluate). -/
private def targetNodeOf : Term → Except String Term
  | t@(.iri _) | t@(.lit _) => .ok t
  | t@(.bnode _) =>
    if (X.bySubj.get.getD t []).isEmpty then .ok t else .error s!"not a target node: {t.toNTriples}"
  | t => .error s!"not a target node: {t.toNTriples}"

-- @tg: implements:: [[openspec:shacl12-core#Unions of classes, datatypes and node kinds]]
/-- The members of a union: those of a list, or the value itself. -/
private def unionOf : Term → Except String (List Term)
  | t@(.bnode _) => readList X (G.size + 1) t
  | t => .ok [t]

private def iriOf : Term → Except String IRI
  | .iri i => .ok i
  | t => .error s!"not an IRI: {t.toNTriples}"

/-- A node kind that is not a union itself, as a member of a `sh:nodeKind` list must be. -/
private def plainKind : NodeKind → Bool
  | .iri | .bnode | .literal | .tripleTerm => true
  | _ => false

private def nodeKindOf (t : Term) : Except String NodeKind :=
  if t == .iri sh.IRI then .ok .iri
  else if t == .iri sh.BlankNode then .ok .bnode
  else if t == .iri sh.Literal then .ok .literal
  else if t == .iri sh.BlankNodeOrIRI then .ok .bnodeOrIri
  else if t == .iri sh.BlankNodeOrLiteral then .ok .bnodeOrLiteral
  else if t == .iri sh.IRIOrLiteral then .ok .iriOrLiteral
  else if t == .iri sh.TripleTerm then .ok .tripleTerm
  else .error s!"not a node kind: {t.toNTriples}"

/-- `n` is a SHACL instance of `c` in the shapes graph. -/
private def isA (n : Term) (c : IRI) : Bool := instB X n (.iri c)

/-- The property paths of the property shapes of `n` that are predicates. -/
private def propertiesOf (n : Term) : List IRI :=
  (objsX X n sh.property).flatMap fun ps => (objsX X ps sh.path).filterMap fun
    | .iri i => some i
    | _ => none

/-- Add `start` and what `step` reaches from it, each once, visiting at most `fuel` nodes. -/
private def reach (step : Term → List Term) : Nat → List Term → List Term → List Term
  | 0, _, seen => seen
  | _, [], seen => seen
  | n + 1, t :: todo, seen =>
    if seen.contains t then reach step n todo seen
    else reach step n (step t ++ todo) (seen ++ [t])

-- @tg: implements:: [[openspec:shacl12-core#Collection of properties by type]]
/-- What closing by types allows the instances of each class of the shapes graph: the
properties of the shapes that target the class or a superclass of it, and of the node shapes
these refer to by `sh:node`. -/
private def propertiesByClass : List (Term × IRI) :=
  let isClass (c : Term) := isA X c rdfs.Class || isA X c sh.ShapeClass
  let fuel := 2 * G.size + 2
  let classes := uniqF ((X.byPred.get.getD (.iri rdf.type) []).map (·.s) |>.filter isClass)
  classes.flatMap fun c =>
    let supers := reach (fun d => if isClass d then objsX X d rdfs.subClassOf else []) fuel [c] []
    let targeting := supers.filter isClass |>.flatMap fun d =>
      (if isA X d sh.NodeShape then [d] else []) ++ subjsX X sh.targetClass d
    let shapes := reach (fun s => (objsX X s sh.node).filter fun t => isA X t sh.NodeShape)
      fuel targeting []
    uniqF (shapes.flatMap (propertiesOf X)) |>.map (c, ·)

-- @tg: implements:: [[openspec:shacl-core#Shape schemas]] {note: "shared component reading"}
-- @tg: implements:: [[openspec:shacl-core#Ill-formed shapes are input errors]] {note: "patterns and references"}
/-- Read the shape at node `n`, with the shapes it refers to left as their nodes. -/
@[no_expose] def readRaw (n : Term) : Except String (RShapeOf Term) := do
  checkShape X n
  let o := activeValues X n
  let path ← match o sh.path with
    | [] => pure none
    | [p] => some <$> readPath X (G.size + 1) p
    | _ => throw s!"{n.toNTriples} has several paths"
  let implicit := if ((isA X n sh.NodeShape || isA X n sh.PropertyShape) && isA X n rdfs.Class)
      || isA X n sh.ShapeClass
    then [Target.class_ n] else []
  let targets := (← (o sh.targetNode).mapM (targetNodeOf X)).map .node ++
    (← (o sh.targetClass).mapM iriOf).map (.class_ ∘ .iri) ++ implicit ++
    (← (o sh.targetSubjectsOf).mapM iriOf).map .subjectsOf ++
    (← (o sh.targetObjectsOf).mapM iriOf).map .objectsOf ++ [.explicit n]
  let deactivated ← flagOf (o sh.deactivated)
  -- @tg: implements:: [[openspec:shacl12-core#Constant extra and default values]]
  let path ← match o sh.values, o sh.defaultValue with
    | [], [] => pure path
    | extra, fallback =>
      if deactivated then pure path else
      let what := (Term.iri (if extra.isEmpty then sh.defaultValue else sh.values)).toNTriples
      let some (.pred p) := path
        | throw s!"{n.toNTriples} has {what} and no sh:path that is an IRI"
      for v in extra ++ fallback do
        match v with
        | .iri _ | .lit _ => pure ()
        | _ => throw s!"{n.toNTriples} has {what} with the value {v.toNTriples}, which is no IRI or \
            literal; LeanRDF does not evaluate node expressions"
      pure (some (.extended p extra.head? fallback.head?))
  -- a reference to nothing constrains nothing: a misspelt name, unless it is `[]`
  let sub : Term → Except String Term := fun s => do
    unless deactivated do
      if let .bnode _ := s then pure ()
      else if (X.bySubj.get.getD s []).isEmpty then
        throw s!"{n.toNTriples} refers to the shape {s.toNTriples}, which the shapes graph says \
          nothing about"
    return s
  let lc : LocalComp → RComp Term := .loc
  -- each component with the parameter triples it is read from, whose reifiers hold its settings
  let mut comps : Array (RComp Term × List (IRI × Term)) := #[]
  let triples (p : IRI) : List (IRI × Term) := (o p).map (p, ·)
  let classes (v : Term) : Except String (List Term) := do
    (← unionOf X v).mapM fun c => .iri <$> iriOf c
  for c in o sh.class do comps := comps.push (lc <| .class_ (← classes c), [(sh.class, c)])
  for c in o sh.rootClass do comps := comps.push (lc <| .rootClass (← classes c), [(sh.rootClass, c)])
  for d in o sh.datatype do
    comps := comps.push (lc <| .test (.datatype (← (← unionOf X d).mapM iriOf)), [(sh.datatype, d)])
  for k in o sh.nodeKind do
    let kinds ← (← unionOf X k).mapM nodeKindOf
    if (match k with | .bnode _ => true | _ => false) && !kinds.all plainKind then
      throw s!"a combined node kind in a list at {n.toNTriples}"
    comps := comps.push (lc <| .test (.nodeKind kinds), [(sh.nodeKind, k)])
  for v in o sh.minCount do comps := comps.push (lc <| .minCount (← natOf v), [(sh.minCount, v)])
  for v in o sh.maxCount do comps := comps.push (lc <| .maxCount (← natOf v), [(sh.maxCount, v)])
  for (p, b) in [(sh.minExclusive, Bound.minExclusive), (sh.minInclusive, .minInclusive),
      (sh.maxExclusive, .maxExclusive), (sh.maxInclusive, .maxInclusive)] do
    for v in o p do comps := comps.push (lc <| .test (.range b v), [(p, v)])
  for v in o sh.minLength do comps := comps.push (lc <| .test (.minLength (← natOf v)), [(sh.minLength, v)])
  for v in o sh.maxLength do comps := comps.push (lc <| .test (.maxLength (← natOf v)), [(sh.maxLength, v)])
  let flags := match o sh.flags with
    | .lit l :: _ => l.lexical
    | _ => ""
  for v in o sh.pattern do
    match v with
    | .lit l =>
      unless deactivated do
        if let .error e := Text.Regex.compile l.lexical flags then
          throw s!"{n.toNTriples} has the unusable pattern {v.toNTriples}: {e}"
      comps := comps.push (lc <| .test (.pattern l.lexical flags), (sh.pattern, v) :: triples sh.flags)
    | _ => throw s!"sh:pattern of {n.toNTriples} is not a literal"
  for l in o sh.languageIn do
    let tags := (← listOf X l).filterMap fun
      | .lit lit => some lit.lexical
      | _ => none
    comps := comps.push (lc <| .test (.languageIn tags), [(sh.languageIn, l)])
  if ← flagOf (o sh.uniqueLang) then comps := comps.push (lc .uniqueLang, triples sh.uniqueLang)
  let pairPath := readPath X (G.size + 1)
  for p in o sh.equals do comps := comps.push (lc <| .equals (← pairPath p), [(sh.equals, p)])
  for p in o sh.disjoint do comps := comps.push (lc <| .disjoint (← pairPath p), [(sh.disjoint, p)])
  for p in o sh.lessThan do comps := comps.push (lc <| .lessThan (← pairPath p), [(sh.lessThan, p)])
  for p in o sh.lessThanOrEquals do comps := comps.push (lc <| .lessThanOrEquals (← pairPath p), [(sh.lessThanOrEquals, p)])
  for p in o sh.subsetOf do comps := comps.push (lc <| .subsetOf (← pairPath p), [(sh.subsetOf, p)])
  for s in o sh.not do comps := comps.push (.not (← sub s), [(sh.not, s)])
  for l in o sh.and do comps := comps.push (.and (← (← listOf X l).mapM sub), [(sh.and, l)])
  for l in o sh.or do comps := comps.push (.or (← (← listOf X l).mapM sub), [(sh.or, l)])
  for l in o sh.xone do comps := comps.push (.xone (← (← listOf X l).mapM sub), [(sh.xone, l)])
  for s in o sh.node do comps := comps.push (.node (← sub s), [(sh.node, s)])
  for s in o sh.property do
    if (objsX X s sh.path).isEmpty then
      throw s!"{n.toNTriples} has the property shape {s.toNTriples}, which has no sh:path"
    comps := comps.push (.property (← sub s), [(sh.property, s)])
  for q in o sh.qualifiedValueShape do
    let qs ← sub q
    -- sibling shapes (§4.7.3): the qualified value shapes of the other property shapes of the
    -- shapes that have this one as a property
    let sibs ← if ← flagOf (o sh.qualifiedValueShapesDisjoint) then
        let others := (subjsX X sh.property n).flatMap fun parent =>
          (activeValues X parent sh.property).flatMap fun ps => activeValues X ps sh.qualifiedValueShape
        ((uniq others).filter (· != q)).mapM sub
      else pure []
    let from_ (p : IRI) (m : Term) : List (IRI × Term) :=
      [(sh.qualifiedValueShape, q), (p, m)] ++ triples sh.qualifiedValueShapesDisjoint
    for m in o sh.qualifiedMinCount do
      comps := comps.push (.qualifiedMin qs (← natOf m) sibs, from_ sh.qualifiedMinCount m)
    for m in o sh.qualifiedMaxCount do
      comps := comps.push (.qualifiedMax qs (← natOf m) sibs, from_ sh.qualifiedMaxCount m)
  for s in o sh.someValue do comps := comps.push (.someValue (← sub s), [(sh.someValue, s)])
  for s in o sh.memberShape do comps := comps.push (.memberShape (← sub s), [(sh.memberShape, s)])
  let required ← flagOf (o sh.reificationRequired)
  if (o sh.reifierShape).isEmpty && !(o sh.reificationRequired).isEmpty then
    throw s!"{n.toNTriples} has sh:reificationRequired and no sh:reifierShape"
  for s in o sh.reifierShape do
    unless deactivated do
      unless (path.bind Path.predicate).isSome do
        throw s!"{n.toNTriples} has sh:reifierShape and no sh:path that is an IRI"
    comps := comps.push (.reifierShape (← sub s) required,
      (sh.reifierShape, s) :: triples sh.reificationRequired)
  let byTypes := (o sh.closed).contains (.iri sh.ByTypes)
  let closed ← if byTypes then pure true else flagOf (o sh.closed)
  if closed then
    let ignored ← (o sh.ignoredProperties).flatMapM fun l => do
      (← listOf X l).mapM iriOf
    if byTypes then
      comps := comps.push (lc <| .closedByTypes (propertiesByClass X) (rdf.type :: ignored),
        triples sh.closed ++ triples sh.ignoredProperties)
    else
      comps := comps.push (lc <| .closed (propertiesOf X n ++ ignored),
        triples sh.closed ++ triples sh.ignoredProperties)
  for v in o sh.minListLength do comps := comps.push (lc <| .minListLength (← natOf v), [(sh.minListLength, v)])
  for v in o sh.maxListLength do comps := comps.push (lc <| .maxListLength (← natOf v), [(sh.maxListLength, v)])
  for v in o sh.uniqueMembers do
    comps := comps.push (lc <| .uniqueMembers (← flagOf [v]), [(sh.uniqueMembers, v)])
  for v in o sh.uniqueValuesFor do
    let props ← (← unionOf X v).mapM iriOf
    comps := comps.push (lc <| .uniqueValuesFor props targets, [(sh.uniqueValuesFor, v)])
  for v in o sh.hasValue do comps := comps.push (lc <| .hasValue v, [(sh.hasValue, v)])
  for l in o sh.in do comps := comps.push (lc <| .test (.in_ (← listOf X l)), [(sh.in, l)])
  -- @tg: implements:: [[openspec:shacl12-conditional#Conditional shapes]]
  -- a condition that is a class includes the node shapes of its superclasses
  let isClass (c : Term) := isA X c rdfs.Class || isA X c sh.ShapeClass
  let isShapeClass (c : Term) := (isA X c rdfs.Class && isA X c sh.NodeShape) || isA X c sh.ShapeClass
  let conditions ← (uniqF ((o sh.condition).flatMap fun c =>
    (reach (fun d => if isClass d then objsX X d rdfs.subClassOf else []) (2 * G.size + 2) [c] []).filter
      fun d => d == c || isShapeClass d)).mapM sub
  -- @tg: implements:: [[openspec:shacl12-conditional#Keys and selected targets]]
  let wheres ← (o sh.targetWhere).mapM sub
  unless deactivated || (o sh.targetWhere).isEmpty || (o sh.uniqueValuesFor).isEmpty do
    throw s!"{n.toNTriples} has {(Term.iri sh.targetWhere).toNTriples} and \
      {(Term.iri sh.uniqueValuesFor).toNTriples}; a key over selected targets is not supported"
  let severity := (o sh.severity).head?.getD (.iri sh.Violation)
  let messages := o sh.message
  -- @tg: implements:: [[openspec:shacl12-core#Settings per constraint]]
  -- @tg: implements:: [[openspec:shacl12-core#Refused settings]]
  let settings ← comps.toList.mapM fun (_, sources) => do
    let of (q : IRI) := uniqF (sources.flatMap fun (p, v) => reifiedValues X n p v (.iri q))
    let severities := of sh.severity
    if 1 < severities.length then throw s!"{n.toNTriples} has a constraint with several values of \
      {(Term.iri sh.severity).toNTriples}, so reading it would pick one"
    let own := of sh.message
    return ({ severity := severities.head?.getD severity,
              messages := if own.isEmpty then messages else own } : Setting)
  return ⟨n, path, targets, comps.toList.map (·.1), deactivated, severity, messages, settings,
    conditions, wheres⟩


/-- A component whose references are tree shapes. -/
def RComp.toComponent : RComp Shape → Component
  | .loc c => .loc c
  | .not s => .not s
  | .and ss => .and ss
  | .or ss => .or ss
  | .xone ss => .xone ss
  | .node s => .node s
  | .property s => .property s
  | .qualifiedMin s n sibs => .qualifiedMin s n sibs
  | .qualifiedMax s n sibs => .qualifiedMax s n sibs
  | .someValue s => .someValue s
  | .memberShape s => .memberShape s
  | .reifierShape s required => .reifierShape s required

-- @tg: implements:: [[openspec:shacl-core#Shapes]]
/-- Read the shape at node `n`; `stack` holds the shapes being read, to reject recursion. -/
@[no_expose] partial def readShape (stack : List Term) (n : Term) : Except String Shape := do
  if stack.contains n then throw s!"recursive shape: {n.toNTriples} refers to itself"
  let raw ← readRaw X n
  let comps ← raw.comps.mapM fun c => RComp.toComponent <$> c.mapM (readShape (n :: stack))
  let conditions ← raw.conditions.mapM (readShape (n :: stack))
  let wheres ← raw.wheres.mapM (readShape (n :: stack))
  return .mk n raw.path raw.targets comps raw.deactivated raw.severity raw.messages raw.settings
    conditions wheres

end

/-- The shape nodes of a shapes graph that are read without a reference: first those with
targets, explicit or implicit, then every other shape, which the data may name (`sh:shape`). -/
private def shapeRoots {G : Graph} (X : GIdx G) : List Term :=
  let withTargets := [sh.targetNode, sh.targetClass, sh.targetSubjectsOf, sh.targetObjectsOf,
    sh.targetWhere].flatMap
    fun p => (X.byPred.get.getD (.iri p) []).map (·.s)
  let implicit := ((X.byPred.get.getD (.iri rdf.type) []).filter fun t =>
      ((t.o == .iri sh.NodeShape || t.o == .iri sh.PropertyShape) && isA X t.s rdfs.Class)
        || t.o == .iri sh.ShapeClass).map (·.s)
  uniqF (withTargets ++ implicit ++ declaredShapes X)

-- @tg: implements:: [[openspec:shacl-core#Shape schemas]]
/-- Read a shapes graph, recursive or not, into a schema: the shapes with targets first, then
every shape node they reach, each read once and numbered; references become indices. An
ill-formed shape is an error, as for `readShapes`. -/
@[no_expose] def readSchema : Except String Schema := do
  let X := GIdx.build G
  checkShapesGraph X
  let roots := shapeRoots X
  let mut nodes : Array Term := #[]
  let mut index : Std.HashMap Term Nat := {}
  for r in roots do
    unless index.contains r do
      index := index.insert r nodes.size
      nodes := nodes.push r
  let mut raws : Array (RShapeOf Term) := #[]
  for _ in [0:3 * G.size + roots.length + 1] do
    let k := raws.size
    if h : k < nodes.size then
      let raw ← readRaw X nodes[k]
      for t in raw.comps.flatMap (·.targets) ++ raw.conditions ++ raw.wheres do
        unless index.contains t do
          index := index.insert t nodes.size
          nodes := nodes.push t
      raws := raws.push raw
    else break
  let σ : Schema := ⟨raws.map fun raw => ⟨raw.id, raw.path, raw.targets,
    raw.comps.map (RComp.map (index.getD · 0)), raw.deactivated, raw.severity, raw.messages,
    raw.settings, raw.conditions.map (index.getD · 0), raw.wheres.map (index.getD · 0)⟩⟩
  checkSeverities σ
  return σ

-- @tg: implements:: [[openspec:shacl-core#Shapes]]
/-- The shapes of a shapes graph that have targets. -/
@[no_expose] def readShapes : Except String (List Shape) := do
  -- the checks on the whole graph, severities under negation among them, are the schema reader's
  let _ ← readSchema G
  let X := GIdx.build G
  (shapeRoots X).mapM (readShape X [])

end LeanRDF.Shacl
