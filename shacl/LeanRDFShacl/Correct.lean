module
public import LeanRDFShacl.Validate

@[expose] public section

/-!
# The validator is correct

`results_nil`: a focus node has no results exactly when it conforms. From it,
`validate_conforms`: the report conforms exactly when the data graph conforms to the shapes; and
`validate_sound`: every reported result names a shape and one of its components that fails at
the result's focus node.
-/

namespace LeanRDF.Shacl

open Vocab

section

variable {G : Graph} (X : GIdx G)

/-! ## Value nodes, instances and counts -/

theorem mem_vals {path : Option Path} {x v : Term} : v ∈ vals X path x ↔ VN G path x v := by
  cases path with
  | none => simp [vals, VN]
  | some p =>
    have plain : v ∈ valueNodesX X p x ↔ ValueNode G p x v := by
      rw [valueNodesX_eq]; exact valueNodes_iff
    cases p with
    | extended q e d =>
      have pred : ∀ o, o ∈ valueNodesX X (.pred q) x ↔ ⟨x, .iri q, o⟩ ∈ G := fun o => by
        rw [valueNodesX_eq, valueNodes_iff]
        exact ⟨fun h => by cases h with | pred h => exact h, .pred⟩
      have mem : ∀ o, o ∈ uniqF (valueNodesX X (.pred q) x ++ e.toList) ↔
          ⟨x, .iri q, o⟩ ∈ G ∨ e = some o := fun o => by
        rw [uniqF_eq, mem_uniq, List.mem_append, pred, Option.mem_toList]
      simp only [vals, VN]
      split
      · rename_i h
        have none : ∀ o, ¬ (⟨x, .iri q, o⟩ ∈ G ∨ e = some o) := fun o ho => by
          rw [← mem o, List.isEmpty_iff.1 h] at ho; exact List.not_mem_nil ho
        have he : e = Option.none := by
          cases e with
          | none => rfl
          | some y => exact absurd (.inr rfl) (none y)
        rw [Option.mem_toList]
        exact ⟨fun hd => .inr (.inr ⟨he, fun z hz => none z (.inl hz), hd⟩), fun hh => by
          rcases hh with hh | hh | ⟨-, -, hh⟩
          · exact absurd (.inl hh) (none v)
          · exact absurd (.inr hh) (none v)
          · exact hh⟩
      · rename_i h
        rw [mem]
        refine ⟨fun hh => hh.elim .inl fun he => .inr (.inl he), fun hh => ?_⟩
        rcases hh with hh | hh | ⟨he, hn, -⟩
        · exact .inl hh
        · exact .inr hh
        · refine absurd (List.isEmpty_iff.2 (List.eq_nil_iff_forall_not_mem.2 fun o ho => ?_)) h
          rcases (mem o).1 ho with ho | ho
          · exact hn o ho
          · rw [he] at ho; cases ho
    | _ => exact plain

theorem vals_nodup (path : Option Path) (x : Term) : (vals X path x).Nodup := by
  have plain : ∀ p, (valueNodesX X p x).Nodup := fun p => by
    rw [valueNodesX_eq]; exact valueNodes_nodup G p x
  cases path with
  | none => exact List.nodup_cons.2 ⟨List.not_mem_nil, List.nodup_nil⟩
  | some p =>
    cases p with
    | extended q e d =>
      simp only [vals]
      split
      · cases d <;> simp
      · rw [uniqF_eq]; exact nodup_uniq _
    | _ => exact plain _

theorem pred_iff (G : Graph) {p : IRI} {x y : Term} : ValueNode G (.pred p) x y ↔ ⟨x, .iri p, y⟩ ∈ G :=
  ⟨fun h => by cases h with | pred h => exact h, .pred⟩

theorem mem_pred {p : IRI} {x y : Term} : y ∈ valueNodesX X (.pred p) x ↔ ⟨x, .iri p, y⟩ ∈ G := by
  rw [valueNodesX_eq]; exact valueNodes_iff.trans (pred_iff G)

theorem mem_path {p : Path} {x y : Term} : y ∈ valueNodesX X p x ↔ ValueNode G p x y := by
  rw [valueNodesX_eq]; exact valueNodes_iff

theorem instB_iff {v c : Term} : instB X v c = true ↔ InstanceOf G v c := by
  simp only [instB, List.any_eq_true, List.contains_iff_mem, valueNodesX_eq, valueNodes_iff, pred_iff,
    InstanceOf]

/-- The values that pass a filter, reported one by one, are none exactly when every value node
passes. -/
theorem filter_vals {β : Type} {path : Option Path} {x : Term} {f : Term → Bool} {g : Term → β}
    {P : Term → Prop} (h : ∀ v, f v = false ↔ P v) :
    ((vals X path x).filter f).map g = [] ↔ ∀ v, VN G path x v → P v := by
  simp only [List.map_eq_nil_iff, List.filter_eq_nil_iff, Bool.not_eq_true]
  exact ⟨fun h' v hv => (h v).1 (h' v ((mem_vals X).2 hv)),
    fun h' v hv => (h v).2 (h' v ((mem_vals X).1 hv))⟩

