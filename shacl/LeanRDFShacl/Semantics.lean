module
public import LeanRDFShacl.Shapes

@[expose] public section

/-!
# The SHACL Core semantics

When a focus node conforms to a shape (SHACL §3.4, §4), as propositions over the data graph:
value nodes come from the path relation `ValueNode`, counts are stated with lists without
duplicates, and SHACL instances follow `rdfs:subClassOf` in the data graph (§3.2).
-/

namespace LeanRDF.Shacl

open Vocab

variable (G : Graph)

/-- The value nodes of a focus node (§3.3): the focus node itself for a node shape, the path's
value nodes for a property shape. -/
def VN : Option Path → Term → Term → Prop
  | none, x, y => y = x
  -- constant `sh:values` are added to what the path reaches; `sh:defaultValue` stands in when
  -- that leaves nothing (SHACL 1.2 §6.9.4)
  | some (.extended p e d), x, y =>
    ⟨x, .iri p, y⟩ ∈ G ∨ e = some y ∨ (e = none ∧ (∀ z, ⟨x, .iri p, z⟩ ∉ G) ∧ d = some y)
  | some p, x, y => ValueNode G p x y

/-- `v` is a SHACL instance of `c` (§3.2): it has a type that is `c` or a subclass of `c` in
the data graph. -/
def InstanceOf (v c : Term) : Prop :=
  ∃ t, ⟨v, .iri rdf.type, t⟩ ∈ G ∧ ValueNode G (.zeroOrMore (.pred rdfs.subClassOf)) t c

