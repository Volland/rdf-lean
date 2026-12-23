module
public import LeanRDFShacl.ValidateSchema

@[expose] public section

/-!
# The schema validator is correct

`compResultsR_nil`: a component has no results exactly when `CompHoldsR` holds with the
readings given to it, so `violB` is `violOp` (`violB_iff`). On a set of pairs closed under the
pairs a typing reads (`Closed`), the operators restricted to the set are exact
(`violOp_le_onU`), and so are their least fixpoints computed by iteration (`lfpB_spec`):
`stableB`, `certainB` and the possible violations compute `stable`, `certain` and `possible`
there. The pairs reached from the focus pairs are such a set, computed by `closureL` within the
domain, so `typingB_eq` and the report theorems `validateSchema_conforms`,
`validateSchema_sound` and `validateSchema_undetermined` follow.
-/

namespace LeanRDF.Shacl

open Vocab

/-! ## Components -/

section Comp

variable {G : Graph} (X : GIdx G)

theorem oneB_iff (pB nB : Term → Nat → Bool) : ∀ (js : List Nat) (v : Term),
    oneB pB nB js v = true ↔ OneR (fun v j => pB v j = true) (fun v j => nB v j = true) js v
  | [], v => by simp [oneB, OneR]
  | j :: js, v => by
    rw [oneB, OneR, ← oneB_iff pB nB js v]
    simp

