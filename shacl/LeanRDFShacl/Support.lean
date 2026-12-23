module
public import LeanRDFShacl.Validate
public import LeanRDFShacl.Schema

@[expose] public section

/-!
# What the reader supports

The theorems speak about the shapes the reader returns, not about the shapes graph. So a
constraint the reader does not know must never be dropped: the data would "conform" to shapes
that lack it, with a theorem to show for it. `checkShape` therefore refuses a shape that uses

- a property of the SHACL namespace that is neither a parameter the validator implements nor a
  non-validating property (`sh:sparql`, a SHACL 1.2 parameter, a misspelt `sh:minCuont`);
- a parameter of a constraint component the shapes graph declares itself;
- a reified parameter with settings of its own (SHACL 1.2 §3.1.4 to §3.1.6);

and `checkShapesGraph` refuses a shapes graph that asks for an entailment regime, selects focus
nodes in a way the reader does not know, or declares an unsupported shape that no target reaches.
A deactivated shape is ignored during validation, so what it uses does not matter.

An ill-formed shape is refused too, when reading it would lose a constraint or pick one of several
values: `checkShape` refuses two values of a single-valued property, the reader (`Read.lean`)
refuses an unusable pattern, a path node with two operators and a reference to nothing, and
`checkSeverities` refuses a severity the SHACL 1.2 draft leaves out of conformance where it
stands under negation.
-/

namespace LeanRDF.Shacl

open Vocab

/-- The properties of a shape that `readRaw` reads: targets, path, parameters, severity,
messages and `sh:deactivated`. -/
def readProperties : List IRI :=
  [sh.targetNode, sh.targetClass, sh.targetSubjectsOf, sh.targetObjectsOf, sh.path,
   sh.deactivated, sh.severity, sh.message,
   sh.class, sh.rootClass, sh.datatype, sh.nodeKind, sh.minCount, sh.maxCount,
   sh.minExclusive, sh.minInclusive, sh.maxExclusive, sh.maxInclusive,
   sh.minLength, sh.maxLength, sh.pattern, sh.flags, sh.languageIn, sh.uniqueLang,
   sh.equals, sh.disjoint, sh.lessThan, sh.lessThanOrEquals, sh.subsetOf,
   sh.not, sh.and, sh.or, sh.xone, sh.node, sh.property,
   sh.qualifiedValueShape, sh.qualifiedMinCount, sh.qualifiedMaxCount,
   sh.qualifiedValueShapesDisjoint, sh.closed, sh.ignoredProperties, sh.hasValue, sh.in,
   sh.minListLength, sh.maxListLength, sh.uniqueMembers, sh.uniqueValuesFor,
   sh.someValue, sh.memberShape, sh.reifierShape, sh.reificationRequired,
   sh.values, sh.defaultValue, sh.condition, sh.targetWhere]

/-- Properties of a shape that do not affect validation: those of SHACL §2.3.2 and the
annotations SHACL 1.2 Core §6.11 adds. -/
def nonValidating : List IRI :=
  ["name", "description", "order", "group",
   "intent", "agentInstruction", "codeIdentifier", "codeType", "unit"].map sh.iri

/-- The properties a shape has at most one value of: with two, the reader would pick one, or
SHACL's syntax rules call the shape ill-formed. -/
def singleValued : List IRI :=
  [sh.severity, sh.datatype, sh.nodeKind, sh.flags, sh.closed, sh.uniqueLang,
   sh.qualifiedValueShapesDisjoint, sh.uniqueMembers,
   sh.reificationRequired, sh.values, sh.defaultValue]

/-- The targets and constraint parameters: a node with one of them is a shape (SHACL 1.2 §2),
typed or not. -/
def shapeProperties : List IRI :=
  (readProperties.filter fun p =>
    ![sh.path, sh.deactivated, sh.severity, sh.message, sh.values, sh.defaultValue].contains p) ++
    [sh.iri "target"]

/-- The severities of the SHACL 1.2 default conformance. -/
def countedSeverities : List Term := [sh.Violation, sh.Warning, sh.Info].map .iri

/-- Whether an IRI is in the SHACL namespace. -/
def isSh (p : IRI) : Bool := p.val.startsWith sh.ns

