-- =====================================================================
-- LOGIO: 出来高請求と売上ダッシュボード　② 今の請求金額・請求月を「請求の記録」に移す
-- 作成日: 2026-12-03
--
-- 実行する人: 西さん（Supabase ダッシュボード → SQL Editor → New query に、このファイルの中身を全部貼り付けて「Run」）
-- 実行する時: ステップ1（請求の記録）を本番に出す直前。①を流したあと。
--   ・先に流すと、本番に出すまでの間に画面で直した請求金額が、請求の記録に移らないため。
--   ・アプリは、請求の記録が空で古い欄に金額と請求月の両方がある案件を「一括」1行として読むので、
--     流す前でも流した後でも画面の数字は変わらない。
--   ・成功すると「Success. No rows returned」と出る。続けて ③ で確かめる。
--
-- やること
--   1. 請求金額と請求月の両方が入っている案件（2026-12-03 15:30 の時点で12件）を、「一括」1行に移す（メモは「旧欄から移行」）
--   2. 2026-057 伊勢原市工場スケルトン工事：請求月は 2026-09（西さん確認）。2026-09 の「一括」1行に移し、古い請求月の欄にも 2026-09 を入れる
--   3. 2026-128 豊海ビル5階専有部改修工事：営業担当を「二宮」にする（営業担当が空のときだけ）
--   2026-038 クオール薬局イーアスつくば店は、2026-12-03 に西さんが請求月（2026-06）を入れたので、1でほかの案件と同じく移る
--
-- 安全のため
--   ・データを消す命令（DROP・DELETE・TRUNCATE）は入っていない。古い欄（billing_amount・invoice_month）の値も消さない。
--   ・請求の記録がもう入っている案件は触らない。何度流しても同じ結果になる。
--   ・2026-057・2026-128 の工事番号の行が1件でない（無い・2件ある）ときは、何も書き換えずに止まる。
-- =====================================================================

begin;

do $$
declare n int;
begin
  select count(*) into n from public.project_info where project_number = '2026-057';
  if n <> 1 then raise exception '工事番号 2026-057 の行が % 件あります（1件のはず）。何も書き換えていません', n; end if;
  select count(*) into n from public.project_info where project_number = '2026-128';
  if n <> 1 then raise exception '工事番号 2026-128 の行が % 件あります（1件のはず）。何も書き換えていません', n; end if;
end $$;

-- 1. 請求金額と請求月の両方が入っている案件 → 「一括」1行
update public.project_info
set billing_records = jsonb_build_array(jsonb_build_object(
      'month', btrim(invoice_month), 'kind', '一括', 'amount', billing_amount, 'memo', '旧欄から移行'))
where billing_records is null
  and billing_amount is not null
  and coalesce(btrim(invoice_month), '') <> '';

-- 2. 2026-057 伊勢原市工場スケルトン工事 → 2026-09 の「一括」1行（古い請求月の欄にも 2026-09）
update public.project_info
set billing_records = jsonb_build_array(jsonb_build_object(
      'month', '2026-09', 'kind', '一括', 'amount', billing_amount, 'memo', '旧欄から移行（請求月 2026-09 は西さん確認）')),
    invoice_month = '2026-09'
where project_number = '2026-057'
  and billing_records is null
  and billing_amount is not null
  and coalesce(btrim(invoice_month), '') = '';

-- 3. 2026-128 豊海ビル5階専有部改修工事 → 営業担当「二宮」（空のときだけ）
update public.project_info
set sales_person = '二宮'
where project_number = '2026-128'
  and coalesce(btrim(sales_person), '') = '';

commit;
