# dbt + Lean：抽出結果の検証サンプル

依頼:「2017年1月に初回注文した顧客（新規顧客）の一覧がほしい」

| 役割 | 場所 |
| --- | --- |
| 抽出の実装（SQL） | `models/extracts/new_customers_2017_01.sql` |
| 依頼の仕様（何を正解とするか） | `lean/JaffleExtract/Spec.lean` |
| 仕様を満たすことが証明された参照実装 | `lean/JaffleExtract/Extract.lean` |
| 境界ケース（12/31、2/1 など）の判定 | `lean/JaffleExtract/Examples.lean` |
| dbt の出力を仕様と照合する検証器 | `lean/Main.lean` |

## 実行

```sh
docker compose up -d --build
docker compose exec dbt ./scripts/verify_extract.sh
```

成功時:

```
注文 61948 件 / 正解 33 人 / dbt の出力 33 行
✓ dbt の出力は仕様（JaffleExtract.Spec）を満たしています
```

## 何が保証されるか

1. `lake build` が通る ＝ `extract_correct` の証明が通っている。
   参照実装 `extract` はどんな入力でも仕様 `Spec` を満たす
2. 検証器が ✓ を出す ＝ この元データでは、dbt の出力と `extract` の結果が
   重複なしで要素まで一致している。`spec_of_same_members` により、dbt の出力も `Spec` を満たす

dbt の `unique` / `not_null` テストでは「1月に注文した顧客」を出してしまうバグを検出できない。
この検証器なら、対象外の顧客が混ざった時点で失敗する。

## 保証の範囲外

* SQL そのものの正しさは証明していない。保証できるのは「この元データに対する出力」まで
* CSV の読み込み（`Main.lean` の `parseOrders`）は証明の対象外で、信頼する前提
* 期間は SQL の `var` と Lean の `jan2017` の2か所で定義しているので、変更するときは両方を揃える
