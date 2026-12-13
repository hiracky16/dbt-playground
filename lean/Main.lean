import JaffleExtract

/-!
# 検証器

使い方: `lake exe check <raw_orders.csv> <dbt の抽出結果.csv>`

1. 元データ（seed の CSV そのもの）を読み、証明済みの `extract` で正解を計算する
2. dbt の出力について、`spec_of_same_members` の3つの前提を調べる
   * 重複がない
   * dbt の結果はすべて正解に含まれる（余分がない）
   * 正解はすべて dbt の結果に含まれる（漏れがない）
3. 3つとも成り立てば、定理により dbt の出力は `Spec` を満たす
-/

open JaffleExtract

/-- `2016-09-01T15:01:00` → `20160901` -/
def parseDay (s : String) : Option Day :=
  ((s.take 10).replace "-" "").toNat?

def splitLines (s : String) : List String :=
  ((s.replace "\r" "").splitOn "\n").filter (· ≠ "")

/-- raw_orders.csv: id,customer,ordered_at,... -/
def parseOrders (csv : String) : Except String (List Order) :=
  (splitLines csv).drop 1 |>.mapM fun line =>
    match line.splitOn "," with
    | _ :: customer :: orderedAt :: _ =>
      match parseDay orderedAt with
      | some d => .ok ⟨customer, d⟩
      | none => .error s!"日付を解釈できません: {line}"
    | _ => .error s!"列が足りません: {line}"

/-- dbt の出力: ヘッダ customer_id + 1行1ID -/
def parseIds (csv : String) : List String :=
  (splitLines csv).drop 1 |>.map fun s => (s.replace "\"" "")

def showSome (xs : List String) : String :=
  let shown := ", ".intercalate (xs.take 5)
  if xs.length > 5 then s!"{shown}, … (他 {xs.length - 5} 件)" else shown

def main (args : List String) : IO UInt32 := do
  let [ordersPath, outPath] := args
    | IO.eprintln "usage: check <raw_orders.csv> <extract.csv>"; return 2
  let orders ← match parseOrders (← IO.FS.readFile ordersPath) with
    | .ok os => pure os
    | .error e => IO.eprintln e; return 2
  let out := parseIds (← IO.FS.readFile outPath)
  let expected := extract orders jan2017

  let dups := out.length - (dedup out).length
  let extra := out.filter (· ∉ expected)
  let missing := expected.filter (· ∉ out)

  IO.println s!"注文 {orders.length} 件 / 正解 {expected.length} 人 / dbt の出力 {out.length} 行"
  let ok := dups == 0 && extra.isEmpty && missing.isEmpty
  if dups != 0 then IO.println s!"✗ 重複している行: {dups} 行"
  if !extra.isEmpty then IO.println s!"✗ 対象外なのに含まれている: {showSome extra}"
  if !missing.isEmpty then IO.println s!"✗ 対象なのに漏れている: {showSome missing}"
  if ok then
    IO.println "✓ dbt の出力は仕様（JaffleExtract.Spec）を満たしています"
    return 0
  else
    return 1