/-- A list without duplicates that lists `P` counts it: at least `n`. -/
theorem count_ge {l : List Term} {P : Term → Prop} (hl : l.Nodup) (hP : ∀ y, y ∈ l ↔ P y)
    (n : Nat) : n ≤ l.length ↔ ∃ m : List Term, m.Nodup ∧ (∀ y ∈ m, P y) ∧ n ≤ m.length :=
  ⟨fun h => ⟨l, hl, fun y hy => (hP y).1 hy, h⟩, fun ⟨m, hm, hmP, hn⟩ =>
    Nat.le_trans hn (List.Nodup.length_le_of_subset hm fun y hy => (hP y).2 (hmP y hy))⟩

/-- … and at most `n`. -/
theorem count_le {l : List Term} {P : Term → Prop} (hl : l.Nodup) (hP : ∀ y, y ∈ l ↔ P y)
    (n : Nat) : l.length ≤ n ↔ ∀ m : List Term, m.Nodup → (∀ y ∈ m, P y) → m.length ≤ n :=
  ⟨fun h m hm hmP => Nat.le_trans (List.Nodup.length_le_of_subset hm fun y hy => (hP y).2 (hmP y hy)) h,
    fun h => h l hl fun y hy => (hP y).1 hy⟩

theorem rootedB_iff {v : Term} {cs : List Term} : rootedB X v cs = true ↔ RootedIn G v cs := by
  simp only [rootedB, RootedIn, Bool.and_eq_true, List.any_eq_true, List.contains_iff_mem,
    valueNodesX_eq, valueNodes_iff]
  refine and_congr_left' ?_
  cases v <;> simp

