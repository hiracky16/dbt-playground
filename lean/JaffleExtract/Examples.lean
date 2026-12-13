import JaffleExtract.Spec

/-!
# 境界ケース

依頼者と認識がずれやすいケースについて、仕様がどう判定するかを
`decide` でコンパイル時に確かめる。仕様を変えて判定が変わると、ここでビルドが失敗する。
-/

namespace JaffleExtract.Examples

def sample : List Order := [
  ⟨"alice", 20170105⟩, ⟨"alice", 20170120⟩,   -- 1月に2回注文 → 1回だけ数える
  ⟨"bob",   20161231⟩, ⟨"bob",   20170103⟩,   -- 12月31日が初回 → 新規ではない
  ⟨"carol", 20170201⟩,                          -- 2月1日 → 期間外
  ⟨"dave",  20170101⟩,                          -- 1月1日 → 期間内
  ⟨"erin",  20170131⟩                           -- 1月31日 → 期間内
]

example : IsNewCustomer sample jan2017 "alice" := by
  unfold IsNewCustomer Period.contains; decide
example : ¬ IsNewCustomer sample jan2017 "bob" := by
  unfold IsNewCustomer Period.contains; decide
example : ¬ IsNewCustomer sample jan2017 "carol" := by
  unfold IsNewCustomer Period.contains; decide
example : IsNewCustomer sample jan2017 "dave" := by
  unfold IsNewCustomer Period.contains; decide
example : IsNewCustomer sample jan2017 "erin" := by
  unfold IsNewCustomer Period.contains; decide

/-- 2回目以降の注文しか期間内にない顧客は対象外、という例を Spec から直接導く。 -/
example : ¬ Spec sample jan2017 ["alice", "bob", "dave", "erin"] := by
  intro ⟨_, h⟩
  have : IsNewCustomer sample jan2017 "bob" := (h "bob").1 (by simp)
  revert this
  unfold IsNewCustomer Period.contains; decide

end JaffleExtract.Examples