-- @tg: implements:: [[openspec:shacl12-core#Root classes]]
/-- `v` is an IRI that is one of the classes or, transitively, a subclass of one in the data
graph (SHACL 1.2 §4.1.4, `sh:rootClass`). -/
def RootedIn (v : Term) (cs : List Term) : Prop :=
  (∃ i, v = .iri i) ∧ ∃ c ∈ cs, ValueNode G (.zeroOrMore (.pred rdfs.subClassOf)) v c

-- @tg: implements:: [[openspec:shacl-core#SHACL Core semantics]] {note: "components without references"}
-- @tg: implements:: [[openspec:shacl12-core#Explicit shape targets]]
/-- A target selects a focus node (§2.1.3). -/
def TargetHolds : Target → Term → Prop
  | .node t, x => x = t
  | .class_ c, x => InstanceOf G x c
  | .subjectsOf p, x => ∃ o, ⟨x, .iri p, o⟩ ∈ G
  | .objectsOf p, x => ∃ s, ⟨s, .iri p, x⟩ ∈ G
  | .explicit s, x => ⟨x, .iri sh.shape, s⟩ ∈ G

-- @tg: implements:: [[openspec:shacl12-core#List components]]
/-- `v` is a SHACL list with the members `ms` in the data graph: `rdf:nil` without `rdf:first`
or `rdf:rest`, or a node with exactly one of each, whose rest is a list. The definition is
inductive, so a cyclic chain is no list. -/
inductive ListOf : Term → List Term → Prop
  | nil : (∀ o, ⟨.iri rdf.nil, .iri rdf.first, o⟩ ∉ G) → (∀ o, ⟨.iri rdf.nil, .iri rdf.rest, o⟩ ∉ G) →
      ListOf (.iri rdf.nil) []
  | cons {v f r : Term} {ms : List Term} : v ≠ .iri rdf.nil →
      (∀ o, ⟨v, .iri rdf.first, o⟩ ∈ G ↔ o = f) → (∀ o, ⟨v, .iri rdf.rest, o⟩ ∈ G ↔ o = r) →
      ListOf r ms → ListOf v (f :: ms)

-- @tg: implements:: [[openspec:shacl12-core#Unique values]]
/-- `v` has a value for each of the properties, and `w` has exactly the same values for each. -/
def SameKey (props : List IRI) (v w : Term) : Prop :=
  (∀ p ∈ props, ∃ o, ⟨v, .iri p, o⟩ ∈ G) ∧ ∀ p ∈ props, ∀ o, ⟨v, .iri p, o⟩ ∈ G ↔ ⟨w, .iri p, o⟩ ∈ G

/-- `r` reifies the triple of the focus node, the path and a value: `r rdf:reifies <<( x p v )>>`
in the data graph, for a predicate path `p`. -/
def Reifies (path : Option Path) (x v r : Term) : Prop :=
  ∃ p, path.bind Path.predicate = some p ∧ ⟨r, .iri rdf.reifies, .triple x (.iri p) v⟩ ∈ G

-- @tg: implements:: [[openspec:shacl12-core#Property pairs over paths]]
/-- A component that refers to no shape holds at a focus node (§4), given the shape's path. -/
def LocalHolds (path : Option Path) : LocalComp → Term → Prop
  | .test t, x => ∀ v, VN G path x v → t.ok v = true
  | .class_ cs, x => ∀ v, VN G path x v → ∃ c ∈ cs, InstanceOf G v c
  | .rootClass cs, x => ∀ v, VN G path x v → RootedIn G v cs
  | .minCount n, x => ∃ l : List Term, l.Nodup ∧ (∀ y ∈ l, VN G path x y) ∧ n ≤ l.length
  | .maxCount n, x => ∀ l : List Term, l.Nodup → (∀ y ∈ l, VN G path x y) → l.length ≤ n
  | .uniqueLang, x => ∀ y z, VN G path x y → VN G path x z → y ≠ z →
      langKey y = none ∨ langKey y ≠ langKey z
  | .equals p, x => ∀ v, VN G path x v ↔ ValueNode G p x v
  | .disjoint p, x => ∀ v, VN G path x v → ¬ ValueNode G p x v
  | .lessThan p, x => ∀ v w, VN G path x v → ValueNode G p x w → lessB false v w = true
  | .lessThanOrEquals p, x => ∀ v w, VN G path x v → ValueNode G p x w → lessB true v w = true
  | .subsetOf p, x => ∀ v, VN G path x v → ValueNode G p x v
  | .closed allowed, x => ∀ v, VN G path x v → ∀ p o, ⟨v, p, o⟩ ∈ G → ∃ q ∈ allowed, p = .iri q
  | .closedByTypes byClass always, x => ∀ v, VN G path x v → ∀ p o, ⟨v, p, o⟩ ∈ G →
      ∃ q, p = .iri q ∧ (q ∈ always ∨ ∃ t, ⟨v, .iri rdf.type, t⟩ ∈ G ∧ (t, q) ∈ byClass)
  | .hasValue t, x => VN G path x t
  | .minListLength n, x => ∀ v, VN G path x v → ∃ ms, ListOf G v ms ∧ n ≤ ms.length
  | .maxListLength n, x => ∀ v, VN G path x v → ∃ ms, ListOf G v ms ∧ ms.length ≤ n
  | .uniqueMembers on, x => ∀ v, VN G path x v → ∃ ms, ListOf G v ms ∧ (on = true → ms.Nodup)
  | .uniqueValuesFor props targets, x => ∀ v, VN G path x v →
      ∀ w, (∃ tg ∈ targets, TargetHolds G tg w) → w ≠ v → ¬ SameKey G props v w

-- @tg: implements:: [[openspec:shacl-core#SHACL Core semantics]]
mutual
/-- A focus node conforms to a shape (§3.4): the shape is deactivated, or every component holds
when the node conforms to every condition. -/
def Conforms : Shape → Term → Prop
  | .mk _ path _ comps deact _ _ _ conds _, x =>
    deact = true ∨ (AllConform conds x → CompsHold path comps x)
/-- Every component of a list holds. -/
def CompsHold (path : Option Path) : List Component → Term → Prop
  | [], _ => True
  | c :: cs, x => CompHolds path c x ∧ CompsHold path cs x
/-- A component holds at a focus node (§4), given the shape's path. -/
def CompHolds (path : Option Path) : Component → Term → Prop
  | .loc c, x => LocalHolds G path c x
  | .not s, x => ∀ v, VN G path x v → ¬ Conforms s v
  | .and ss, x => ∀ v, VN G path x v → AllConform ss v
  | .or ss, x => ∀ v, VN G path x v → SomeConforms ss v
  | .xone ss, x => ∀ v, VN G path x v → OneConforms ss v
  | .node s, x => ∀ v, VN G path x v → Conforms s v
  | .property s, x => ∀ v, VN G path x v → Conforms s v
  | .qualifiedMin s n sibs, x => ∃ l : List Term, l.Nodup ∧
      (∀ y ∈ l, VN G path x y ∧ Conforms s y ∧ NoneConform sibs y) ∧ n ≤ l.length
  | .qualifiedMax s n sibs, x => ∀ l : List Term, l.Nodup →
      (∀ y ∈ l, VN G path x y ∧ Conforms s y ∧ NoneConform sibs y) → l.length ≤ n
  | .someValue s, x => ∃ v, VN G path x v ∧ Conforms s v
  | .memberShape s, x => ∀ v, VN G path x v → ∃ ms, ListOf G v ms ∧ ∀ m ∈ ms, Conforms s m
  | .reifierShape s required, x => ∀ v, VN G path x v →
      (∀ r, Reifies G path x v r → Conforms s r) ∧ (required = true → ∃ r, Reifies G path x v r)
/-- The node conforms to every shape (`sh:and`). -/
def AllConform : List Shape → Term → Prop
  | [], _ => True
  | s :: ss, v => Conforms s v ∧ AllConform ss v
/-- The node conforms to some shape (`sh:or`). -/
def SomeConforms : List Shape → Term → Prop
  | [], _ => False
  | s :: ss, v => Conforms s v ∨ SomeConforms ss v
/-- The node conforms to none of the shapes (disjoint qualified shapes). -/
def NoneConform : List Shape → Term → Prop
  | [], _ => True
  | s :: ss, v => ¬ Conforms s v ∧ NoneConform ss v
/-- The node conforms to exactly one shape (`sh:xone`). -/
def OneConforms : List Shape → Term → Prop
  | [], _ => False
  | s :: ss, v => (Conforms s v ∧ NoneConform ss v) ∨ (¬ Conforms s v ∧ OneConforms ss v)
end

/-- The nodes of a graph: its subjects and objects. -/
def nodeTerms (G : Graph) : List Term := G.toList.flatMap fun t => [t.s, t.o]

-- @tg: implements:: [[openspec:shacl12-conditional#Targets by shape]]
/-- `x` is a focus node of the shape: a target selects it, or it is a node of the data graph
that conforms to a selecting shape. -/
def IsFocus (s : Shape) (x : Term) : Prop :=
  (∃ tg ∈ s.targets, TargetHolds G tg x) ∨ (x ∈ nodeTerms G ∧ ∃ w ∈ s.wheres, Conforms G w x)

/-- The data graph conforms to the shapes (§3.4): every focus node of every shape conforms. -/
def DataConforms (S : List Shape) : Prop := ∀ s ∈ S, ∀ x, IsFocus G s x → Conforms G s x

end LeanRDF.Shacl