section

variable {G : Graph} (X : GIdx G)

/-- The triples with a predicate, from the index. -/
private def withPred (p : IRI) : List Triple := X.byPred.get.getD (.iri p) []

/-- The parameters of the constraint components the shapes graph declares, each with its
component (SHACL §6.2). -/
private def declaredParameters : List (IRI × Term) :=
  (withPred X (sh.iri "parameter")).flatMap fun t =>
    if instB X t.s (.iri (sh.iri "ConstraintComponent")) then
      (valueNodesX X (.pred sh.path) t.o).filterMap fun
        | .iri p => if readProperties.contains p then none else some (p, t.s)
        | _ => none
    else []

-- @tg: implements:: [[openspec:shacl12-core#Settings per constraint]]
/-- The values of `q` on the reifiers of the triple `n p v`. -/
@[no_expose] def reifiedValues (n : Term) (p : IRI) (v q : Term) : List Term :=
  match q with
  | .iri q => (reifiersX X (some (.pred p)) n v).flatMap (valueNodesX X (.pred q))
  | _ => []

private def several (n : Term) (p : IRI) : String :=
  s!"{n.toNTriples} has several values of {(Term.iri p).toNTriples}, so reading it would pick one"

private def unsupported (n : Term) (what : String) : String :=
  s!"{n.toNTriples} uses {what}, which LeanRDF does not support; \
    it is refused, not ignored, because the data would be validated without it"

/-- Whether a term is `"true"^^xsd:boolean`, the only value that turns on a boolean parameter
(`"1"^^xsd:boolean` does not, as the W3C test `uniqueLang-002` checks). -/
def isTrue (t : Term) : Bool := t == .lit (.typed "true" ⟨Xsd.ns ++ "boolean"⟩)

/-- Whether the constraint of the triple `n p v` is deactivated. -/
@[no_expose] def deactivatedTriple (n : Term) (p : IRI) (v : Term) : Bool :=
  (reifiedValues X n p v (.iri sh.deactivated)).any isTrue

/-- The values of a parameter whose constraints are not deactivated. -/
@[no_expose] def activeValues (n : Term) (p : IRI) : List Term :=
  (valueNodesX X (.pred p) n).filter fun v => !deactivatedTriple X n p v

/-- The properties of a shape that are no parameters: targets, path and the shape's settings. -/
def structural : List IRI :=
  [sh.targetNode, sh.targetClass, sh.targetSubjectsOf, sh.targetObjectsOf, sh.path,
   sh.deactivated, sh.severity, sh.message, sh.values, sh.defaultValue, sh.condition,
   sh.targetWhere]

/-- Whether a reifier of a triple with predicate `p` may have the property `q`: any parameter,
also one LeanRDF does not implement, may be deactivated, and one it reads may have a severity
and a message. A severity or message of `sh:property` would compete with the property shape's. -/
def settingAllowed (p q : IRI) : Bool :=
  !structural.contains p && (q == sh.deactivated ||
    (readProperties.contains p && p != sh.property && (q == sh.severity || q == sh.message)))

-- @tg: implements:: [[openspec:shacl-core#Unsupported shapes are input errors]]
-- @tg: implements:: [[openspec:shacl-core#Ill-formed shapes are input errors]] {note: "several values"}
/-- Refuse a shape that uses something the validator would leave out, or that has two values of
a single-valued property. -/
@[no_expose] def checkShape (n : Term) : Except String Unit := do
  let deactivated := valueNodesX X (.pred sh.deactivated) n
  if 1 < deactivated.length then throw (several n sh.deactivated)
  if deactivated.any isTrue then return
  for p in singleValued do
    if 1 < (activeValues X n p).length then throw (several n p)
  let declared := declaredParameters X
  for t in X.bySubj.get.getD n [] do
    if let .iri p := t.p then
      if deactivatedTriple X n p t.o then continue
      if isSh p && !readProperties.contains p && !nonValidating.contains p then
        throw (unsupported n (Term.iri p).toNTriples)
      if let some c := declared.lookup p then
        throw (unsupported n s!"{(Term.iri p).toNTriples}, a parameter of the constraint component {c.toNTriples}")
  for t in withPred X rdf.reifies do
    if let .triple s (.iri p) v := t.o then
      if s == n && isSh p then
        if (reifiedValues X n p v (.iri sh.deactivated)).length > 1 then
          if (uniqF (reifiedValues X n p v (.iri sh.deactivated))).length > 1 then
            throw (several n sh.deactivated)
        for u in X.bySubj.get.getD t.s [] do
          if let .iri q := u.p then
            if isSh q then
              let what := s!"{(Term.iri q).toNTriples} on a reifier of its {(Term.iri p).toNTriples}"
              unless settingAllowed p q do throw (unsupported n what)

-- @tg: implements:: [[openspec:shacl12-core#Explicit shape targets]]
/-- The nodes of a shapes graph that are shapes by themselves: typed as one, or a subject of a
target or a constraint parameter, except the values of `sh:parameter` in a constraint
component, which declare a parameter. -/
@[no_expose] def declaredShapes : List Term :=
  let declarations := (withPred X (sh.iri "parameter")).filterMap fun t =>
    if instB X t.s (.iri (sh.iri "ConstraintComponent")) then some t.o else none
  let typed := ((withPred X rdf.type).filter fun t =>
    t.o == .iri sh.NodeShape || t.o == .iri sh.PropertyShape || t.o == .iri sh.ShapeClass).map (·.s)
  let used := (shapeProperties.flatMap fun p => (withPred X p).map (·.s)).filter
    (!declarations.contains ·)
  uniqF (typed ++ used)

-- @tg: implements:: [[openspec:shacl-core#Unsupported shapes are input errors]]
-- @tg: implements:: [[openspec:shacl-core#Ill-formed shapes are input errors]] {note: "undeclared shapes"}
/-- Refuse a shapes graph that asks for something the reader would leave out: an entailment
regime (SHACL §1.5), a target it does not know, or an unsupported or ill-formed shape that no
target reaches (its target may be the misspelt part). Every declared shape is checked, and every
subject of a target or a constraint parameter, except the values of `sh:parameter` in a
constraint component, which declare a parameter and are no shapes. -/
@[no_expose] def checkShapesGraph : Except String Unit := do
  if let t :: _ := withPred X (sh.iri "entailment") then
    throw (unsupported t.s s!"{(Term.iri (sh.iri "entailment")).toNTriples} {t.o.toNTriples}")
  for n in declaredShapes X do
    checkShape X n

end

-- @tg: implements:: [[openspec:shacl-core#Severities under negation]]
-- @tg: implements:: [[openspec:shacl12-conditional#Severities in conditions and selections]]
/-- Refuse a severity the SHACL 1.2 default does not count on a shape that a path of references
with a negative or mixed one leads to: there, counting it makes data conform that a 1.2
processor reports. A deactivated shape is exempt, and so is what only it refers to. -/
@[no_expose] def checkSeverities (σ : Schema) : Except String Unit := do
  let refs := σ.refs
  -- a selecting shape decides what is checked, so it counts like a negative reference
  let mut todo : List Nat := (refs.filterMap fun (i, j, p) =>
    if p != .pos && !(σ.get i).deactivated then some j else none) ++
    σ.shapes.toList.flatMap fun r => if r.deactivated then [] else r.wheres
  let mut seen : Std.HashSet Nat := {}
  for _ in [0:2 * refs.length + todo.length + 1] do
    match todo with
    | [] => break
    | i :: rest =>
      todo := rest
      let r := σ.get i
      unless seen.contains i || r.deactivated do
        seen := seen.insert i
        -- a constraint's own severity counts like the shape's
        if let some s := r.settings.find? fun s => !countedSeverities.contains s.severity then
          throw s!"{r.id.toNTriples} has a constraint with the severity {s.severity.toNTriples} \
            and is read through negation, where SHACL 1.0 and 1.2 give opposite answers"
        unless countedSeverities.contains r.severity do
          throw s!"{r.id.toNTriples} has the severity {r.severity.toNTriples} and is read through \
            negation, where SHACL 1.0 and 1.2 give opposite answers"
        todo := (r.comps.flatMap RComp.refs).map (·.1) ++ r.conditions ++ todo

end LeanRDF.Shacl
