/-!
# 抽出依頼の仕様

依頼文:「2017年1月に初回注文した顧客（新規顧客）の一覧がほしい」

自然言語の依頼には曖昧さが残る。ここでは次のように決めて形式化する。

* 「2017年1月」は半開区間 `[2017-01-01, 2017-02-01)`。2月1日0時の注文は含めない
* 「初回注文した」は「期間内に注文があり、かつ期間より前の注文が1件もない」
* 結果は顧客IDのリストで、重複を含まない。並び順は問わない

dbt の SQL（`models/extracts/new_customers_2017_01.sql`）は `min(ordered_at)` を使っており、
この定義とは書き方が違う。2つが同じ結果になることを、実データで `Main.lean` が確認する。
-/

namespace JaffleExtract

/-- 日付は `YYYYMMDD` 形式の自然数で表す（数の大小が日付の前後と一致する）。 -/
abbrev Day := Nat

/-- 注文。抽出に必要な列（顧客IDと注文日）だけを持つ。 -/
structure Order where
  customer : String
  day : Day
  deriving Repr, DecidableEq

/-- 半開区間 `[start, stop)`。 -/
structure Period where
  start : Day
  stop : Day
  deriving Repr

def Period.contains (p : Period) (d : Day) : Prop :=
  p.start ≤ d ∧ d < p.stop

instance (p : Period) (d : Day) : Decidable (p.contains d) :=
  inferInstanceAs (Decidable (_ ∧ _))

/-- 依頼の対象期間。 -/
def jan2017 : Period := ⟨20170101, 20170201⟩

/-- 顧客 `c` が期間 `p` の新規顧客である。 -/
def IsNewCustomer (orders : List Order) (p : Period) (c : String) : Prop :=
  (∃ o ∈ orders, o.customer = c ∧ p.contains o.day) ∧
  (∀ o ∈ orders, o.customer = c → p.start ≤ o.day)

/-- 抽出結果 `out` が依頼どおりである。
  重複がなく、新規顧客がちょうど過不足なく入っていること。 -/
def Spec (orders : List Order) (p : Period) (out : List String) : Prop :=
  out.Nodup ∧ ∀ c, c ∈ out ↔ IsNewCustomer orders p c

end JaffleExtract
