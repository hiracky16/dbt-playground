-- 抽出依頼:「2017年1月に初回注文した顧客（新規顧客）の一覧がほしい」
-- 仕様（何を「新規顧客」とみなすか）は lean/JaffleExtract/Spec.lean で形式化している。
-- 期間は半開区間 [extract_start, extract_end)。Lean 側の jan2017 と揃えること。

with

customers as (

    select * from {{ ref('customers') }}

)

select customer_id

from customers

where
    first_ordered_at >= '{{ var("extract_start", "2017-01-01") }}'
    and first_ordered_at < '{{ var("extract_end", "2017-02-01") }}'

order by customer_id
