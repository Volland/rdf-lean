module
public import LeanRDFShacl.Semantics
public import LeanRDFShacl.Index

@[expose] public section

/-!
# The validator

`validate G shapes` computes a validation report (SHACL §3.6): one result per failing value
node for components that test value nodes, one per focus node for counting components, and the
results of a property shape's own validation for `sh:property`. `Correct.lean` proves it
against the semantics. Value nodes, instances and targets are read from the indexes of the data
graph (`GIdx`, built once per validation), which give the same lists as `valueNodes`
(`valueNodesX_eq`) and as filtering `G.toList`.
-/

namespace LeanRDF.Shacl

open Vocab

/-- A validation result (§3.6.2). -/
structure Result where
  focus : Term
  path : Option Path
  value : Option Term
  source : Term
  component : IRI
  severity : Term
  messages : List Term
  deriving Inhabited

/-- What a shape contributes to its results. -/
structure Ctx where
  id : Term
  path : Option Path
  severity : Term
  messages : List Term

/-- The context of one component: its own severity and messages, if it has a setting. -/
def Ctx.setting (k : Ctx) : Option Setting → Ctx
  | some s => { k with severity := s.severity, messages := s.messages }
  | none => k

@[simp] theorem Ctx.setting_id (k : Ctx) (s : Option Setting) : (k.setting s).id = k.id := by
  cases s <;> rfl

@[simp] theorem Ctx.setting_path (k : Ctx) (s : Option Setting) : (k.setting s).path = k.path := by
  cases s <;> rfl

/-- Each component with its setting. -/
def withSettings {α : Type} : List α → List Setting → List (α × Option Setting)
  | [], _ => []
  | c :: cs, ss => (c, ss.head?) :: withSettings cs ss.tail

theorem mem_withSettings {α : Type} {c : α} {s : Option Setting} :
    ∀ {cs : List α} {ss : List Setting}, (c, s) ∈ withSettings cs ss → c ∈ cs
  | [], _, h => absurd h List.not_mem_nil
  | _ :: cs, ss, h => by
    rcases List.mem_cons.1 h with h | h
    · cases h; exact List.mem_cons_self
    · exact List.mem_cons_of_mem _ (mem_withSettings (cs := cs) (ss := ss.tail) h)

/-- A result of the shape at a focus node. -/
def Ctx.mk' (k : Ctx) (x : Term) (v : Option Term) (c : IRI) : Result :=
  { focus := x, path := k.path.map Path.plain, value := v, source := k.id, component := c,
    severity := k.severity, messages := k.messages }

variable {G : Graph} (X : GIdx G)

/-- The value nodes of a focus node, computed. -/
def vals : Option Path → Term → List Term
  | none, x => [x]
  | some (.extended p e d), x =>
    let vs := uniqF (valueNodesX X (.pred p) x ++ e.toList)
    if vs.isEmpty then d.toList else vs
  | some p, x => valueNodesX X p x

/-- `v` is a SHACL instance of `c`, computed. -/
def instB (v c : Term) : Bool :=
  (valueNodesX X (.pred rdf.type) v).any fun t =>
    (valueNodesX X (.zeroOrMore (.pred rdfs.subClassOf)) t).contains c