theorem dupLangs_nil {vs : List Term} :
    dupLangs vs = [] ↔ ∀ y ∈ vs, ∀ z ∈ vs, y ≠ z → langKey y = none ∨ langKey y ≠ langKey z := by
  rw [List.eq_nil_iff_forall_not_mem]
  simp only [dupLangs, mem_uniq, List.mem_filterMap]
  constructor
  · intro h y hy z hz hne
    cases hl : langKey y with
    | none => exact .inl rfl
    | some t =>
      refine .inr fun heq => h t ⟨y, hy, ?_⟩
      have hany : (vs.any fun z => z != y && langKey z == some t) = true :=
        List.any_eq_true.2 ⟨z, hz, by
          simp only [Bool.and_eq_true, bne_iff_ne, ne_eq, beq_iff_eq]
          exact ⟨Ne.symm hne, heq.symm⟩⟩
      simp only [hl, hany, ↓reduceIte]
  · rintro h t ⟨y, hy, hf⟩
    cases hl : langKey y with
    | none => rw [hl] at hf; cases hf
    | some t' =>
      simp only [hl] at hf
      by_cases hany : (vs.any fun z => z != y && langKey z == some t') = true
      · obtain ⟨z, hz, hzz⟩ := List.any_eq_true.1 hany
        simp only [Bool.and_eq_true, bne_iff_ne, ne_eq, beq_iff_eq] at hzz
        rcases h y hy z hz (Ne.symm hzz.1) with h' | h'
        · rw [hl] at h'; cases h'
        · exact h' (hl.trans hzz.2.symm)
      · simp [hany] at hf

theorem allowedB_iff {allowed : List IRI} {p : Term} :
    allowedB allowed p = true ↔ ∃ q ∈ allowed, p = .iri q := by
  cases p with
  | iri q => simp [allowedB]
  | bnode b => simp [allowedB]
  | lit l => simp [allowedB]
  | triple s p o => simp [allowedB]

theorem if_nil {c : Prop} [Decidable c] {r : Result} : (if c then [r] else []) = [] ↔ ¬ c := by
  by_cases h : c <;> simp [h]

theorem unless_nil {b : Bool} {r : Result} : (if b = true then [] else [r]) = [] ↔ b = true := by
  cases b <;> simp

theorem mem_reifiersX {path : Option Path} {x v r : Term} :
    r ∈ reifiersX X path x v ↔ Reifies G path x v r := by
  unfold reifiersX Reifies
  split
  · rename_i p hp
    simp only [hp, uniqF_eq, mem_uniq, List.mem_map, List.mem_filter, X.byObj_eq, Graph.mem_toList,
      beq_iff_eq, Option.some.injEq]
    constructor
    · rintro ⟨⟨s, p', o⟩, ⟨⟨ht, ho⟩, hp⟩, rfl⟩
      simp only at ho hp
      subst ho hp
      exact ⟨p, rfl, ht⟩
    · rintro ⟨q, rfl, ht⟩
      exact ⟨_, ⟨⟨ht, rfl⟩, rfl⟩, rfl⟩
  · rename_i h
    exact iff_of_false List.not_mem_nil fun ⟨p, hp, _⟩ => h p hp

theorem reifierVals_nil {path : Option Path} {required : Bool} {ok : Term → Bool} {x : Term} :
    reifierVals X path required ok x = [] ↔ ∀ v, VN G path x v →
      (∀ r, Reifies G path x v r → ok r = true) ∧ (required = true → ∃ r, Reifies G path x v r) := by
  have one : ∀ v, ((reifiersX X path x v).filter fun r => !ok r).map (fun _ => v) ++
        (if required && (reifiersX X path x v).isEmpty then [v] else []) = [] ↔
      (∀ r, Reifies G path x v r → ok r = true) ∧ (required = true → ∃ r, Reifies G path x v r) := by
    intro v
    rw [List.append_eq_nil_iff, List.map_eq_nil_iff, List.filter_eq_nil_iff]
    refine and_congr (by simp [mem_reifiersX]) ?_
    simp only [← mem_reifiersX X]
    cases required
    · simp
    · cases reifiersX X path x v with
      | nil => simp
      | cons a l => simp
  unfold reifierVals
  rw [List.flatMap_eq_nil_iff]
  exact ⟨fun h v hv => (one v).1 (h v ((mem_vals X).2 hv)),
    fun h v hv => (one v).2 (h v ((mem_vals X).1 hv))⟩

theorem mem_targetNodes {tg : Target} {x : Term} : x ∈ targetNodes X tg ↔ TargetHolds G tg x := by
  cases tg with
  | node t => simp [targetNodes, TargetHolds]
  | class_ c =>
    have hc : ((X.byPred.get.getD (.iri rdf.type) []).filter fun t => instB X t.s c) =
        G.toList.filter fun t => t.p == .iri rdf.type && instB X t.s c := by
      rw [X.byPred_eq, List.filter_filter]
      congr 1; funext t; exact Bool.and_comm _ _
    simp only [targetNodes, hc, TargetHolds, List.mem_map, List.mem_filter, Graph.mem_toList,
      Bool.and_eq_true, beq_iff_eq, instB_iff]
    constructor
    · rintro ⟨t, ⟨-, -, h⟩, rfl⟩; exact h
    · intro h
      obtain ⟨t, ht, ht'⟩ := id h
      exact ⟨_, ⟨ht, rfl, h⟩, rfl⟩
  | subjectsOf p =>
    simp only [targetNodes, X.byPred_eq, TargetHolds, List.mem_map, List.mem_filter, Graph.mem_toList, beq_iff_eq]
    constructor
    · rintro ⟨⟨s, p', o⟩, ⟨ht, hp⟩, rfl⟩; simp only at hp; subst hp; exact ⟨o, ht⟩
    · rintro ⟨o, ht⟩; exact ⟨_, ⟨ht, rfl⟩, rfl⟩
  | objectsOf p =>
    simp only [targetNodes, X.byPred_eq, TargetHolds, List.mem_map, List.mem_filter, Graph.mem_toList, beq_iff_eq]
    constructor
    · rintro ⟨⟨s, p', o⟩, ⟨ht, hp⟩, rfl⟩; simp only at hp; subst hp; exact ⟨s, ht⟩
    · rintro ⟨s, ht⟩; exact ⟨_, ⟨ht, rfl⟩, rfl⟩
  | explicit s =>
    simp only [targetNodes, X.byPred_eq, TargetHolds, List.mem_map, List.mem_filter, Graph.mem_toList, beq_iff_eq]
    constructor
    · rintro ⟨⟨y, p, o⟩, ⟨⟨ht, hp⟩, ho⟩, rfl⟩; simp only at hp ho; subst hp ho; exact ht
    · intro ht; exact ⟨_, ⟨⟨ht, rfl⟩, rfl⟩, rfl⟩

theorem ListOf.det {v : Term} {a b : List Term} (h : ListOf G v a) (h' : ListOf G v b) : a = b := by
  induction h generalizing b with
  | nil _ _ => cases h' with
    | nil _ _ => rfl
    | cons hne _ _ _ => exact absurd rfl hne
  | cons hne hf hr _ ih => cases h' with
    | nil _ _ => exact absurd rfl hne
    | cons _ hf' hr' ht =>
      have e1 := (hf' _).1 ((hf _).2 rfl)
      have e2 := (hr' _).1 ((hr _).2 rfl)
      subst e1; subst e2; rw [ih ht]

/-- The nodes of a list are distinct subjects of the graph, so a list is no longer than the
graph has triples. -/
theorem ListOf.nodes {v : Term} {ms : List Term} (h : ListOf G v ms) :
    ∃ ns : List Term, ns.length = ms.length ∧ ns.Nodup ∧ (∀ n ∈ ns, n ∈ G.toList.map (·.s)) ∧
      ∀ n ∈ ns, ∃ ms', ms'.length ≤ ms.length ∧ ListOf G n ms' := by
  induction h with
  | nil _ _ => exact ⟨[], rfl, List.nodup_nil, by simp, by simp⟩
  | @cons v f r ms hne hf hr ht ih =>
    obtain ⟨ns, hl, hn, hs, hsub⟩ := ih
    have hv : ListOf G v (f :: ms) := .cons hne hf hr ht
    refine ⟨v :: ns, by simp [hl], List.nodup_cons.2 ⟨fun hm => ?_, hn⟩, fun n hm => ?_, fun n hm => ?_⟩
    · obtain ⟨ms', hle, h'⟩ := hsub v hm
      have := congrArg List.length (ListOf.det h' hv)
      simp at this; omega
    · rcases List.mem_cons.1 hm with rfl | hm
      · exact List.mem_map.2 ⟨_, Graph.mem_toList.2 ((hf f).2 rfl), rfl⟩
      · exact hs n hm
    · rcases List.mem_cons.1 hm with rfl | hm
      · exact ⟨_, Nat.le_refl _, hv⟩
      · obtain ⟨ms', hle, h'⟩ := hsub n hm
        exact ⟨ms', by simp; omega, h'⟩

theorem ListOf.length_le {v : Term} {ms : List Term} (h : ListOf G v ms) :
    ms.length ≤ G.toList.length := by
  obtain ⟨ns, hl, hn, hs, -⟩ := h.nodes
  have := List.Nodup.length_le_of_subset hn hs
  rw [List.length_map] at this; omega

theorem ListOf.mem_terms {v : Term} {ms : List Term} (h : ListOf G v ms) :
    ∀ m ∈ ms, m ∈ graphTerms G := by
  induction h with
  | nil _ _ => exact fun m hm => absurd hm List.not_mem_nil
  | @cons v f r ms _ hf _ _ ih =>
    intro m hm
    rcases List.mem_cons.1 hm with rfl | hm
    · exact List.mem_flatMap.2 ⟨_, Graph.mem_toList.2 ((hf _).2 rfl),
        List.mem_cons_of_mem _ (List.mem_cons_of_mem _ List.mem_cons_self)⟩
    · exact ih m hm

theorem only_iff {p : IRI} {v f : Term} (h : valueNodesX X (.pred p) v = [f]) :
    ∀ o, ⟨v, .iri p, o⟩ ∈ G ↔ o = f := fun o => by
  rw [← mem_pred X, h, List.mem_singleton]

theorem eq_singleton {l : List Term} {f : Term} (hn : l.Nodup) (h : ∀ o, o ∈ l ↔ o = f) : l = [f] := by
  cases l with
  | nil => exact absurd ((h f).2 rfl) List.not_mem_nil
  | cons a l =>
    have ha := (h a).1 List.mem_cons_self
    subst ha
    cases l with
    | nil => rfl
    | cons b l =>
      have hb := (h b).1 (List.mem_cons_of_mem _ List.mem_cons_self)
      subst hb
      exact absurd List.mem_cons_self (List.nodup_cons.1 hn).1

theorem values_nodup (p : IRI) (v : Term) : (valueNodesX X (.pred p) v).Nodup := by
  rw [valueNodesX_eq]; exact valueNodes_nodup G (.pred p) v

theorem no_values {p : IRI} {v : Term} :
    (valueNodesX X (.pred p) v).isEmpty = true ↔ ∀ o, ⟨v, .iri p, o⟩ ∉ G := by
  simp only [List.isEmpty_iff, List.eq_nil_iff_forall_not_mem, mem_pred]

theorem listB_sound : ∀ (n : Nat) (v : Term) (ms : List Term), listB X n v = some ms → ListOf G v ms
  | 0, v, ms, h => by simp [listB] at h
  | n + 1, v, ms, h => by
    simp only [listB] at h
    by_cases hv : v = .iri rdf.nil
    · simp only [hv, ↓reduceIte] at h
      split at h
      · next he =>
        rw [Bool.and_eq_true, no_values, no_values] at he
        cases h; subst hv; exact .nil he.1 he.2
      · cases h
    · simp only [hv, ↓reduceIte] at h
      split at h
      · next f r e1 e2 =>
        obtain ⟨ms', hm, rfl⟩ := Option.map_eq_some_iff.1 h
        exact .cons hv (only_iff X e1) (only_iff X e2) (listB_sound n r ms' hm)
      · cases h

theorem listB_complete {v : Term} {ms : List Term} (h : ListOf G v ms) :
    ∀ n, ms.length < n → listB X n v = some ms := by
  induction h with
  | nil h1 h2 =>
    intro n hn
    cases n with
    | zero => omega
    | succ n =>
      simp only [listB, ↓reduceIte, (no_values X).2 h1, (no_values X).2 h2, Bool.and_self]
  | @cons v f r ms hne hf hr _ ih =>
    intro n hn
    cases n with
    | zero => omega
    | succ n =>
      have e1 : valueNodesX X (.pred rdf.first) v = [f] :=
        eq_singleton (values_nodup X _ _) fun o => (mem_pred X).trans (hf o)
      have e2 : valueNodesX X (.pred rdf.rest) v = [r] :=
        eq_singleton (values_nodup X _ _) fun o => (mem_pred X).trans (hr o)
      simp only [listB, hne, ↓reduceIte, e1, e2, ih n (by simp at hn; omega), Option.map_some]

theorem listX_iff {v : Term} {ms : List Term} : listX X v = some ms ↔ ListOf G v ms :=
  ⟨listB_sound X _ _ _, fun h => listB_complete X h _ (Nat.lt_succ_of_le h.length_le)⟩

theorem listX_any {v : Term} {f : List Term → Bool} :
    (listX X v).any f = true ↔ ∃ ms, ListOf G v ms ∧ f ms = true := by
  rw [Option.any_eq_true]
  exact ⟨fun ⟨ms, h, hf⟩ => ⟨ms, (listX_iff X).1 h, hf⟩, fun ⟨ms, h, hf⟩ => ⟨ms, (listX_iff X).2 h, hf⟩⟩

theorem sameKeyB_iff {props : List IRI} {v w : Term} :
    sameKeyB X props v w = true ↔ SameKey G props v w := by
  simp only [sameKeyB, SameKey, List.all_eq_true, Bool.and_eq_true, Bool.not_eq_true',
    List.contains_iff_mem, mem_pred, List.isEmpty_eq_false_iff_exists_mem]
  constructor
  · intro h
    exact ⟨fun p hp => (h p hp).1.1, fun p hp o => ⟨(h p hp).1.2 o, (h p hp).2 o⟩⟩
  · rintro ⟨h1, h2⟩ p hp
    exact ⟨⟨h1 p hp, fun o ho => (h2 p hp o).1 ho⟩, fun o ho => (h2 p hp o).2 ho⟩

theorem mem_allowedByTypes {byClass : List (Term × IRI)} {always : List IRI} {v : Term} {q : IRI} :
    q ∈ allowedByTypes X byClass always v ↔
      q ∈ always ∨ ∃ t, ⟨v, .iri rdf.type, t⟩ ∈ G ∧ (t, q) ∈ byClass := by
  simp only [allowedByTypes, List.mem_append, List.mem_flatMap, mem_pred, List.mem_map,
    List.mem_filter, beq_iff_eq]
  refine or_congr_right ⟨?_, ?_⟩
  · rintro ⟨t, ht, ⟨t', q'⟩, ⟨he, rfl⟩, rfl⟩; exact ⟨t', ht, he⟩
  · rintro ⟨t, ht, he⟩; exact ⟨t, ht, (t, q), ⟨he, rfl⟩, rfl⟩

theorem closedResults_nil {k : Ctx} {x v : Term} {allowed : List IRI} {c : IRI} :
    closedResults X k x v allowed c = [] ↔ ∀ p o, ⟨v, p, o⟩ ∈ G → ∃ q ∈ allowed, p = .iri q := by
  have hc : ((X.bySubj.get.getD v []).filter fun t => !allowedB allowed t.p) =
      G.toList.filter fun t => t.s == v && !allowedB allowed t.p := by
    rw [X.bySubj_eq, List.filter_filter]
    congr 1; funext t; exact Bool.and_comm _ _
  simp only [closedResults, hc, List.map_eq_nil_iff, List.filter_eq_nil_iff, Graph.mem_toList,
    Bool.and_eq_true, beq_iff_eq, Bool.not_eq_true', not_and, Bool.not_eq_false]
  constructor
  · intro h p o ht
    exact allowedB_iff.1 (h ⟨v, p, o⟩ ht rfl)
  · intro h t ht hs
    obtain ⟨s', p, o⟩ := t
    simp only at hs; subst hs
    exact allowedB_iff.2 (h p o ht)

/-! ## Components that refer to no shape -/

/-- A component that refers to no shape has no results exactly when it holds. -/
theorem localResults_nil (k : Ctx) : ∀ (c : LocalComp) (x : Term),
    localResults X k c x = [] ↔ LocalHolds G k.path c x
  | .test t, x => by
    rw [localResults, LocalHolds]; exact filter_vals X fun v => by simp
  | .class_ cs, x => by
    rw [localResults, LocalHolds]; exact filter_vals X fun v => by simp [instB_iff]
  | .rootClass cs, x => by
    rw [localResults, LocalHolds]; exact filter_vals X fun v => by simp [rootedB_iff]
  | .minCount n, x => by
    rw [localResults, LocalHolds, if_nil, Nat.not_lt,
      count_ge (vals_nodup X _ _) (fun y => mem_vals X)]
  | .maxCount n, x => by
    rw [localResults, LocalHolds, if_nil, Nat.not_lt,
      count_le (vals_nodup X _ _) (fun y => mem_vals X)]
  | .uniqueLang, x => by
    rw [localResults, LocalHolds, List.map_eq_nil_iff, dupLangs_nil]
    exact ⟨fun h y z hy hz => h y ((mem_vals X).2 hy) z ((mem_vals X).2 hz),
      fun h y hy z hz => h y z ((mem_vals X).1 hy) ((mem_vals X).1 hz)⟩
  | .equals p, x => by
    simp only [localResults, LocalHolds, List.map_eq_nil_iff, List.append_eq_nil_iff,
      List.filter_eq_nil_iff, Bool.not_eq_true, Bool.not_eq_false', List.contains_iff_mem, mem_path]
    constructor
    · rintro ⟨h1, h2⟩ v
      exact ⟨fun hv => h1 v ((mem_vals X).2 hv), fun hv => (mem_vals X).1 (h2 v hv)⟩
    · intro h
      exact ⟨fun v hv => (h v).1 ((mem_vals X).1 hv), fun v hv => (mem_vals X).2 ((h v).2 hv)⟩
  | .disjoint p, x => by
    rw [localResults, LocalHolds]; exact filter_vals X fun v => by
      rw [← Bool.not_eq_true, List.contains_iff_mem, mem_path]
  | .lessThan p, x => by
    simp only [localResults, LocalHolds, List.map_eq_nil_iff, List.flatMap_eq_nil_iff,
      List.filter_eq_nil_iff, Bool.not_eq_true, Bool.not_eq_false', mem_path]
    exact ⟨fun h v w hv hw => h v ((mem_vals X).2 hv) w hw,
      fun h v hv w hw => h v w ((mem_vals X).1 hv) hw⟩
  | .lessThanOrEquals p, x => by
    simp only [localResults, LocalHolds, List.map_eq_nil_iff, List.flatMap_eq_nil_iff,
      List.filter_eq_nil_iff, Bool.not_eq_true, Bool.not_eq_false', mem_path]
    exact ⟨fun h v w hv hw => h v ((mem_vals X).2 hv) w hw,
      fun h v hv w hw => h v w ((mem_vals X).1 hv) hw⟩
  | .subsetOf p, x => by
    rw [localResults, LocalHolds]; exact filter_vals X fun v => by
      rw [Bool.not_eq_false', List.contains_iff_mem, mem_path]
  | .closed allowed, x => by
    rw [localResults, LocalHolds, List.flatMap_eq_nil_iff]
    exact ⟨fun h v hv => (closedResults_nil X).1 (h v ((mem_vals X).2 hv)),
      fun h v hv => (closedResults_nil X).2 (h v ((mem_vals X).1 hv))⟩
  | .closedByTypes byClass always, x => by
    have key : ∀ v, closedResults X k x v (allowedByTypes X byClass always v)
          (LocalComp.closedByTypes byClass always).iri = [] ↔
        ∀ p o, ⟨v, p, o⟩ ∈ G → ∃ q, p = .iri q ∧
          (q ∈ always ∨ ∃ t, ⟨v, .iri rdf.type, t⟩ ∈ G ∧ (t, q) ∈ byClass) := fun v => by
      rw [closedResults_nil]
      refine forall_congr' fun p => forall_congr' fun o => imp_congr_right fun _ => ?_
      exact exists_congr fun q => by rw [mem_allowedByTypes, and_comm]
    rw [localResults, LocalHolds, List.flatMap_eq_nil_iff]
    exact ⟨fun h v hv => (key v).1 (h v ((mem_vals X).2 hv)),
      fun h v hv => (key v).2 (h v ((mem_vals X).1 hv))⟩
  | .hasValue t, x => by
    rw [localResults, LocalHolds]
    by_cases h : (vals X k.path x).contains t = true
    · simp only [h, ↓reduceIte]
      exact iff_of_true trivial ((mem_vals X).1 (List.contains_iff_mem.1 h))
    · have h' : (vals X k.path x).contains t = false := by simpa using h
      simp only [h', Bool.false_eq_true, ↓reduceIte]
      exact iff_of_false (by simp) fun hv => h (List.contains_iff_mem.2 ((mem_vals X).2 hv))
  | .minListLength n, x => by
    rw [localResults, LocalHolds]; exact filter_vals X fun v => by
      rw [Bool.not_eq_false', listX_any]; simp
  | .maxListLength n, x => by
    rw [localResults, LocalHolds]; exact filter_vals X fun v => by
      rw [Bool.not_eq_false', listX_any]; simp
  | .uniqueMembers on, x => by
    rw [localResults, LocalHolds]; exact filter_vals X fun v => by
      rw [Bool.not_eq_false', listX_any]; cases on <;> simp
  | .uniqueValuesFor props targets, x => by
    rw [localResults, LocalHolds]; exact filter_vals X fun v => by
      rw [List.any_eq_false]
      simp only [uniqF_eq, mem_uniq, List.mem_flatMap, mem_targetNodes, Bool.and_eq_true,
        bne_iff_ne, ne_eq, sameKeyB_iff, not_and]

/-- Its results name the shape, the component and the focus node. -/
theorem localResults_own {k : Ctx} {c : LocalComp} {x : Term} {r : Result}
    (h : r ∈ localResults X k c x) : r.source = k.id ∧ r.component = c.iri ∧ r.focus = x := by
  cases c <;> simp only [localResults, closedResults] at h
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

/-! ## No results exactly when the node conforms -/

mutual
theorem results_nil : ∀ (s : Shape) (x : Term), results X s x = [] ↔ Conforms G s x
  | .mk id path tg comps deact sev msgs sets conds wheres, x => by
    rw [results, Conforms]
    cases deact
    · simp only [Bool.false_eq_true, ↓reduceIte, false_or, ← allOk_iff conds x]
      cases allOk X conds x
      · simp
      · simp only [↓reduceIte, true_implies]
        exact compsResults_nil ⟨id, path, sev, msgs⟩ comps sets x
    · simp
theorem compsResults_nil (k : Ctx) : ∀ (cs : List Component) (sets : List Setting) (x : Term),
    compsResults X k cs sets x = [] ↔ CompsHold G k.path cs x
  | [], _, x => by simp [compsResults, CompsHold]
  | c :: cs, sets, x => by
    rw [compsResults, CompsHold, List.append_eq_nil_iff, compResults_nil (k.setting sets.head?) c x,
      compsResults_nil k cs sets.tail x, Ctx.setting_path]
theorem compResults_nil (k : Ctx) : ∀ (c : Component) (x : Term),
    compResults X k c x = [] ↔ CompHolds G k.path c x
  | .loc c, x => by rw [compResults, CompHolds]; exact localResults_nil X k c x
  | .not s, x => by
    rw [compResults, CompHolds]
    exact filter_vals X fun v => by
      rw [← Bool.not_eq_true, List.isEmpty_iff, results_nil s v]
  | .and ss, x => by
    rw [compResults, CompHolds]
    exact filter_vals X fun v => by rw [Bool.not_eq_false', allOk_iff ss v]
  | .or ss, x => by
    rw [compResults, CompHolds]
    exact filter_vals X fun v => by rw [Bool.not_eq_false', someOk_iff ss v]
  | .xone ss, x => by
    rw [compResults, CompHolds]
    exact filter_vals X fun v => by rw [Bool.not_eq_false', oneOk_iff ss v]
  | .node s, x => by
    rw [compResults, CompHolds]
    exact filter_vals X fun v => by rw [Bool.not_eq_false', List.isEmpty_iff, results_nil s v]
  | .property s, x => by
    rw [compResults, CompHolds, List.flatMap_eq_nil_iff]
    exact ⟨fun h v hv => (results_nil s v).1 (h v ((mem_vals X).2 hv)),
      fun h v hv => (results_nil s v).2 (h v ((mem_vals X).1 hv))⟩
  | .qualifiedMin s n sibs, x => by
    rw [compResults, CompHolds, if_nil, Nat.not_lt]
    refine count_ge ((vals_nodup X _ _).sublist List.filter_sublist) (fun y => ?_) n
    rw [List.mem_filter, mem_vals X, Bool.and_eq_true, List.isEmpty_iff, results_nil s y,
      noneOk_iff sibs y]
  | .qualifiedMax s n sibs, x => by
    rw [compResults, CompHolds, if_nil, Nat.not_lt]
    refine count_le ((vals_nodup X _ _).sublist List.filter_sublist) (fun y => ?_) n
    rw [List.mem_filter, mem_vals X, Bool.and_eq_true, List.isEmpty_iff, results_nil s y,
      noneOk_iff sibs y]
  | .someValue s, x => by
    rw [compResults, CompHolds, unless_nil, List.any_eq_true]
    exact exists_congr fun v => by rw [mem_vals X, List.isEmpty_iff, results_nil s v]
  | .memberShape s, x => by
    rw [compResults, CompHolds]
    exact filter_vals X fun v => by
      rw [Bool.not_eq_false', listX_any]
      exact exists_congr fun ms => and_congr_right fun _ => by
        rw [List.all_eq_true]
        exact forall₂_congr fun m _ => by rw [List.isEmpty_iff, results_nil s m]
  | .reifierShape s required, x => by
    rw [compResults, CompHolds, List.map_eq_nil_iff, reifierVals_nil]
    exact forall₂_congr fun v _ => and_congr_left' (forall₂_congr fun r _ => by
      rw [List.isEmpty_iff, results_nil s r])
theorem allOk_iff : ∀ (ss : List Shape) (v : Term), allOk X ss v = true ↔ AllConform G ss v
  | [], v => by simp [allOk, AllConform]
  | s :: ss, v => by
    rw [allOk, AllConform, Bool.and_eq_true, List.isEmpty_iff, results_nil s v, allOk_iff ss v]
theorem someOk_iff : ∀ (ss : List Shape) (v : Term), someOk X ss v = true ↔ SomeConforms G ss v
  | [], v => by simp [someOk, SomeConforms]
  | s :: ss, v => by
    rw [someOk, SomeConforms, Bool.or_eq_true, List.isEmpty_iff, results_nil s v, someOk_iff ss v]
theorem noneOk_iff : ∀ (ss : List Shape) (v : Term), noneOk X ss v = true ↔ NoneConform G ss v
  | [], v => by simp [noneOk, NoneConform]
  | s :: ss, v => by
    rw [noneOk, NoneConform, Bool.and_eq_true, Bool.not_eq_true', ← Bool.not_eq_true,
      List.isEmpty_iff, results_nil s v, noneOk_iff ss v]
theorem oneOk_iff : ∀ (ss : List Shape) (v : Term), oneOk X ss v = true ↔ OneConforms G ss v
  | [], v => by simp [oneOk, OneConforms]
  | s :: ss, v => by
    rw [oneOk, OneConforms, Bool.or_eq_true, Bool.and_eq_true, Bool.and_eq_true, Bool.not_eq_true',
      ← Bool.not_eq_true, List.isEmpty_iff, results_nil s v, noneOk_iff ss v, oneOk_iff ss v]
end

/-! ## The report -/

theorem someOk_exists (ss : List Shape) (v : Term) :
    someOk X ss v = true ↔ ∃ s ∈ ss, Conforms G s v := by
  rw [someOk_iff]
  induction ss with
  | nil => simp [SomeConforms]
  | cons s ss ih => simp [SomeConforms, ih]

theorem mem_focusNodes {s : Shape} {x : Term} : x ∈ focusNodes X s ↔ IsFocus G s x := by
  simp only [focusNodes, uniqF_eq, mem_uniq, List.mem_append, List.mem_flatMap, mem_targetNodes,
    IsFocus]
  refine or_congr Iff.rfl ?_
  cases h : s.wheres with
  | nil => simp
  | cons w ws =>
    simp only [List.isEmpty_cons, Bool.false_eq_true, ↓reduceIte, List.mem_filter, mem_uniq,
      someOk_exists]

end

section

variable (G : Graph)

-- @tg: implements:: [[openspec:shacl-core#Proven validator]] {note: "validate_conforms"}
/-- The report conforms exactly when the data graph conforms to the shapes. -/
theorem validate_conforms (S : List Shape) : (validate G S).conforms = true ↔ DataConforms G S := by
  simp only [validate, List.isEmpty_iff, List.flatMap_eq_nil_iff, DataConforms]
  exact ⟨fun h s hs x hx => (results_nil _ s x).1 (h s hs x ((mem_focusNodes _).2 hx)),
    fun h s hs x hx => (results_nil _ s x).2 (h s hs x ((mem_focusNodes _).1 hx))⟩

/-- A result is a real violation: some shape has a component, the result's, that fails at the
result's focus node. -/
def Violation (r : Result) : Prop :=
  ∃ s : Shape, s.id = r.source ∧ ∃ c ∈ s.comps, c.iri = r.component ∧ ¬ CompHolds G s.path c r.focus

end

section

variable {G : Graph} (X : GIdx G)

/-- A component's own results name the shape, the component and the focus node. -/
theorem compResults_own {k : Ctx} {c : Component} {x : Term} {r : Result}
    (hnp : ∀ s, c ≠ .property s) (h : r ∈ compResults X k c x) :
    r.source = k.id ∧ r.component = c.iri ∧ r.focus = x := by
  cases c <;> simp only [compResults] at h
  case loc c => exact localResults_own X h
  case property s => exact absurd rfl (hnp _)
  all_goals first
    | (obtain ⟨_, _, rfl⟩ := List.mem_map.1 h; exact ⟨rfl, rfl, rfl⟩)
    | (split at h
       · exact absurd h List.not_mem_nil
       · rw [List.mem_singleton] at h; subst h; exact ⟨rfl, rfl, rfl⟩)
    | (split at h
       · rw [List.mem_singleton] at h; subst h; exact ⟨rfl, rfl, rfl⟩
       · exact absurd h List.not_mem_nil)

private theorem own {k : Ctx} {P : Shape} {c : Component} {x : Term} {r : Result}
    (hid : P.id = k.id) (hpath : P.path = k.path) (hc : c ∈ P.comps) (hnp : ∀ s, c ≠ .property s)
    (h : r ∈ compResults X k c x) : Violation G r := by
  obtain ⟨h1, h2, h3⟩ := compResults_own X hnp h
  refine ⟨P, hid.trans h1.symm, c, hc, h2.symm, ?_⟩
  rw [hpath, h3]
  intro hh
  rw [(compResults_nil X k c x).2 hh] at h
  exact absurd h List.not_mem_nil

mutual
theorem results_sound : ∀ (s : Shape) (x : Term) (r : Result), r ∈ results X s x → Violation G r
  | .mk id path tg comps deact sev msgs sets conds wheres, x, r, h => by
    rw [results] at h
    split at h
    · exact absurd h List.not_mem_nil
    · split at h
      · exact compsResults_sound ⟨id, path, sev, msgs⟩
          (.mk id path tg comps deact sev msgs sets conds wheres) rfl rfl
          comps (fun _ hc => hc) sets x r h
      · exact absurd h List.not_mem_nil
theorem compsResults_sound (k : Ctx) (P : Shape) (hid : P.id = k.id) (hpath : P.path = k.path) :
    ∀ (cs : List Component), (∀ c ∈ cs, c ∈ P.comps) → ∀ (sets : List Setting) (x : Term)
      (r : Result), r ∈ compsResults X k cs sets x → Violation G r
  | [], _, _, _, _, h => absurd h List.not_mem_nil
  | c :: cs, hcs, sets, x, r, h => by
    rw [compsResults, List.mem_append] at h
    rcases h with h | h
    · exact compResults_sound (k.setting sets.head?) P (by simpa using hid) (by simpa using hpath) c
        (hcs c List.mem_cons_self) x r h
    · exact compsResults_sound k P hid hpath cs (fun c hc => hcs c (List.mem_cons_of_mem _ hc))
        sets.tail x r h
theorem compResults_sound (k : Ctx) (P : Shape) (hid : P.id = k.id) (hpath : P.path = k.path) :
    ∀ (c : Component), c ∈ P.comps → ∀ (x : Term) (r : Result),
      r ∈ compResults X k c x → Violation G r
  | .property s, _, x, r, h => by
    rw [compResults] at h
    obtain ⟨v, -, hv⟩ := List.mem_flatMap.1 h
    exact results_sound s v r hv
  | .loc _, hc, _, _, h => own X hid hpath hc (fun _ e => by cases e) h
  | .not _, hc, _, _, h => own X hid hpath hc (fun _ e => by cases e) h
  | .and _, hc, _, _, h => own X hid hpath hc (fun _ e => by cases e) h
  | .or _, hc, _, _, h => own X hid hpath hc (fun _ e => by cases e) h
  | .xone _, hc, _, _, h => own X hid hpath hc (fun _ e => by cases e) h
  | .node _, hc, _, _, h => own X hid hpath hc (fun _ e => by cases e) h
  | .qualifiedMin .., hc, _, _, h => own X hid hpath hc (fun _ e => by cases e) h
  | .qualifiedMax .., hc, _, _, h => own X hid hpath hc (fun _ e => by cases e) h
  | .someValue _, hc, _, _, h => own X hid hpath hc (fun _ e => by cases e) h
  | .memberShape _, hc, _, _, h => own X hid hpath hc (fun _ e => by cases e) h
  | .reifierShape .., hc, _, _, h => own X hid hpath hc (fun _ e => by cases e) h
end

end

-- @tg: implements:: [[openspec:shacl-core#Proven validator]] {note: "validate_sound"}
/-- Every result of the report is a real violation. -/
theorem validate_sound (G : Graph) (S : List Shape) {r : Result} (h : r ∈ (validate G S).results) :
    Violation G r := by
  simp only [validate, List.mem_flatMap] at h
  obtain ⟨s, -, x, -, hr⟩ := h
  exact results_sound _ s x r hr

end LeanRDF.Shacl
