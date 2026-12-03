-- =====================================================================
-- LOGIO: 出来高請求と売上ダッシュボード　③ 移したことを確かめる（読むだけ。何も書き換えない）
-- 作成日: 2026-12-03
--
-- 実行する人: 西さん（Supabase ダッシュボード → SQL Editor → New query に、このファイルの中身を全部貼り付けて「Run」）
-- 実行する時: ②のすぐあと。
--
-- 見方（2026-12-03 15:30 の本番の中身なら、13行出る）
--   ・13行すべての「結果」が「OK（金額が同じ）」（請求金額と請求月の両方があった12件と、2026-057 伊勢原）
--   ・2026-038 クオール薬局イーアスつくば店は、請求月 2026-06 の「一括」になっている
--   ・2026-128 豊海ビル5階 の「営業担当」が「二宮」
--   ・「要確認（金額が違う）」が出たら、その行を Claude に知らせてください。
--   （②のあとで画面から請求の記録を入れた案件があると、行の数は増える）
-- =====================================================================

select project_number as 工事番号, site_name as 現場名, status as ステータス, sales_person as 営業担当,
       billing_amount as 旧_請求金額, invoice_month as 旧_請求月,
       billing_records as 請求の記録,
       case
         when billing_records is null and billing_amount is not null then '移していない（請求月が空）'
         when billing_records is null then '―'
         when (select sum((r->>'amount')::numeric) from jsonb_array_elements(billing_records) r) = billing_amount then 'OK（金額が同じ）'
         else '要確認（金額が違う）'
       end as 結果
from public.project_info
where billing_amount is not null or coalesce(btrim(invoice_month), '') <> '' or billing_records is not null
order by project_number;