-- @tg: implements:: [[openspec:shacl12-core#Root classes]]
/-- `v` is rooted in one of the classes (`RootedIn`), computed. -/
def rootedB (v : Term) (cs : List Term) : Bool :=
  (match v with | .iri _ => true | _ => false) &&
    cs.any fun c => (valueNodesX X (.zeroOrMore (.pred rdfs.subClassOf)) v).contains c

/-- The languages, each with its base direction, used by two different value nodes. -/
def dupLangs (vs : List Term) : List (String × Option Direction) :=
  uniq (vs.filterMap fun y => match langKey y with
    | some t => if vs.any (fun z => z != y && langKey z == some t) then some t else none
    | none => none)

/-- Whether a predicate is allowed by `sh:closed`. -/
def allowedB (allowed : List IRI) : Term → Bool
  | .iri q => allowed.contains q
  | _ => false

/-- The path of a `sh:closed` result: the offending predicate. -/
def predPath : Term → Option Path
  | .iri q => some (.pred q)
  | _ => none

/-- The nodes a target selects, computed. -/
def targetNodes : Target → List Term
  | .node t => [t]
  | .class_ c => ((X.byPred.get.getD (.iri rdf.type) []).filter fun t => instB X t.s c).map (·.s)
  | .subjectsOf p => (X.byPred.get.getD (.iri p) []).map (·.s)
  | .objectsOf p => (X.byPred.get.getD (.iri p) []).map (·.o)
  | .explicit s => ((X.byPred.get.getD (.iri sh.shape) []).filter fun t => t.o == s).map (·.s)

-- @tg: implements:: [[openspec:shacl12-core#List components]]
/-- The members of the list `v`, walking at most `fuel` nodes (`listB_iff`). -/
def listB : Nat → Term → Option (List Term)
  | 0, _ => none
  | n + 1, v =>
    let firsts := valueNodesX X (.pred rdf.first) v
    let rests := valueNodesX X (.pred rdf.rest) v
    if v = .iri rdf.nil then
      if firsts.isEmpty && rests.isEmpty then some [] else none
    else match firsts, rests with
      | [f], [r] => (listB n r).map (f :: ·)
      | _, _ => none

/-- The list `v`, if it is one. -/
def listX (v : Term) : Option (List Term) := listB X (G.toList.length + 1) v

-- @tg: implements:: [[openspec:shacl12-core#Closing by types]]
/-- The predicates closing by types allows a node. -/
def allowedByTypes (byClass : List (Term × IRI)) (always : List IRI) (v : Term) : List IRI :=
  always ++ (valueNodesX X (.pred rdf.type) v).flatMap fun t =>
    (byClass.filter fun e => e.1 == t).map (·.2)

/-- The results of closing a value node to the allowed predicates. -/
def closedResults (k : Ctx) (x v : Term) (allowed : List IRI) (c : IRI) : List Result :=
  ((X.bySubj.get.getD v []).filter fun t => !allowedB allowed t.p).map fun t =>
    { k.mk' x (some t.o) c with path := predPath t.p }

-- @tg: implements:: [[openspec:shacl12-core#Unique values]]
/-- `SameKey`, computed. -/
def sameKeyB (props : List IRI) (v w : Term) : Bool :=
  props.all fun p =>
    let a := valueNodesX X (.pred p) v
    let b := valueNodesX X (.pred p) w
    !a.isEmpty && a.all b.contains && b.all a.contains

-- @tg: implements:: [[openspec:shacl12-core#Property pairs over paths]]
/-- The results of a component that refers to no shape, at a focus node. -/
def localResults (k : Ctx) : LocalComp → Term → List Result
  | .test t, x => ((vals X k.path x).filter fun v => !t.ok v).map fun v => k.mk' x (some v) t.iri
  | .class_ cs, x =>
    ((vals X k.path x).filter fun v => !cs.any (instB X v)).map fun v =>
      k.mk' x (some v) (LocalComp.class_ cs).iri
  | .rootClass cs, x =>
    ((vals X k.path x).filter fun v => !rootedB X v cs).map fun v =>
      k.mk' x (some v) (LocalComp.rootClass cs).iri
  | .minCount n, x =>
    if (vals X k.path x).length < n then [k.mk' x none (LocalComp.minCount n).iri] else []
  | .maxCount n, x =>
    if n < (vals X k.path x).length then [k.mk' x none (LocalComp.maxCount n).iri] else []
  | .uniqueLang, x => (dupLangs (vals X k.path x)).map fun _ => k.mk' x none LocalComp.uniqueLang.iri
  | .equals p, x =>
    let vs := vals X k.path x
    let os := valueNodesX X p x
    ((vs.filter fun v => !os.contains v) ++ (os.filter fun o => !vs.contains o)).map fun v =>
      k.mk' x (some v) (LocalComp.equals p).iri
  | .disjoint p, x =>
    ((vals X k.path x).filter fun v => (valueNodesX X p x).contains v).map fun v =>
      k.mk' x (some v) (LocalComp.disjoint p).iri
  | .lessThan p, x =>
    ((vals X k.path x).flatMap fun v =>
      ((valueNodesX X p x).filter fun w => !lessB false v w).map fun _ => v).map fun v =>
      k.mk' x (some v) (LocalComp.lessThan p).iri
  | .lessThanOrEquals p, x =>
    ((vals X k.path x).flatMap fun v =>
      ((valueNodesX X p x).filter fun w => !lessB true v w).map fun _ => v).map fun v =>
      k.mk' x (some v) (LocalComp.lessThanOrEquals p).iri
  | .subsetOf p, x =>
    ((vals X k.path x).filter fun v => !(valueNodesX X p x).contains v).map fun v =>
      k.mk' x (some v) (LocalComp.subsetOf p).iri
  | .closed allowed, x =>
    (vals X k.path x).flatMap fun v => closedResults X k x v allowed (LocalComp.closed allowed).iri
  | .closedByTypes byClass always, x =>
    (vals X k.path x).flatMap fun v => closedResults X k x v (allowedByTypes X byClass always v)
      (LocalComp.closedByTypes byClass always).iri
  | .hasValue t, x =>
    if (vals X k.path x).contains t then [] else [k.mk' x none (LocalComp.hasValue t).iri]
  | .minListLength n, x =>
    ((vals X k.path x).filter fun v => !(listX X v).any (n ≤ ·.length)).map fun v =>
      k.mk' x (some v) (LocalComp.minListLength n).iri
  | .maxListLength n, x =>
    ((vals X k.path x).filter fun v => !(listX X v).any (·.length ≤ n)).map fun v =>
      k.mk' x (some v) (LocalComp.maxListLength n).iri
  | .uniqueMembers on, x =>
    ((vals X k.path x).filter fun v => !(listX X v).any fun ms => !on || decide ms.Nodup).map fun v =>
      k.mk' x (some v) (LocalComp.uniqueMembers on).iri
  | .uniqueValuesFor props targets, x =>
    let others := uniqF (targets.flatMap (targetNodes X))
    ((vals X k.path x).filter fun v => others.any fun w => w != v && sameKeyB X props v w).map fun v =>
      -- at a node shape the value is the focus node itself, and the report leaves it out
      k.mk' x (k.path.map fun _ => v) (LocalComp.uniqueValuesFor props targets).iri

/-- The reifiers of the triple of the focus node, the path and a value (`Reifies`). -/
def reifiersX (path : Option Path) (x v : Term) : List Term :=
  match path.bind Path.predicate with
  | some p =>
    uniqF (((X.byObj.get.getD (.triple x (.iri p) v) []).filter fun t => t.p == .iri rdf.reifies).map (·.s))
  | _ => []

-- @tg: implements:: [[openspec:shacl12-core#Reifier shapes]]
-- @tg: implements:: [[openspec:shacl12-core#Required reification]]
/-- The values `sh:reifierShape` reports: each once per reifier that is not `ok`, and once when
a required reifier is missing. -/
def reifierVals (path : Option Path) (required : Bool) (ok : Term → Bool) (x : Term) : List Term :=
  (vals X path x).flatMap fun v =>
    let rs := reifiersX X path x v
    (rs.filter fun r => !ok r).map (fun _ => v) ++ if required && rs.isEmpty then [v] else []

mutual
-- @tg: implements:: [[openspec:shacl-core#Proven validator]]
/-- The results of validating a focus node against a shape. -/
def results : Shape → Term → List Result
  | .mk id path _ comps deact sev msgs sets conds _, x =>
    if deact then [] else if allOk conds x then compsResults ⟨id, path, sev, msgs⟩ comps sets x
    else []
def compsResults (k : Ctx) : List Component → List Setting → Term → List Result
  | [], _, _ => []
  | c :: cs, sets, x => compResults (k.setting sets.head?) c x ++ compsResults k cs sets.tail x
def compResults (k : Ctx) : Component → Term → List Result
  | .loc c, x => localResults X k c x
  | .not s, x =>
    ((vals X k.path x).filter fun v => (results s v).isEmpty).map fun v =>
      k.mk' x (some v) (.not s : Component).iri
  | .and ss, x =>
    ((vals X k.path x).filter fun v => !allOk ss v).map fun v => k.mk' x (some v) (.and ss : Component).iri
  | .or ss, x =>
    ((vals X k.path x).filter fun v => !someOk ss v).map fun v => k.mk' x (some v) (.or ss : Component).iri
  | .xone ss, x =>
    ((vals X k.path x).filter fun v => !oneOk ss v).map fun v => k.mk' x (some v) (.xone ss : Component).iri
  | .node s, x =>
    ((vals X k.path x).filter fun v => !(results s v).isEmpty).map fun v =>
      k.mk' x (some v) (.node s : Component).iri
  | .property s, x => (vals X k.path x).flatMap fun v => results s v
  | .qualifiedMin s n sibs, x =>
    if ((vals X k.path x).filter fun v => (results s v).isEmpty && noneOk sibs v).length < n
    then [k.mk' x none (.qualifiedMin s n sibs : Component).iri] else []
  | .qualifiedMax s n sibs, x =>
    if n < ((vals X k.path x).filter fun v => (results s v).isEmpty && noneOk sibs v).length
    then [k.mk' x none (.qualifiedMax s n sibs : Component).iri] else []
  | .someValue s, x =>
    if (vals X k.path x).any fun v => (results s v).isEmpty then []
    else [k.mk' x none (.someValue s : Component).iri]
  | .memberShape s, x =>
    ((vals X k.path x).filter fun v => !(listX X v).any fun ms => ms.all fun m => (results s m).isEmpty).map
      fun v => k.mk' x (some v) (.memberShape s : Component).iri
  | .reifierShape s required, x =>
    (reifierVals X k.path required (fun r => (results s r).isEmpty) x).map fun v =>
      k.mk' x (some v) (.reifierShape s required : Component).iri
def allOk : List Shape → Term → Bool
  | [], _ => true
  | s :: ss, v => (results s v).isEmpty && allOk ss v
def someOk : List Shape → Term → Bool
  | [], _ => false
  | s :: ss, v => (results s v).isEmpty || someOk ss v
def noneOk : List Shape → Term → Bool
  | [], _ => true
  | s :: ss, v => !(results s v).isEmpty && noneOk ss v
def oneOk : List Shape → Term → Bool
  | [], _ => false
  | s :: ss, v => ((results s v).isEmpty && noneOk ss v) || (!(results s v).isEmpty && oneOk ss v)
end

/-- The focus nodes of a shape, each once. -/
def focusNodes (s : Shape) : List Term :=
  uniqF (s.targets.flatMap (targetNodes X) ++
    if s.wheres.isEmpty then [] else (uniqF (nodeTerms G)).filter fun x => someOk X s.wheres x)

/-- A validation report (§3.6.1). -/
structure Report where
  conforms : Bool
  results : List Result
  deriving Inhabited

/-- Validate the data graph against the shapes, with its indexes built once. -/
def validate (G : Graph) (S : List Shape) : Report :=
  let X := GIdx.build G
  let rs := S.flatMap fun s => (focusNodes X s).flatMap (results X s)
  { conforms := rs.isEmpty, results := rs }

end LeanRDF.Shacl