theorem compResultsR_nil (k : Ctx) (pB nB : Term → Nat → Bool) : ∀ (c : RComponent) (x : Term),
    compResultsR X k pB nB c x = [] ↔
      CompHoldsR G (fun v j => pB v j = true) (fun v j => nB v j = true) k.path c x
  | .loc c, x => by rw [compResultsR, CompHoldsR]; exact localResults_nil X k c x
  | .not j, x => by
    rw [compResultsR, CompHoldsR]; exact filter_vals X fun v => by simp
  | .and js, x => by
    rw [compResultsR, CompHoldsR]; exact filter_vals X fun v => by simp [List.all_eq_true]
  | .or js, x => by
    rw [compResultsR, CompHoldsR]; exact filter_vals X fun v => by simp [List.any_eq_true]
  | .xone js, x => by
    rw [compResultsR, CompHoldsR]
    exact filter_vals X fun v => by rw [Bool.not_eq_false', oneB_iff]
  | .node j, x => by
    rw [compResultsR, CompHoldsR]; exact filter_vals X fun v => by simp
  | .property j, x => by
    rw [compResultsR, CompHoldsR]; exact filter_vals X fun v => by simp
  | .qualifiedMin j n sibs, x => by
    rw [compResultsR, CompHoldsR, if_nil, Nat.not_lt]
    refine count_ge ((vals_nodup X _ _).sublist List.filter_sublist) (fun y => ?_) n
    simp [List.mem_filter, mem_vals X, List.all_eq_true]
  | .qualifiedMax j n sibs, x => by
    rw [compResultsR, CompHoldsR, if_nil, Nat.not_lt]
    refine count_le ((vals_nodup X _ _).sublist List.filter_sublist) (fun y => ?_) n
    simp [List.mem_filter, mem_vals X, List.all_eq_true]
  | .someValue j, x => by
    rw [compResultsR, CompHoldsR, unless_nil, List.any_eq_true]
    exact exists_congr fun v => by rw [mem_vals X]
  | .memberShape j, x => by
    rw [compResultsR, CompHoldsR]
    exact filter_vals X fun v => by
      rw [Bool.not_eq_false', listX_any]
      exact exists_congr fun ms => and_congr_right fun _ => by rw [List.all_eq_true]
  | .reifierShape j required, x => by
    rw [compResultsR, CompHoldsR, List.map_eq_nil_iff, reifierVals_nil]

/-- A component's results name the shape, the component and the focus node. -/
theorem compResultsR_own {k : Ctx} {pB nB : Term → Nat → Bool} {c : RComponent} {x : Term}
    {r : Result} (h : r ∈ compResultsR X k pB nB c x) :
    r.source = k.id ∧ r.component = c.iri ∧ r.focus = x := by
  cases c <;> simp only [compResultsR] at h
  case loc c => exact localResults_own X h
  all_goals first
    | (obtain ⟨_, _, rfl⟩ := List.mem_map.1 h; exact ⟨rfl, rfl, rfl⟩)
    | (obtain ⟨_, _, h⟩ := List.mem_flatMap.1 h
       obtain ⟨_, _, rfl⟩ := List.mem_map.1 h; exact ⟨rfl, rfl, rfl⟩)
    | (split at h
       · rw [List.mem_singleton] at h; subst h; exact ⟨rfl, rfl, rfl⟩
       · exact absurd h List.not_mem_nil)
    | (split at h
       · exact absurd h List.not_mem_nil
       · rw [List.mem_singleton] at h; subst h; exact ⟨rfl, rfl, rfl⟩)

/-- `violB` is the violation operator with the readings it is given. -/
theorem violB_iff (σ : Schema) (B W : Term → Nat → Bool) (x : Term) (i : Nat) :
    violB X σ (fun v j => !B v j) (fun v j => !W v j) x i = true ↔
      violOp G σ (fun v j => B v j = true) (fun v j => W v j = true) x i := by
  have e1 : (fun v j => (!B v j) = true) = (fun v j => ¬ B v j = true) := by funext v j; simp
  have e2 : (fun v j => (!W v j) = true) = (fun v j => ¬ W v j = true) := by funext v j; simp
  have hc : ∀ c, (!(compResultsR X (σ.get i).ctx (fun v j => !B v j) (fun v j => !W v j) c x).isEmpty)
      = true ↔ ¬ CompHoldsR G (fun v j => ¬ B v j = true) (fun v j => ¬ W v j = true) (σ.get i).path c x := by
    intro c
    rw [← e1, ← e2]
    have := compResultsR_nil X (σ.get i).ctx (fun v j => !B v j) (fun v j => !W v j) c x
    rw [show (σ.get i).ctx.path = (σ.get i).path from rfl] at this
    rw [← this]
    simp
  simp only [violB, violOp, Bool.and_eq_true, List.any_eq_true, List.all_eq_true, hc]
  simp [and_assoc]

end Comp

/-! ## Finite assignments and their least fixpoints -/

section Loop

variable (U : List (Term × Nat))

/-- A well-formed finite assignment on `U`: its pairs are in `U` and it counts them. -/
def BSet.WF (B : BSet) : Prop :=
  (∀ x i, B.mem x i = true → (x, i) ∈ U) ∧ B.count = (U.filter fun p => B.mem p.1 p.2).length

theorem mem_matB {f : Term → Nat → Bool} {x : Term} {i : Nat} :
    (matB U f).mem x i = true ↔ (x, i) ∈ U ∧ f x i = true := by
  simp [matB, BSet.mem, Std.HashSet.contains_ofList, List.mem_filter]

theorem wf_matB (f : Term → Nat → Bool) : (matB U f).WF U := by
  refine ⟨fun x i h => ((mem_matB U).1 h).1, ?_⟩
  show (U.filter fun p => f p.1 p.2).length = _
  congr 1
  apply List.filter_congr
  intro p hp
  have := (mem_matB U (f := f) (x := p.1) (i := p.2))
  cases h : f p.1 p.2
  · cases h' : (matB U f).mem p.1 p.2
    · rfl
    · rw [this.1 h'|>.2] at h; exact absurd h (by decide)
  · exact (this.2 ⟨hp, h⟩).symm

theorem mem_empty {x : Term} {i : Nat} : BSet.empty.mem x i = false := by
  simp [BSet.empty, BSet.mem]

theorem wf_empty : BSet.empty.WF U :=
  ⟨fun x i h => by rw [mem_empty] at h; exact absurd h Bool.false_ne_true,
    by
      show 0 = _
      rw [eq_comm, List.length_eq_zero_iff, List.filter_eq_nil_iff]
      intro p _; simp [BSet.empty, BSet.mem]⟩

/-- The Prop reading of a finite assignment. -/
abbrev BSet.toA (B : BSet) : Assign := fun x i => B.mem x i = true

theorem count_le_length {B : BSet} (h : B.WF U) : B.count ≤ U.length := by
  rw [h.2]; exact List.length_filter_le _ _

theorem fixLoop_spec (next : BSet → BSet) (Ψ : Assign → Assign) (hm : Monotone' Ψ)
    (hnext : ∀ B, B.WF U → (next B).WF U ∧ ∀ x i, (next B).mem x i = true ↔ Ψ B.toA x i) :
    ∀ (n : Nat) (B : BSet), B.WF U → (∀ x i, B.mem x i = true → lfp Ψ x i) →
      (∀ x i, B.mem x i = true → (next B).mem x i = true) → U.length < n + B.count →
        (fixLoop next n B).WF U ∧ ∀ x i, (fixLoop next n B).mem x i = true ↔ lfp Ψ x i
  | 0, B, hB, _, _, hn => absurd (count_le_length U hB) (by omega)
  | n + 1, B, hB, hlo, hup, hn => by
    obtain ⟨hB', hiff⟩ := hnext B hB
    simp only [fixLoop]
    split
    · next heq =>
      refine ⟨hB, fun x i => ⟨hlo x i, fun h => ?_⟩⟩
      have hsub : ∀ a ∈ U, (next B).mem a.1 a.2 = true → B.mem a.1 a.2 = true :=
        Schema.eq_of_length_filter_eq (fun a _ => hup a.1 a.2) (by rw [← hB.2, ← hB'.2, heq])
      refine lfp_le (V := B.toA) (fun y j hy => ?_) h
      have := (hiff y j).2 hy
      exact hsub (y, j) (hB'.1 y j this) this
    · next hne =>
      have hlo' : ∀ x i, (next B).mem x i = true → lfp Ψ x i := fun x i h =>
        lfp_unfold hm (hm _ _ hlo x i ((hiff x i).1 h))
      have hup' : ∀ x i, (next B).mem x i = true → (next (next B)).mem x i = true := fun x i h =>
        ((hnext (next B) hB').2 x i).2 (hm _ _ hup x i ((hiff x i).1 h))
      have hlt : B.count < (next B).count := by
        rw [hB.2, hB'.2]
        have hle := Schema.length_filter_le_of_imp (l := U) (p := fun p => B.mem p.1 p.2)
          (q := fun p => (next B).mem p.1 p.2) (fun a _ => hup a.1 a.2)
        rw [hB.2, hB'.2] at hne
        omega
      exact fixLoop_spec next Ψ hm hnext n (next B) hB' hlo' hup' (by omega)

/-- The computed least fixpoint is the least fixpoint, when `next` computes `Ψ`. -/
theorem lfpB_spec (next : BSet → BSet) (Ψ : Assign → Assign) (hm : Monotone' Ψ)
    (hnext : ∀ B, B.WF U → (next B).WF U ∧ ∀ x i, (next B).mem x i = true ↔ Ψ B.toA x i) :
    (lfpB U next).WF U ∧ ∀ x i, (lfpB U next).mem x i = true ↔ lfp Ψ x i :=
  fixLoop_spec U next Ψ hm hnext _ _ (wf_empty U)
    (fun x i h => by rw [mem_empty] at h; exact absurd h Bool.false_ne_true)
    (fun x i h => by rw [mem_empty] at h; exact absurd h Bool.false_ne_true)
    (by simp [BSet.empty])

end Loop

/-! ## Locality -/

section Local

variable (G : Graph) (σ : Schema) (U : List (Term × Nat))

/-- `U` holds every pair the violation of a pair of `U` reads: each shape a component refers
to, at each node the component reads it at. -/
def Closed : Prop :=
  (∀ x i, (x, i) ∈ U → ∀ c ∈ (σ.get i).comps, ∀ v, ReadsAt G (σ.get i).path c x v →
    ∀ j p, (j, p) ∈ c.refs → (v, j) ∈ U) ∧
  ∀ x i, (x, i) ∈ U → ∀ j ∈ (σ.get i).conditions, (x, j) ∈ U

/-- The operator restricted to `U`. -/
def onU (Φ : Assign → Assign) : Assign → Assign := fun A x i => (x, i) ∈ U ∧ Φ A x i

/-- On `U`, the operator reads its argument on `U` only. -/
def LocalOn (Φ : Assign → Assign) : Prop :=
  ∀ A A' : Assign, (∀ x i, (x, i) ∈ U → (A x i ↔ A' x i)) → ∀ x i, (x, i) ∈ U → (Φ A x i ↔ Φ A' x i)

variable {G σ U}

theorem onU_monotone {Φ : Assign → Assign} (hm : Monotone' Φ) : Monotone' (onU U Φ) :=
  fun V V' h x i hx => ⟨hx.1, hm V V' h x i hx.2⟩

/-- On `U`, the least fixpoint of a local operator is that of its restriction to `U`. -/
theorem lfp_onU {Φ : Assign → Assign} (hm : Monotone' Φ) (hl : LocalOn U Φ) {x : Term} {i : Nat}
    (hx : (x, i) ∈ U) : lfp Φ x i ↔ lfp (onU U Φ) x i := by
  have hle : ∀ y j, lfp (onU U Φ) y j → lfp Φ y j := fun y j h =>
    lfp_le (V := lfp Φ) (fun z k hz => lfp_unfold hm hz.2) h
  constructor
  · intro h
    let V : Assign := fun y j => ((y, j) ∈ U ∧ lfp (onU U Φ) y j) ∨ ((y, j) ∉ U ∧ lfp Φ y j)
    have hVle : ∀ y j, V y j → lfp Φ y j := fun y j h =>
      h.elim (fun h => hle y j h.2) (fun h => h.2)
    have hpre : ∀ y j, Φ V y j → V y j := by
      intro y j hy
      by_cases hU : (y, j) ∈ U
      · refine .inl ⟨hU, ?_⟩
        have hagree : ∀ z k, (z, k) ∈ U → (V z k ↔ lfp (onU U Φ) z k) := fun z k hz =>
          ⟨fun h => h.elim (fun h => h.2) (fun h => absurd hz h.1), fun h => .inl ⟨hz, h⟩⟩
        exact lfp_unfold (onU_monotone hm) ⟨hU, (hl _ _ hagree y j hU).1 hy⟩
      · exact .inr ⟨hU, lfp_unfold hm (hm V _ hVle y j hy)⟩
    have := lfp_le (V := V) hpre h
    exact this.elim (fun h => h.2) (fun h => absurd hx h.1)
  · exact hle x i

/-- Restrictions that agree on `U` have the same least fixpoint. -/
theorem lfp_onU_congr {Φ Φ' : Assign → Assign}
    (h : ∀ A x i, (x, i) ∈ U → (Φ A x i ↔ Φ' A x i)) : lfp (onU U Φ) = lfp (onU U Φ') := by
  have : onU U Φ = onU U Φ' := by
    funext A x i
    exact propext ⟨fun hx => ⟨hx.1, (h A x i hx.1).1 hx.2⟩, fun hx => ⟨hx.1, (h A x i hx.1).2 hx.2⟩⟩
  rw [this]

theorem violOp_local (hU : Closed G σ U) {V W V' W' : Assign}
    (hV : ∀ x i, (x, i) ∈ U → (V x i ↔ V' x i)) (hW : ∀ x i, (x, i) ∈ U → (W x i ↔ W' x i))
    {x : Term} {i : Nat} (hx : (x, i) ∈ U) : violOp G σ V W x i ↔ violOp G σ V' W' x i := by
  have pos : ∀ {c : RComponent} {j : Nat}, j ∈ c.posRefs → ∃ p, (j, p) ∈ c.refs := fun h =>
    (RComp.mem_posRefs.1 h).elim (fun h => ⟨_, h⟩) (fun h => ⟨_, h⟩)
  have neg : ∀ {c : RComponent} {j : Nat}, j ∈ c.negRefs → ∃ p, (j, p) ∈ c.refs := fun h =>
    (RComp.mem_negRefs.1 h).elim (fun h => ⟨_, h⟩) (fun h => ⟨_, h⟩)
  constructor
  · exact violOp_le_on
      (fun c hc v hv j hj h => let ⟨p, hp⟩ := pos hj; (hV v j (hU.1 x i hx c hc v hv j p hp)).1 h)
      (fun c hc v hv j hj h => let ⟨p, hp⟩ := neg hj; (hW v j (hU.1 x i hx c hc v hv j p hp)).2 h)
      (fun j hj h => (hW x j (hU.2 x i hx j hj)).2 h)
  · exact violOp_le_on
      (fun c hc v hv j hj h => let ⟨p, hp⟩ := pos hj; (hV v j (hU.1 x i hx c hc v hv j p hp)).2 h)
      (fun c hc v hv j hj h => let ⟨p, hp⟩ := neg hj; (hW v j (hU.1 x i hx c hc v hv j p hp)).1 h)
      (fun j hj h => (hW x j (hU.2 x i hx j hj)).1 h)

theorem stable_local (hU : Closed G σ U) {W W' : Assign}
    (hW : ∀ x i, (x, i) ∈ U → (W x i ↔ W' x i)) {x : Term} {i : Nat} (hx : (x, i) ∈ U) :
    stable G σ W x i ↔ stable G σ W' x i := by
  have hl : ∀ W : Assign, LocalOn U (fun V => violOp G σ V W) := fun W A A' hA y j hy =>
    violOp_local hU hA (fun _ _ _ => Iff.rfl) hy
  unfold stable
  rw [lfp_onU (violOp_monotone W) (hl W) hx, lfp_onU (violOp_monotone W') (hl W') hx,
    lfp_onU_congr (Φ' := fun V => violOp G σ V W')
      (fun A y j hy => violOp_local hU (fun _ _ _ => Iff.rfl) hW hy)]

theorem stable2_local (hU : Closed G σ U) : LocalOn U (fun W => stable G σ (stable G σ W)) :=
  fun _ _ hA _ _ hx => stable_local hU (fun _ _ hy => stable_local hU hA hy) hx

end Local

/-! ## The computed typing -/

section Typing

variable {G : Graph} (X : GIdx G) (σ : Schema) {U : List (Term × Nat)}

theorem stableB_spec (hU : Closed G σ U) {W : BSet} :
    (stableB X σ U W).WF U ∧
      ∀ x i, (stableB X σ U W).mem x i = true ↔ (x, i) ∈ U ∧ stable G σ W.toA x i := by
  have hm : Monotone' (onU U fun V => violOp G σ V W.toA) := onU_monotone (violOp_monotone _)
  obtain ⟨hwf, hiff⟩ := lfpB_spec U _ _ hm fun B _ => ⟨wf_matB U _, fun x i => by
    rw [mem_matB, violB_iff]; rfl⟩
  refine ⟨hwf, fun x i => ?_⟩
  rw [stableB, hiff]
  constructor
  · intro h
    have hx := (lfp_fold hm h).1
    exact ⟨hx, (lfp_onU (violOp_monotone _) (fun A A' hA y j hy =>
      violOp_local hU hA (fun _ _ _ => Iff.rfl) hy) hx).2 h⟩
  · rintro ⟨hx, h⟩
    exact (lfp_onU (violOp_monotone _) (fun A A' hA y j hy =>
      violOp_local hU hA (fun _ _ _ => Iff.rfl) hy) hx).1 h

theorem certainB_spec (hU : Closed G σ U) :
    (certainB X σ U).WF U ∧
      ∀ x i, (certainB X σ U).mem x i = true ↔ (x, i) ∈ U ∧ certain G σ x i := by
  have hm : Monotone' (onU U fun W => stable G σ (stable G σ W)) := onU_monotone (stable2_monotone)
  obtain ⟨hwf, hiff⟩ := lfpB_spec U _ _ hm fun B _ => by
    obtain ⟨h1, i1⟩ := stableB_spec X σ hU (W := B)
    obtain ⟨h2, i2⟩ := stableB_spec X σ hU (W := stableB X σ U B)
    refine ⟨h2, fun x i => ?_⟩
    rw [i2]
    constructor
    · rintro ⟨hx, h⟩
      exact ⟨hx, (stable_local hU (fun y j hy => (i1 y j).trans (and_iff_right hy)) hx).1 h⟩
    · rintro ⟨hx, h⟩
      exact ⟨hx, (stable_local hU (fun y j hy => (i1 y j).trans (and_iff_right hy)) hx).2 h⟩
  refine ⟨hwf, fun x i => ?_⟩
  rw [certainB, hiff]
  constructor
  · intro h
    have hx := (lfp_fold hm h).1
    exact ⟨hx, (lfp_onU stable2_monotone (stable2_local hU) hx).2 h⟩
  · rintro ⟨hx, h⟩
    exact (lfp_onU stable2_monotone (stable2_local hU) hx).1 h

theorem possibleB_spec (hU : Closed G σ U) :
    ∀ x i, (stableB X σ U (certainB X σ U)).mem x i = true ↔ (x, i) ∈ U ∧ possible G σ x i := by
  intro x i
  rw [(stableB_spec X σ hU).2]
  refine and_congr_right fun hx => stable_local hU (fun y j hy => ?_) hx
  exact ((certainB_spec X σ hU).2 y j).trans (and_iff_right hy)

/-- On a closed set of pairs, the computed typing is the typing. -/
theorem typingOf_eq (hU : Closed G σ U) {x : Term} {i : Nat} (hx : (x, i) ∈ U) :
    typingOf (certainB X σ U) (stableB X σ U (certainB X σ U)) x i = Typing G σ x i := by
  have h1 := (certainB_spec X σ hU).2 x i
  have h2 := possibleB_spec X σ hU x i
  unfold typingOf Typing
  cases e1 : (certainB X σ U).mem x i <;> cases e2 : (stableB X σ U (certainB X σ U)).mem x i
  all_goals
    have c1 : certain G σ x i ↔ _ := (and_iff_right hx).symm.trans h1.symm
    have c2 : possible G σ x i ↔ _ := (and_iff_right hx).symm.trans h2.symm
    rw [e1] at c1; rw [e2] at c2
    simp [c1, c2]

end Typing

/-! ## The pairs the computation covers -/

section Closure

theorem addNewGo_eq' {α : Type} [BEq α] [LawfulBEq α] [Hashable α] [DecidableEq α] :
    ∀ (l : List α) (seen : Std.HashSet α) (acc : Array α),
      (∀ a, seen.contains a = true ↔ a ∈ acc.toList) →
        (addNewGo seen acc l).toList = addNew acc.toList l
  | [], _, _, _ => by simp [addNewGo, addNew]
  | a :: l, seen, acc, h => by
    simp only [addNewGo, addNew]
    by_cases ha : a ∈ acc.toList
    · simp only [(h a).2 ha, ↓reduceIte, ha]
      exact addNewGo_eq' l seen acc h
    · have hs : seen.contains a = false := by
        cases e : seen.contains a
        · rfl
        · exact absurd ((h a).1 e) ha
      simp only [hs, Bool.false_eq_true, ↓reduceIte, ha]
      rw [addNewGo_eq' l (seen.insert a) (acc.push a) fun b => ?_, Array.toList_push]
      rw [Std.HashSet.contains_insert, Array.toList_push, List.mem_append, List.mem_singleton,
        Bool.or_eq_true, h b, beq_iff_eq]
      exact ⟨fun e => e.elim (fun e => .inr e.symm) .inl, fun e => e.elim .inr (fun e => .inl e.symm)⟩

theorem addNewF_eq {α : Type} [BEq α] [LawfulBEq α] [Hashable α] [DecidableEq α] (acc l : List α) :
    addNewF acc l = addNew acc l := by
  unfold addNewF
  rw [addNewGo_eq' l _ _ (fun a => by simp [Std.HashSet.contains_ofList])]

theorem closureL_spec {α : Type} [BEq α] [LawfulBEq α] [Hashable α] [DecidableEq α]
    (step : α → List α) (D : List α) (hD : ∀ a ∈ D, ∀ b ∈ step a, b ∈ D) :
    ∀ (n : Nat) (S : List α), S.Nodup → (∀ a ∈ S, a ∈ D) → D.length < n + S.length →
      (∀ a ∈ S, a ∈ closureL step n S) ∧
        ∀ a ∈ closureL step n S, ∀ b ∈ step a, b ∈ closureL step n S
  | 0, S, hn, hS, hl => absurd (List.Nodup.length_le_of_subset hn hS) (by omega)
  | n + 1, S, hn, hS, hl => by
    simp only [closureL]
    rw [addNewF_eq]
    split
    · next heq =>
      refine ⟨fun a ha => ha, fun a ha b hb => ?_⟩
      apply Classical.byContradiction
      intro hbS
      have := length_addNew_lt (acc := S) (List.mem_flatMap.2 ⟨a, ha, hb⟩) hbS
      omega
    · next hne =>
      have hS' : ∀ a ∈ addNew S (S.flatMap step), a ∈ D := fun a ha =>
        (mem_addNew.1 ha).elim (hS a) fun h =>
          let ⟨c, hc, hb⟩ := List.mem_flatMap.1 h; hD c (hS c hc) a hb
      have hlt : S.length < (addNew S (S.flatMap step)).length :=
        Nat.lt_of_le_of_ne length_addNew_le (Ne.symm hne)
      obtain ⟨h1, h2⟩ := closureL_spec step D hD n _ (nodup_addNew hn) hS' (by omega)
      exact ⟨fun a ha => h1 a (mem_addNew.2 (.inl ha)), h2⟩

variable {G : Graph} (X : GIdx G) (σ : Schema)

private theorem le_max_of_mem {l : List Nat} {j : Nat} (h : j ∈ l) : j ≤ l.foldr max 0 := by
  induction l with
  | nil => exact absurd h List.not_mem_nil
  | cons k l ih =>
    rw [List.foldr_cons]
    rcases List.mem_cons.1 h with rfl | h
    · exact Nat.le_max_left _ _
    · exact Nat.le_trans (ih h) (Nat.le_max_right _ _)

private theorem lt_bound_of_edge {i j : Nat} {p : Polarity} (hr : (i, j, p) ∈ σ.refs) :
    j < σ.bound := by
  have := le_max_of_mem (List.mem_append_left (σ.shapes.toList.flatMap (·.wheres))
    (List.mem_map.2 ⟨(i, j, p), hr, rfl⟩ : j ∈ σ.refs.map (·.2.1)))
  unfold Schema.bound; omega

theorem lt_bound {i j : Nat} {p : Polarity} {c : RComponent} (hc : c ∈ (σ.get i).comps)
    (hj : (j, p) ∈ c.refs) : j < σ.bound :=
  lt_bound_of_edge σ (σ.mem_refs.2 (.inl ⟨c, hc, hj⟩))

theorem lt_bound_of_condition {i j : Nat} (h : j ∈ (σ.get i).conditions) : j < σ.bound :=
  lt_bound_of_edge σ (σ.mem_refs.2 (.inr ⟨h, rfl⟩))

theorem lt_bound_of_where {i w : Nat} (h : w ∈ (σ.get i).wheres) : w < σ.bound := by
  have hi : i < σ.shapes.size := by
    apply Classical.byContradiction
    intro hn
    rw [Schema.get_of_ge σ (Nat.le_of_not_lt hn)] at h
    exact absurd h List.not_mem_nil
  have hm : σ.get i ∈ σ.shapes.toList := by
    simp only [Schema.get, Array.getD, hi, ↓reduceDIte]
    exact Array.getElem_mem_toList hi
  have := le_max_of_mem (List.mem_append_right (σ.refs.map (·.2.1))
    (List.mem_flatMap.2 ⟨_, hm, h⟩ : w ∈ σ.shapes.toList.flatMap (·.wheres)))
  unfold Schema.bound; omega

theorem mem_readNodes {path : Option Path} {c : RComponent} {x v : Term} :
    v ∈ readNodes X path c x ↔ ReadsAt G path c x v := by
  have members : ∀ w, v ∈ (listX X w).getD [] ↔ ∃ ms, ListOf G w ms ∧ v ∈ ms := by
    intro w
    cases e : listX X w with
    | none =>
      refine iff_of_false List.not_mem_nil fun ⟨ms, h, _⟩ => ?_
      rw [(listX_iff X).2 h] at e; cases e
    | some ms =>
      exact ⟨fun hv => ⟨ms, (listX_iff X).1 e, hv⟩, fun ⟨ms', h, hv⟩ =>
        ((listX_iff X).1 e).det h ▸ hv⟩
  cases c <;> simp only [readNodes, ReadsAt, mem_vals, List.mem_flatMap, members, mem_reifiersX]

/-- A component reads shapes at its focus node, at terms of the data graph or at constants of
its path. -/
theorem ReadsAt.ends {path : Option Path} {c : RComponent} {x v : Term}
    (h : ReadsAt G path c x v) : x = v ∨ v ∈ graphTerms G ∨ v ∈ (path.map Path.constants).getD [] := by
  have value : ∀ w, VN G path x w →
      x = w ∨ w ∈ graphTerms G ∨ w ∈ (path.map Path.constants).getD [] := by
    intro w hw
    cases path with
    | none => exact .inl (Eq.symm hw)
    | some p =>
      have plain : ValueNode G p x w → x = w ∨ w ∈ graphTerms G ∨ w ∈ p.constants :=
        fun h => h.ends.imp id fun h => .inl h.2
      cases p with
      | extended q e d =>
        rcases hw with hw | hw | ⟨-, -, hw⟩
        · exact .inr (.inl (List.mem_flatMap.2 ⟨_, Graph.mem_toList.2 hw,
            List.mem_cons_of_mem _ (List.mem_cons_of_mem _ List.mem_cons_self)⟩))
        · exact .inr (.inr (List.mem_append_left _ (Option.mem_toList.2 hw)))
        · exact .inr (.inr (List.mem_append_right _ (Option.mem_toList.2 hw)))
      | _ => exact plain hw
  cases c with
  | memberShape j =>
    obtain ⟨w, -, ms, hl, hm⟩ := h
    exact .inr (.inl (hl.mem_terms _ hm))
  | reifierShape j required =>
    obtain ⟨w, -, p, -, hr⟩ := h
    exact .inr (.inl (List.mem_flatMap.2 ⟨_, Graph.mem_toList.2 hr, List.mem_cons_self⟩))
  | _ => exact value v h

theorem mem_depsX {x v : Term} {i j : Nat} :
    (v, j) ∈ depsX X σ (x, i) ↔
      (∃ c ∈ (σ.get i).comps, ReadsAt G (σ.get i).path c x v ∧ ∃ p, (j, p) ∈ c.refs) ∨
        (v = x ∧ j ∈ (σ.get i).conditions) := by
  simp only [depsX, List.mem_append, List.mem_flatMap, List.mem_map, Prod.mk.injEq, mem_readNodes]
  refine or_congr ?_ ?_
  · constructor
    · rintro ⟨c, hc, w, hw, k, ⟨⟨k', p⟩, hk, rfl⟩, rfl, rfl⟩
      exact ⟨c, hc, hw, p, hk⟩
    · rintro ⟨c, hc, hv, p, hp⟩
      exact ⟨c, hc, v, hv, j, ⟨(j, p), hp, rfl⟩, rfl, rfl⟩
  · constructor
    · rintro ⟨k, hk, rfl, rfl⟩; exact ⟨rfl, hk⟩
    · rintro ⟨rfl, hj⟩; exact ⟨j, hj, rfl, rfl⟩

/-- The pairs the computation may reach from `seeds`. -/
def domPairs (seeds : List (Term × Nat)) : List (Term × Nat) :=
  (seeds.map (·.1) ++ domainX X σ).flatMap fun x => (List.range σ.bound).map (x, ·)

theorem mem_domPairs {seeds : List (Term × Nat)} {x : Term} {i : Nat} :
    (x, i) ∈ domPairs X σ seeds ↔ (x ∈ seeds.map (·.1) ∨ x ∈ domainX X σ) ∧ i < σ.bound := by
  simp only [domPairs, List.mem_flatMap, List.mem_map, List.mem_append, List.mem_range,
    Prod.mk.injEq]
  constructor
  · rintro ⟨y, hy, k, hk, rfl, rfl⟩; exact ⟨hy, hk⟩
  · rintro ⟨hy, hk⟩; exact ⟨x, hy, i, hk, rfl, rfl⟩

theorem length_domPairs (seeds : List (Term × Nat)) :
    (domPairs X σ seeds).length = (seeds.length + (domainX X σ).length) * σ.bound := by
  have hsum : ∀ {β : Type} (l : List β), (l.map fun _ => σ.bound).sum = l.length * σ.bound := by
    intro β l; induction l with
    | nil => simp
    | cons a l ih => simp [ih, Nat.succ_mul, Nat.add_comm]
  simp only [domPairs, List.length_flatMap, List.length_map, List.length_range, List.map_append,
    List.sum_append, Nat.add_mul]
  rw [← hsum, ← hsum, List.map_map]; rfl

theorem mem_domainX_of_graph {x : Term} (h : x ∈ graphTerms G) : x ∈ domainX X σ := by
  unfold domainX
  rw [X.terms_eq]
  exact List.mem_append_left _ (List.mem_append_left _ (mem_uniq.2 h))

theorem mem_domainX_of_constant {x : Term} {i : Nat} (hi : i < σ.size)
    (h : x ∈ ((σ.get i).path.map Path.constants).getD []) : x ∈ domainX X σ := by
  unfold domainX
  refine List.mem_append.2 (.inr (List.mem_flatMap.2 ⟨σ.get i, ?_, h⟩))
  have hi' : i < σ.shapes.size := hi
  simp only [Schema.get, Array.getD, hi', ↓reduceDIte]
  exact Array.getElem_mem_toList hi'

theorem domPairs_closed (seeds : List (Term × Nat)) :
    ∀ a ∈ domPairs X σ seeds, ∀ b ∈ depsX X σ a, b ∈ domPairs X σ seeds := by
  rintro ⟨x, i⟩ ha ⟨v, j⟩ hb
  obtain ⟨hx, -⟩ := (mem_domPairs X σ).1 ha
  rcases (mem_depsX X σ).1 hb with ⟨c, hc, hv, p, hp⟩ | ⟨rfl, hj⟩
  case inr => exact (mem_domPairs X σ).2 ⟨hx, lt_bound_of_condition σ hj⟩
  refine (mem_domPairs X σ).2 ⟨?_, lt_bound σ hc hp⟩
  rcases hv.ends with rfl | hv | hv
  · exact hx
  · exact .inr (mem_domainX_of_graph X σ hv)
  · exact .inr (mem_domainX_of_constant X σ (Schema.lt_of_mem_comps σ hc) hv)

/-- The pairs the computation covers hold the seeds and are closed. -/
theorem universeX_spec {seeds : List (Term × Nat)} (hs : ∀ p ∈ seeds, p.2 < σ.bound) :
    (∀ p ∈ seeds, p ∈ universeX X σ seeds) ∧ Closed G σ (universeX X σ seeds) := by
  have h0 : ∀ a ∈ addNewF [] seeds, a ∈ domPairs X σ seeds := by
    intro ⟨x, i⟩ ha
    rw [addNewF_eq, mem_addNew] at ha
    rcases ha with ha | ha
    · exact absurd ha List.not_mem_nil
    · exact (mem_domPairs X σ).2 ⟨.inl (List.mem_map.2 ⟨_, ha, rfl⟩), hs _ ha⟩
  obtain ⟨h1, h2⟩ := closureL_spec (depsX X σ) _ (domPairs_closed X σ seeds)
    ((seeds.length + (domainX X σ).length) * σ.bound + 1) (addNewF [] seeds)
    (by rw [addNewF_eq]; exact nodup_addNew List.nodup_nil) h0
    (by rw [length_domPairs]; omega)
  refine ⟨fun p hp => h1 p (by rw [addNewF_eq]; exact mem_addNew.2 (.inr hp)), ?_⟩
  refine ⟨fun x i hx c hc v hv j p hp => ?_, fun x i hx j hj => ?_⟩
  · exact h2 (x, i) hx (v, j) ((mem_depsX X σ).2 (.inl ⟨c, hc, hv, p, hp⟩))
  · exact h2 (x, i) hx (x, j) ((mem_depsX X σ).2 (.inr ⟨rfl, hj⟩))

end Closure

/-! ## The report -/

section Report

variable {G : Graph}

theorem typingOf_conforms {c p : BSet} {x : Term} {i : Nat} :
    typingOf c p x i = .conforms ↔ c.mem x i = false ∧ p.mem x i = false := by
  unfold typingOf; cases c.mem x i <;> cases p.mem x i <;> simp

theorem typingOf_undetermined {c p : BSet} {x : Term} {i : Nat} :
    typingOf c p x i = .undetermined ↔ c.mem x i = false ∧ p.mem x i = true := by
  unfold typingOf; cases c.mem x i <;> cases p.mem x i <;> simp

theorem not_possible_of_ge {σ : Schema} {x : Term} {i : Nat} (h : σ.size ≤ i) :
    ¬ possible G σ x i := by
  intro hp
  obtain ⟨-, -, c, hc, -⟩ := lfp_fold (violOp_monotone _) hp
  rw [Schema.comps_of_ge σ h] at hc
  exact absurd hc List.not_mem_nil

-- @tg: implements:: [[openspec:shacl-core#Proven schema validator]]
/-- The computed typing of any pair is its typing. -/
theorem typingB_eq (σ : Schema) (x : Term) (i : Nat) : typingB G σ x i = Typing G σ x i := by
  let X := GIdx.build G
  let seeds : List (Term × Nat) := if i < σ.bound then [(x, i)] else []
  have hs : ∀ p ∈ seeds, p.2 < σ.bound := by
    intro p hp
    by_cases hi : i < σ.bound
    · simp only [seeds, hi, ↓reduceIte, List.mem_singleton] at hp; subst hp; exact hi
    · simp only [seeds, hi, ↓reduceIte] at hp; exact absurd hp List.not_mem_nil
  obtain ⟨hseed, hU⟩ := universeX_spec X σ hs
  show typingOf (certainB X σ (universeX X σ seeds))
    (stableB X σ (universeX X σ seeds) (certainB X σ (universeX X σ seeds))) x i = _
  by_cases hi : i < σ.bound
  · exact typingOf_eq X σ hU (hseed _ (by simp [seeds, hi]))
  · have hge : σ.size ≤ i := by unfold Schema.bound at hi; omega
    have hp := not_possible_of_ge (G := G) (x := x) hge
    have hc : ¬ certain G σ x i := fun h => hp (certain_le_possible h)
    rw [(typing_conforms).2 ⟨hc, hp⟩, typingOf_conforms]
    constructor
    · cases e : (certainB X σ _).mem x i
      · rfl
      · exact absurd ((certainB_spec X σ hU).2 x i |>.1 e).2 hc
    · cases e : (stableB X σ _ (certainB X σ _)).mem x i
      · rfl
      · exact absurd ((possibleB_spec X σ hU) x i |>.1 e).2 hp

theorem mem_fociX (X : GIdx G) (σ : Schema) {x : Term} {i : Nat} :
    (x, i) ∈ fociX X σ ↔ i < σ.size ∧ IsFocusR G (σ.get i) x := by
  simp only [fociX, focusNodesR, List.mem_flatMap, List.mem_range, List.mem_map, Prod.mk.injEq,
    uniqF_eq, mem_uniq, mem_targetNodes, IsFocusR]
  constructor
  · rintro ⟨j, hj, y, ⟨tg, htg, hy⟩, rfl, rfl⟩; exact ⟨hj, tg, htg, hy⟩
  · rintro ⟨hj, tg, htg, hy⟩; exact ⟨i, hj, x, ⟨tg, htg, hy⟩, rfl, rfl⟩

theorem fociX_bound (X : GIdx G) (σ : Schema) : ∀ p ∈ fociX X σ, p.2 < σ.bound := by
  rintro ⟨x, i⟩ hp
  have := ((mem_fociX X σ).1 hp).1
  unfold Schema.bound; omega

/-- The results of a pair that certainly violates its shape are violations. -/
theorem resultsR_sound (X : GIdx G) (σ : Schema) {U : List (Term × Nat)} (hU : Closed G σ U)
    {cB pB : Term → Nat → Bool} (hc : ∀ x i, cB x i = true ↔ (x, i) ∈ U ∧ certain G σ x i)
    (hp : ∀ x i, pB x i = true ↔ (x, i) ∈ U ∧ possible G σ x i) {r : Result} :
    ∀ (n : Nat) (anc : List (Term × Nat)) (v : Term) (j : Nat), (v, j) ∈ U → cB v j = true →
      r ∈ resultsR X σ cB pB n anc v j → ViolationR G σ r
  | 0, _, _, _, _, _, h => absurd h List.not_mem_nil
  | n + 1, anc, v, j, hv, hcv, h => by
    have own : ∀ c ∈ (σ.get j).comps, ∀ s,
        r ∈ compResultsR X ((σ.get j).ctx.setting s) (fun w l => !cB w l) (fun w l => !pB w l) c v →
          ViolationR G σ r := by
      intro c hcc s hr
      obtain ⟨hs, hcomp, hf⟩ := compResultsR_own X hr
      rw [Ctx.setting_id] at hs
      refine ⟨j, Schema.lt_of_mem_comps σ hcc, hs.symm, c, hcc, hcomp.symm, ?_, fun hh => ?_⟩
      · rw [hf, typing_violates]; exact ((hc v j).1 hcv).2
      · rw [hf] at hh
        have e : ((σ.get j).ctx.setting s).path = (σ.get j).path := Ctx.setting_path _ s
        have hnil := (compResultsR_nil X ((σ.get j).ctx.setting s) (fun w l => !cB w l)
          (fun w l => !pB w l) c v).2
          (CompHoldsR.mono_on (fun w hw l hl hn => ?_) (fun w hw l hl hn => ?_) (e.symm ▸ hh))
        · rw [hnil] at hr; exact absurd hr List.not_mem_nil
        · obtain ⟨q, hq⟩ : ∃ q, (l, q) ∈ c.refs :=
            (RComp.mem_posRefs.1 hl).elim (fun h => ⟨_, h⟩) (fun h => ⟨_, h⟩)
          have hwl := hU.1 v j hv c hcc w (e ▸ hw) l q hq
          cases e : cB w l
          · rfl
          · exact absurd ((hc w l).1 e).2 hn
        · obtain ⟨q, hq⟩ : ∃ q, (l, q) ∈ c.refs :=
            (RComp.mem_negRefs.1 hl).elim (fun h => ⟨_, h⟩) (fun h => ⟨_, h⟩)
          have hwl := hU.1 v j hv c hcc w (e ▸ hw) l q hq
          intro hpos
          have : pB w l = true := (hp w l).2 ⟨hwl, hpos⟩
          simp [this] at hn
    simp only [resultsR] at h
    split at h
    · exact absurd h List.not_mem_nil
    · obtain ⟨⟨c, s⟩, hm, hr⟩ := List.mem_flatMap.1 h
      have hcc := mem_withSettings hm
      cases c with
      | property l =>
        obtain ⟨w, hw, hr⟩ := List.mem_flatMap.1 hr
        rw [List.mem_filter, Bool.and_eq_true] at hw
        have hwl : (w, l) ∈ U :=
          hU.1 v j hv _ hcc w ((mem_vals X).1 hw.1) l .pos (by simp [RComp.refs])
        exact resultsR_sound X σ hU hc hp n _ w l hwl hw.2.1 hr
      | _ => exact own _ hcc _ hr

/-! ### Selected focus nodes -/

variable (σ : Schema)

theorem mem_selectingX {x : Term} {w : Nat} :
    (x, w) ∈ selectingX σ (G := G) ↔
      ∃ i < σ.size, w ∈ (σ.get i).wheres ∧ x ∈ nodeTerms G := by
  simp only [selectingX, List.mem_flatMap, List.mem_range, List.mem_map, Prod.mk.injEq, uniqF_eq,
    mem_uniq]
  constructor
  · rintro ⟨i, hi, k, hk, y, hy, rfl, rfl⟩; exact ⟨i, hi, hk, hy⟩
  · rintro ⟨i, hi, hw, hx⟩; exact ⟨i, hi, w, hw, x, hx, rfl, rfl⟩

theorem mem_selectableX {x : Term} {i : Nat} :
    (x, i) ∈ selectableX σ (G := G) ↔
      i < σ.size ∧ (σ.get i).wheres ≠ [] ∧ x ∈ nodeTerms G := by
  simp only [selectableX, List.mem_flatMap, List.mem_range]
  have inner : ∀ j, (x, i) ∈ (if (σ.get j).wheres.isEmpty then []
      else (uniqF (nodeTerms G)).map (·, j)) ↔ j = i ∧ (σ.get j).wheres ≠ [] ∧ x ∈ nodeTerms G := by
    intro j
    cases h : (σ.get j).wheres with
    | nil => simp
    | cons w ws =>
      simp only [List.isEmpty_cons, Bool.false_eq_true, ↓reduceIte, List.mem_map, Prod.mk.injEq,
        uniqF_eq, mem_uniq, ne_eq, reduceCtorEq, not_false_eq_true, true_and]
      constructor
      · rintro ⟨y, hy, rfl, rfl⟩; exact ⟨rfl, hy⟩
      · rintro ⟨rfl, hx⟩; exact ⟨x, hx, rfl, rfl⟩
  simp only [inner]
  constructor
  · rintro ⟨j, hj, rfl, h⟩; exact ⟨hj, h⟩
  · rintro ⟨hi, h⟩; exact ⟨i, hi, rfl, h⟩

theorem seedsX_bound (X : GIdx G) (σ : Schema) : ∀ p ∈ seedsX X σ, p.2 < σ.bound := by
  rintro ⟨x, i⟩ hp
  have size : i < σ.size → i < σ.bound := fun h => by unfold Schema.bound; omega
  simp only [seedsX, List.mem_append] at hp
  rcases hp with (hp | hp) | hp
  · exact size ((mem_fociX X σ).1 hp).1
  · exact size ((mem_selectableX σ).1 hp).1
  · obtain ⟨j, -, hw, -⟩ := (mem_selectingX σ).1 hp
    exact lt_bound_of_where σ hw

/-- What the computed violations say about the pairs of the report. -/
structure Computed (G : Graph) (σ : Schema) (X : GIdx G) (U : List (Term × Nat)) (c p : BSet) :
    Prop where
  seeds : ∀ q ∈ seedsX X σ, q ∈ U
  closed : Closed G σ U
  certain : ∀ x i, c.mem x i = true ↔ (x, i) ∈ U ∧ certain G σ x i
  possible : ∀ x i, p.mem x i = true ↔ (x, i) ∈ U ∧ possible G σ x i

theorem computed (X : GIdx G) (σ : Schema) :
    let U := universeX X σ (seedsX X σ)
    Computed G σ X U (certainB X σ U) (stableB X σ U (certainB X σ U)) := by
  intro U
  obtain ⟨hseed, hU⟩ := universeX_spec X σ (seedsX_bound X σ)
  exact ⟨hseed, hU, (certainB_spec X σ hU).2, possibleB_spec X σ hU⟩

variable {σ} {X : GIdx G} {U : List (Term × Nat)} {c p : BSet}

namespace Computed

theorem certain_false (h : Computed G σ X U c p) {x : Term} {i : Nat} (hx : (x, i) ∈ U) :
    c.mem x i = false ↔ Typing G σ x i ≠ .violates := by
  rw [← Bool.not_eq_true, Ne, typing_violates, h.certain]
  simp [hx]

theorem possible_false (h : Computed G σ X U c p) {x : Term} {i : Nat} (hx : (x, i) ∈ U) :
    p.mem x i = false ↔ Typing G σ x i = .conforms := by
  rw [← Bool.not_eq_true, typing_conforms, h.possible]
  simp only [hx, true_and]
  exact ⟨fun hp => ⟨fun hc => hp (certain_le_possible hc), hp⟩, fun h => h.2⟩

theorem selecting_mem (h : Computed G σ X U c p) {x : Term} {i w : Nat} (hi : i < σ.size)
    (hw : w ∈ (σ.get i).wheres) (hx : x ∈ nodeTerms G) : (x, w) ∈ U :=
  h.seeds _ (by
    simp only [seedsX, List.mem_append]
    exact .inr ((mem_selectingX σ).2 ⟨i, hi, hw, hx⟩))

/-- The focus pairs of the report are the pairs that may be focus pairs. -/
theorem mem_candidates (h : Computed G σ X U c p) {x : Term} {i : Nat} :
    (x, i) ∈ candidatesX X σ c ↔ i < σ.size ∧ MayFocus G σ i x := by
  have targeted : (Std.HashSet.ofList (fociX X σ)).contains (x, i) = true ↔
      i < σ.size ∧ IsFocusR G (σ.get i) x := by
    rw [Std.HashSet.contains_ofList, List.contains_iff_mem, mem_fociX]
  simp only [candidatesX, List.mem_append, List.mem_filter, mem_fociX, mem_selectableX,
    Bool.and_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, targeted, List.any_eq_true, MayFocus]
  constructor
  · rintro (⟨hi, hf⟩ | ⟨⟨hi, -, hx⟩, -, w, hw, hc⟩)
    · exact ⟨hi, .inl hf⟩
    · exact ⟨hi, .inr ⟨hx, w, hw, (h.certain_false (h.selecting_mem hi hw hx)).1
        (Bool.not_eq_true _ ▸ hc)⟩⟩
  · rintro ⟨hi, hf | ⟨hx, w, hw, ht⟩⟩
    · exact .inl ⟨hi, hf⟩
    · by_cases hf : IsFocusR G (σ.get i) x
      · exact .inl ⟨hi, hf⟩
      · refine .inr ⟨⟨hi, List.ne_nil_of_mem hw, hx⟩, fun h' => hf h'.2, w, hw, ?_⟩
        rw [Bool.not_eq_true]
        exact (h.certain_false (h.selecting_mem hi hw hx)).2 ht

/-- A pair of the report is certainly a focus pair exactly when a target or a certain
selection says so. -/
theorem sure (h : Computed G σ X U c p) {x : Term} {i : Nat} (hi : i < σ.size)
    (hm : MayFocus G σ i x) :
    ((Std.HashSet.ofList (fociX X σ)).contains (x, i) || selectedB σ p x i) = true ↔
      Focus G σ i x := by
  rw [Bool.or_eq_true, Std.HashSet.contains_ofList, List.contains_iff_mem, mem_fociX, selectedB,
    List.any_eq_true]
  simp only [hi, true_and, Bool.not_eq_true']
  constructor
  · rintro (hf | ⟨w, hw, hp⟩)
    · exact .inl hf
    · rcases hm with hf | ⟨hx, -⟩
      · exact .inl hf
      · exact .inr ⟨hx, w, hw, (h.possible_false (h.selecting_mem hi hw hx)).1 hp⟩
  · rintro (hf | ⟨hx, w, hw, ht⟩)
    · exact .inl hf
    · exact .inr ⟨w, hw, (h.possible_false (h.selecting_mem hi hw hx)).2 ht⟩

theorem mem_of_candidate (h : Computed G σ X U c p) {q : Term × Nat}
    (hq : q ∈ candidatesX X σ c) : q ∈ U := by
  refine h.seeds q ?_
  simp only [seedsX, List.mem_append]
  simp only [candidatesX, List.mem_append, List.mem_filter] at hq
  rcases hq with hq | ⟨hq, -⟩
  · exact .inl (.inl hq)
  · exact .inl (.inr hq)

end Computed

-- @tg: implements:: [[openspec:shacl-core#Proven schema validator]]
/-- The schema report conforms exactly when the data graph conforms to the schema. -/
theorem validateSchema_conforms (G : Graph) (σ : Schema) :
    (validateSchema G σ).conforms = true ↔ SchemaConforms G σ := by
  let X := GIdx.build G
  have h := computed X σ
  let U := universeX X σ (seedsX X σ)
  let c := certainB X σ U
  let p := stableB X σ U c
  change ((candidatesX X σ c).all fun (x, i) => !c.mem x i && !p.mem x i) = true ↔ _
  rw [List.all_eq_true]
  have both : ∀ x i, (x, i) ∈ U → ((!c.mem x i && !p.mem x i) = true ↔
      Typing G σ x i = .conforms) := by
    intro x i hx
    rw [← typingOf_eq X σ h.closed hx, typingOf_conforms]
    simp [c, p, U]
  constructor
  · intro hall i hi x hx
    have hm := h.mem_candidates.2 ⟨hi, hx⟩
    exact (both x i (h.mem_of_candidate hm)).1 (hall _ hm)
  · rintro hall ⟨x, i⟩ hm
    obtain ⟨hi, hx⟩ := h.mem_candidates.1 hm
    exact (both x i (h.mem_of_candidate hm)).2 (hall i hi x hx)

-- @tg: implements:: [[openspec:shacl-core#Proven schema validator]]
-- @tg: implements:: [[openspec:shacl12-conditional#Conditional validation theorems]]
/-- The undetermined focus nodes of the report are exactly those that may be focus nodes, do
not conform, and do not certainly violate a shape they are certainly a focus node of. Without
selecting shapes these are the focus nodes whose typing is undetermined. -/
theorem validateSchema_undetermined (G : Graph) (σ : Schema) (x : Term) (i : Nat) :
    (x, i) ∈ (validateSchema G σ).undetermined ↔
      i < σ.size ∧ MayFocus G σ i x ∧ Typing G σ x i ≠ .conforms ∧
        (Focus G σ i x → Typing G σ x i = .undetermined) := by
  let X := GIdx.build G
  have h := computed X σ
  let U := universeX X σ (seedsX X σ)
  let c := certainB X σ U
  let p := stableB X σ U c
  change (x, i) ∈ (candidatesX X σ c).filter (fun (x, i) =>
    (c.mem x i || p.mem x i) &&
      !(((Std.HashSet.ofList (fociX X σ)).contains (x, i) || selectedB σ p x i) && c.mem x i)) ↔ _
  rw [List.mem_filter, h.mem_candidates, and_assoc]
  refine and_congr_right fun hi => and_congr_right fun hm => ?_
  have hx : (x, i) ∈ U := h.mem_of_candidate (h.mem_candidates.2 ⟨hi, hm⟩)
  have sure := h.sure hi hm
  have hc : c.mem x i = true ↔ Typing G σ x i = .violates := by
    rw [h.certain, typing_violates]; exact ⟨fun h => h.2, fun h => ⟨hx, h⟩⟩
  have hp : p.mem x i = false ↔ Typing G σ x i = .conforms := h.possible_false hx
  have hu : Typing G σ x i = .undetermined ↔ c.mem x i = false ∧ p.mem x i = true := by
    rw [← typingOf_eq X σ h.closed hx]; exact typingOf_undetermined
  have cp : c.mem x i = true → p.mem x i = true := fun hcm =>
    (h.possible x i).2 ⟨hx, certain_le_possible ((h.certain x i).1 hcm).2⟩
  rw [Ne, ← hp, hu, ← sure]
  dsimp only
  revert cp
  generalize ((Std.HashSet.ofList (fociX X σ)).contains (x, i) || selectedB σ p x i) = s
  cases c.mem x i <;> cases p.mem x i <;> cases s <;> simp

-- @tg: implements:: [[openspec:shacl-core#Proven schema validator]]
/-- Every result of the schema report is a violation under the typing. -/
theorem validateSchema_sound (G : Graph) (σ : Schema) {r : Result}
    (h : r ∈ (validateSchema G σ).results) : ViolationR G σ r := by
  let X := GIdx.build G
  have hC := computed X σ
  let U := universeX X σ (seedsX X σ)
  let c := certainB X σ U
  let p := stableB X σ U c
  change r ∈ (candidatesX X σ c).flatMap (fun (x, i) =>
    if ((Std.HashSet.ofList (fociX X σ)).contains (x, i) || selectedB σ p x i) && c.mem x i then
      resultsR X σ c.mem p.mem (U.length + 1) [(x, i)] x i else []) at h
  obtain ⟨⟨x, i⟩, hm, hr⟩ := List.mem_flatMap.1 h
  simp only at hr
  split at hr
  · next hcx =>
    rw [Bool.and_eq_true] at hcx
    exact resultsR_sound X σ hC.closed hC.certain hC.possible _ _ x i (hC.mem_of_candidate hm)
      hcx.2 hr
  · exact absurd hr List.not_mem_nil

end Report

end LeanRDF.Shacl
