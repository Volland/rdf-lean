module
public import LeanRDFShacl.CorrectSchema

@[expose] public section

/-!
# The SHACL 1.2 additions are conservative

`SchemaConforms10` restates the semantics as it was for SHACL 1.0, before the 1.2 components:
each component by its old meaning, value nodes by the path alone, and no `sh:shape` target.
`schemaConforms_conservative` proves it equivalent to `SchemaConforms` when the schema uses only
the components and paths of SHACL 1.0, the data has no `sh:shape` triple and no literal with a
base direction.
-/

namespace LeanRDF.Shacl

open Vocab

/-! ## What SHACL 1.0 has -/

/-- A term test of SHACL 1.0: a single datatype and a single node kind. -/
def TermTest.Is10 : TermTest → Prop
  | .datatype ds => ∃ d, ds = [d]
  | .nodeKind ks => ∃ k, ks = [k]
  | _ => True

/-- A component of SHACL 1.0 that refers to no shape: no union, and predicates for the property
pairs. -/
def LocalComp.Is10 : LocalComp → Prop
  | .test t => t.Is10
  | .class_ cs => ∃ c, cs = [c]
  | .equals p | .disjoint p | .lessThan p | .lessThanOrEquals p => ∃ q, p = .pred q
  | .minCount _ | .maxCount _ | .uniqueLang | .closed _ | .hasValue _ => True
  | _ => False

/-- A component of SHACL 1.0. -/
def RComp.Is10 : RComponent → Prop
  | .loc c => c.Is10
  | .someValue _ | .memberShape _ | .reifierShape .. => False
  | _ => True

/-- A schema of SHACL 1.0: its components, and no path with a constant. -/
def Schema.Is10 (σ : Schema) : Prop :=
  ∀ i, (σ.get i).conditions = [] ∧ (σ.get i).wheres = [] ∧ (∀ c ∈ (σ.get i).comps, c.Is10) ∧
    ∀ p, (σ.get i).path = some p → p.constants = [] ∧
    ∀ q e d, p ≠ .extended q e d

/-- Data SHACL 1.0 reads the same way: no `sh:shape` triple and no base direction. -/
structure Data10 (G : Graph) : Prop where
  noShape : ∀ x s, ⟨x, .iri sh.shape, s⟩ ∉ G
  noDirection : ∀ v ∈ graphTerms G, ∀ s t d, v ≠ .lit (.dirLang s t d)

/-! ## The SHACL 1.0 semantics -/

section

variable (G : Graph)

/-- A term test with its SHACL 1.0 meaning. -/
def TermTest.ok10 : TermTest → Term → Bool
  | .datatype [d], .lit l => l.datatype == d && (!recognized d || l.value?.isSome)
  | .datatype _, _ => false
  | .nodeKind [k], v => k.holds v
  | t, v => t.ok v

/-- The value nodes of SHACL 1.0: those of the path alone. -/
def VN10 : Option Path → Term → Term → Prop
  | none, x, y => y = x
  | some p, x, y => ValueNode G p x y

/-- A component that refers to no shape, with its SHACL 1.0 meaning. -/
def LocalHolds10 (path : Option Path) : LocalComp → Term → Prop
  | .test t, x => ∀ v, VN10 G path x v → t.ok10 v = true
  | .class_ [c], x => ∀ v, VN10 G path x v → InstanceOf G v c
  | .minCount n, x => ∃ l : List Term, l.Nodup ∧ (∀ y ∈ l, VN10 G path x y) ∧ n ≤ l.length
  | .maxCount n, x => ∀ l : List Term, l.Nodup → (∀ y ∈ l, VN10 G path x y) → l.length ≤ n
  | .uniqueLang, x => ∀ y z, VN10 G path x y → VN10 G path x z → y ≠ z →
      langOf y = none ∨ langOf y ≠ langOf z
  | .equals (.pred p), x => ∀ v, VN10 G path x v ↔ ⟨x, .iri p, v⟩ ∈ G
  | .disjoint (.pred p), x => ∀ v, VN10 G path x v → ⟨x, .iri p, v⟩ ∉ G
  | .lessThan (.pred p), x => ∀ v w, VN10 G path x v → ⟨x, .iri p, w⟩ ∈ G → lessB false v w = true
  | .lessThanOrEquals (.pred p), x => ∀ v w, VN10 G path x v → ⟨x, .iri p, w⟩ ∈ G →
      lessB true v w = true
  | .closed allowed, x => ∀ v, VN10 G path x v → ∀ p o, ⟨v, p, o⟩ ∈ G → ∃ q ∈ allowed, p = .iri q
  | .hasValue t, x => VN10 G path x t
  | _, _ => True

