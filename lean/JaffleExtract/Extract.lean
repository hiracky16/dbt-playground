import JaffleExtract.Spec

/-!
# 参照実装と正しさの証明

`extract` は仕様を満たすことが証明済みの抽出関数。
実データ（6万件超）でも動くよう、二重ループを避けた実装にしている。

`spec_of_same_members` は検証器（`Main.lean`）の判定方法が正しいことの根拠になる。
「dbt の結果に重複がなく、`extract` と要素が一致する」なら、dbt の結果も仕様を満たす。
-/

namespace JaffleExtract

/-! ## 重複除去 -/

/-- 末尾再帰の重複除去（長いリストでもスタックを消費しない）。 -/
def dedupAux [DecidableEq α] : List α → List α → List α
  | acc, [] => acc
  | acc, x :: xs => if x ∈ acc then dedupAux acc xs else dedupAux (x :: acc) xs

def dedup [DecidableEq α] (l : List α) : List α := dedupAux [] l

theorem mem_dedupAux [DecidableEq α] (acc l : List α) (a : α) :
    a ∈ dedupAux acc l ↔ a ∈ acc ∨ a ∈ l := by
  induction l generalizing acc with
  | nil => simp [dedupAux]
  | cons x xs ih =>
    unfold dedupAux
    split
    · rw [ih]
      by_cases hax : a = x
      · subst hax; simp [*]
      · simp [hax]
    · rw [ih]
      simp only [List.mem_cons]
      constructor
      · rintro ((h | h) | h) <;> simp [*]
      · rintro (h | h | h) <;> simp [*]

theorem nodup_dedupAux [DecidableEq α] (acc l : List α) (h : acc.Nodup) :
    (dedupAux acc l).Nodup := by
  induction l generalizing acc with
  | nil => simpa [dedupAux]
  | cons x xs ih =>
    unfold dedupAux
    split
    · exact ih acc h
    · exact ih (x :: acc) (List.nodup_cons.mpr ⟨by assumption, h⟩)

@[simp] theorem mem_dedup [DecidableEq α] (l : List α) (a : α) : a ∈ dedup l ↔ a ∈ l := by
  simp [dedup, mem_dedupAux]

theorem nodup_dedup [DecidableEq α] (l : List α) : (dedup l).Nodup :=
  nodup_dedupAux [] l List.nodup_nil

/-! ## 抽出関数 -/

/-- 期間より前に注文がある顧客を除き、期間内に注文がある顧客を残す。 -/
def extract (orders : List Order) (p : Period) : List String :=
  let before := dedup ((orders.filter (fun o => decide (o.day < p.start))).map (·.customer))
  let inPeriod := dedup ((orders.filter (fun o => decide (p.contains o.day))).map (·.customer))
  inPeriod.filter (fun c => decide (c ∉ before))

/-- `extract` はどんな入力に対しても仕様を満たす。 -/
theorem extract_correct (orders : List Order) (p : Period) :
    Spec orders p (extract orders p) := by
  refine ⟨?_, fun c => ?_⟩
  · exact (nodup_dedup _).sublist List.filter_sublist
  · simp only [extract, IsNewCustomer, List.mem_filter, mem_dedup, List.mem_map,
      decide_eq_true_eq]
    constructor
    · rintro ⟨⟨o, ho, rfl⟩, hnot⟩
      refine ⟨⟨o, ho.1, rfl, ho.2⟩, fun o' ho' hc => ?_⟩
      exact Nat.le_of_not_lt fun hlt => hnot ⟨o', ⟨ho', hlt⟩, hc⟩
    · rintro ⟨⟨o, ho, rfl, hp⟩, hall⟩
      refine ⟨⟨o, ⟨ho, hp⟩, rfl⟩, ?_⟩
      rintro ⟨o', ⟨ho', hlt⟩, hc⟩
      exact Nat.not_le_of_lt hlt (hall o' ho' hc)

/-- 仕様を満たすリスト `ref` と要素が一致し、重複のないリストは、やはり仕様を満たす。 -/
theorem spec_of_same_members {orders : List Order} {p : Period} {ref out : List String}
    (href : Spec orders p ref) (hnodup : out.Nodup)
    (hsub : ∀ x ∈ out, x ∈ ref) (hsup : ∀ x ∈ ref, x ∈ out) :
    Spec orders p out :=
  ⟨hnodup, fun c => ⟨fun h => (href.2 c).1 (hsub c h), fun h => hsup c ((href.2 c).2 h)⟩⟩

end JaffleExtract