/-- `CompHoldsR` for the SHACL 1.0 components. -/
def CompHoldsR10 (P N : Term → Nat → Prop) (path : Option Path) : RComponent → Term → Prop
  | .loc c, x => LocalHolds10 G path c x
  | .not j, x => ∀ v, VN10 G path x v → ¬ N v j
  | .and js, x => ∀ v, VN10 G path x v → ∀ j ∈ js, P v j
  | .or js, x => ∀ v, VN10 G path x v → ∃ j ∈ js, P v j
  | .xone js, x => ∀ v, VN10 G path x v → OneR P N js v
  | .node j, x => ∀ v, VN10 G path x v → P v j
  | .property j, x => ∀ v, VN10 G path x v → P v j
  | .qualifiedMin j n sibs, x => ∃ l : List Term, l.Nodup ∧
      (∀ y ∈ l, VN10 G path x y ∧ P y j ∧ ∀ k ∈ sibs, ¬ N y k) ∧ n ≤ l.length
  | .qualifiedMax j n sibs, x => ∀ l : List Term, l.Nodup →
      (∀ y ∈ l, VN10 G path x y ∧ N y j ∧ ∀ k ∈ sibs, ¬ P y k) → l.length ≤ n
  | _, _ => True

/-- A SHACL 1.0 target. -/
def TargetHolds10 : Target → Term → Prop
  | .node t, x => x = t
  | .class_ c, x => InstanceOf G x c
  | .subjectsOf p, x => ∃ o, ⟨x, .iri p, o⟩ ∈ G
  | .objectsOf p, x => ∃ s, ⟨s, .iri p, x⟩ ∈ G
  | .explicit _, _ => False

variable (σ : Schema)

/-- The violation operator of SHACL 1.0. -/
def violOp10 (V W : Assign) : Assign := fun x i =>
  (σ.get i).deactivated = false ∧
    ∃ c ∈ (σ.get i).comps, ¬ CompHoldsR10 G (fun v j => ¬ V v j) (fun v j => ¬ W v j) (σ.get i).path c x

/-- The certain violations of SHACL 1.0. -/
def certain10 : Assign := lfp fun W => lfp fun V => violOp10 G σ V (lfp fun U => violOp10 G σ U W)

/-- The data graph conforms to the schema, by the SHACL 1.0 semantics. -/
def SchemaConforms10 : Prop :=
  ∀ i < σ.size, ∀ x, (∃ tg ∈ (σ.get i).targets, TargetHolds10 G tg x) →
    ¬ certain10 G σ x i ∧ ¬ lfp (fun V => violOp10 G σ V (certain10 G σ)) x i

end

/-! ## Equivalence -/

section

variable {G : Graph}

private theorem vn10 {path : Option Path} (hp : ∀ p, path = some p → ∀ q e d, p ≠ .extended q e d)
    {x v : Term} : VN G path x v ↔ VN10 G path x v := by
  cases path with
  | none => exact Iff.rfl
  | some p =>
    cases p with
    | extended q e d => exact absurd rfl (hp _ rfl q e d)
    | _ => exact Iff.rfl

private theorem ok10 {t : TermTest} (h : t.Is10) (v : Term) : t.ok v = t.ok10 v := by
  cases t with
  | datatype ds =>
    obtain ⟨d, rfl⟩ := h
    cases v <;> simp [TermTest.ok, TermTest.ok10]
  | nodeKind ks =>
    obtain ⟨k, rfl⟩ := h
    simp [TermTest.ok, TermTest.ok10]
  | _ => rfl

private theorem langKey_of {v : Term} (h : ∀ s t d, v ≠ .lit (.dirLang s t d)) :
    langKey v = (langOf v).map (·, none) := by
  cases v with
  | lit l =>
    cases l with
    | dirLang s t d => exact absurd rfl (h s t d)
    | _ => rfl
  | _ => rfl

/-- Without base directions in the data, two different value nodes have the same language by
`langKey` exactly when they have by `langOf`. -/
private theorem uniqueLang10 (hd : Data10 G) {path : Option Path}
    (hp : ∀ p, path = some p → ∀ q e d, p ≠ .extended q e d) {x y z : Term}
    (hy : VN G path x y) (hz : VN G path x z) (hne : y ≠ z) :
    (langKey y = none ∨ langKey y ≠ langKey z) ↔ (langOf y = none ∨ langOf y ≠ langOf z) := by
  have mem : y ∈ graphTerms G ∧ z ∈ graphTerms G := by
    cases path with
    | none => exact absurd (hy.trans hz.symm) hne
    | some p =>
      have ends : ∀ w, VN G (some p) x w → x = w ∨ (x ∈ graphTerms G ∧ w ∈ graphTerms G) :=
        fun w hw => ((vn10 hp).1 hw).ends
      rcases ends y hy with rfl | ⟨hx, hy'⟩ <;> rcases ends z hz with rfl | ⟨hx', hz'⟩
      · exact absurd rfl hne
      · exact ⟨hx', hz'⟩
      · exact ⟨hy', hx⟩
      · exact ⟨hy', hz'⟩
  rw [langKey_of (hd.noDirection y mem.1), langKey_of (hd.noDirection z mem.2)]
  have inj : Function.Injective fun t : String => (t, (none : Option Direction)) :=
    fun a b h => (Prod.mk.inj h).1
  rw [Option.map_eq_none_iff]
  exact or_congr Iff.rfl (not_congr ⟨fun h => Option.map_injective inj h, fun h => by rw [h]⟩)

private theorem local10 (hd : Data10 G) {path : Option Path}
    (hp : ∀ p, path = some p → ∀ q e d, p ≠ .extended q e d) {c : LocalComp} (h : c.Is10)
    (x : Term) : LocalHolds G path c x ↔ LocalHolds10 G path c x := by
  cases c with
  | test t => simp only [LocalHolds, LocalHolds10, vn10 hp, ok10 h]
  | class_ cs =>
    obtain ⟨c, rfl⟩ := h
    simp only [LocalHolds, LocalHolds10, vn10 hp, List.mem_singleton, exists_eq_left]
  | uniqueLang =>
    simp only [LocalHolds, LocalHolds10]
    refine forall_congr' fun y => forall_congr' fun z => ?_
    constructor
    · intro hh hy hz hne
      have hy' := (vn10 hp).2 hy
      have hz' := (vn10 hp).2 hz
      exact (uniqueLang10 hd hp hy' hz' hne).1 (hh hy' hz' hne)
    · intro hh hy hz hne
      exact (uniqueLang10 hd hp hy hz hne).2 (hh ((vn10 hp).1 hy) ((vn10 hp).1 hz) hne)
  | equals q =>
    obtain ⟨q, rfl⟩ := h
    simp only [LocalHolds, LocalHolds10, vn10 hp, pred_iff]
  | disjoint q =>
    obtain ⟨q, rfl⟩ := h
    simp only [LocalHolds, LocalHolds10, vn10 hp, pred_iff]
  | lessThan q =>
    obtain ⟨q, rfl⟩ := h
    simp only [LocalHolds, LocalHolds10, vn10 hp, pred_iff]
  | lessThanOrEquals q =>
    obtain ⟨q, rfl⟩ := h
    simp only [LocalHolds, LocalHolds10, vn10 hp, pred_iff]
  | minCount n => simp only [LocalHolds, LocalHolds10, vn10 hp]
  | maxCount n => simp only [LocalHolds, LocalHolds10, vn10 hp]
  | closed a => simp only [LocalHolds, LocalHolds10, vn10 hp]
  | hasValue t => simp only [LocalHolds, LocalHolds10, vn10 hp]
  | _ => exact h.elim

private theorem comp10 (hd : Data10 G) {path : Option Path}
    (hp : ∀ p, path = some p → ∀ q e d, p ≠ .extended q e d) {c : RComponent} (h : c.Is10)
    (P N : Term → Nat → Prop) (x : Term) :
    CompHoldsR G P N path c x ↔ CompHoldsR10 G P N path c x := by
  cases c with
  | loc c => exact local10 hd hp h x
  | someValue j => exact h.elim
  | memberShape j => exact h.elim
  | reifierShape j r => exact h.elim
  | _ => simp only [CompHoldsR, CompHoldsR10, vn10 hp]

private theorem violOp10_eq (hd : Data10 G) {σ : Schema} (hσ : σ.Is10) (V W : Assign) :
    violOp G σ V W = violOp10 G σ V W := by
  funext x i
  refine propext (and_congr_right fun _ => ?_)
  rw [(hσ i).1]
  refine (and_iff_right fun _ h => absurd h List.not_mem_nil).trans
    (exists_congr fun c => and_congr_right fun hc => ?_)
  exact not_congr (comp10 hd (fun p h => ((hσ i).2.2.2 p h).2) ((hσ i).2.2.1 c hc) _ _ x)

-- @tg: implements:: [[openspec:shacl12-core#Theorems keep their statements]] {note: "schemaConforms_conservative"}
/-- For a SHACL 1.0 schema on data that uses nothing of SHACL 1.2, conformance is what it was. -/
theorem schemaConforms_conservative {σ : Schema} (hσ : σ.Is10) (hd : Data10 G) :
    SchemaConforms G σ ↔ SchemaConforms10 G σ := by
  have op : violOp G σ = violOp10 G σ := by
    funext V W; exact violOp10_eq hd hσ V W
  have hcert : certain G σ = certain10 G σ := by
    show lfp (fun W => lfp fun V => violOp G σ V (lfp fun U => violOp G σ U W)) = _
    rw [op]
    rfl
  have hpos : possible G σ = lfp (fun V => violOp10 G σ V (certain10 G σ)) := by
    show lfp (fun V => violOp G σ V (certain G σ)) = _
    rw [op, hcert]
  have focus : ∀ i x, MayFocus G σ i x ↔ ∃ tg ∈ (σ.get i).targets, TargetHolds10 G tg x := by
    intro i x
    have selected : MayFocus G σ i x ↔ IsFocusR G (σ.get i) x := by
      unfold MayFocus
      rw [(hσ i).2.1]
      exact or_iff_left fun ⟨_, _, h, _⟩ => absurd h List.not_mem_nil
    rw [selected]
    refine exists_congr fun tg => and_congr_right fun _ => ?_
    cases tg with
    | explicit s => exact iff_of_false (hd.noShape x s) id
    | _ => exact Iff.rfl
  simp only [SchemaConforms, SchemaConforms10, typing_conforms, focus, hcert, hpos]

end

end LeanRDF.Shacl
