-- =====================================================================
-- LOGIO: 出来高請求と売上ダッシュボード　① 表と欄を作る
-- 作成日: 2026-12-03（指示書「出来高対応の請求の記録と、管理者用の売上ダッシュボード」）
--
-- 実行する人: 西さん（Supabase ダッシュボード → SQL Editor → New query に、このファイルの中身を全部貼り付けて「Run」）
-- 実行する順番: ① 作る → ② 移す → ③ 確かめる
--   ・①はいつ流してもかまわない（今のアプリは新しい欄と表を使わないので、何も変わらない）。
--   ・成功すると「Success. No rows returned」と出る。
--
-- やること
--   1. project_info に「請求の記録」の欄 billing_records を足す（今の行は NULL のまま）
--   2. 販管費の表 sga_expenses を作る
--   3. 月の確定の表 monthly_closings を作る
--   4. 顧客の表示名の表 client_aliases を作る
--   5. 読み書きできる人を決める
--        ・顧客の表示名：今の sites・reports と同じく、アプリ（anon）から読み書きできる
--        ・販管費・月の確定：アプリの鍵（anon）では読めない。
--          管理者の印（app_metadata の role = 'admin'）が付いた Supabase のユーザーだけが読み書きできる
--
-- 安全のため
--   ・データを消す命令（DROP・DELETE・TRUNCATE）は入っていない。
--     下の grant の行の「delete」は、アプリが新しい表の行を消せる権利を付けるだけで、流しても何も消えない。
--   ・何度流しても同じ結果になる（すでにある欄・表・ポリシーは作り直さない）。
--   ・2026-12-03 に、手元の練習用DB（PostgreSQL）で次を確かめ済み
--       2回流しても同じ／anon では販管費・月の確定を読めない（権限エラー）・書けない／
--       印（role = admin）の付いたユーザーは読み書きできる／印の無いユーザーは0行しか見えず、書けない
--
-- 請求の記録（billing_records）の中身（jsonb の配列。中身の確かめはアプリ側で行う）
--   [ {"month": "2026-11", "kind": "一括", "amount": 1300000, "memo": ""} ]
--   ・month：請求月 'YYYY-MM'
--   ・kind ：一括／出来高／残金 の3つ（値引きや訂正は、元の行の金額を打ち直す）
--   ・amount：金額（税抜・円）。0 より大きい数
--   ・memo ：メモ（空でもよい）
--   古い欄（billing_amount・invoice_month）は、移したことを確かめるまで消さない。
--   アプリは、請求が出そろった現場（一括か残金がある）だけ、古い欄に「合計」と「いちばん新しい請求月」を書く。
-- =====================================================================

begin;

-- 1. 請求の記録（案件の中に持つ）
alter table public.project_info
  add column if not exists billing_records jsonb
  check (billing_records is null or jsonb_typeof(billing_records) = 'array');

-- 2. 販管費（東京営業所。月・区分・項目ごとに1行）
create table if not exists public.sga_expenses (
  id          bigint generated always as identity primary key,
  year_month  text    not null check (year_month ~ '^[0-9]{4}-(0[1-9]|1[0-2])$'),
  kubun       text    not null check (kubun in ('人件費', '販売費', '一般管理費')),
  item        text    not null check (btrim(item) <> ''),
  amount      numeric not null default 0,
  sort_order  int,
  updated_at  timestamptz not null default now(),
  updated_by  text,
  unique (year_month, kubun, item)
);

-- 3. 月の確定
create table if not exists public.monthly_closings (
  year_month    text primary key check (year_month ~ '^[0-9]{4}-(0[1-9]|1[0-2])$'),
  confirmed     boolean not null default false,
  snapshot      jsonb,
  confirmed_at  timestamptz,
  confirmed_by  text,
  updated_at    timestamptz not null default now()
);

-- 4. 顧客の表示名
create table if not exists public.client_aliases (
  client        text primary key,
  display_name  text not null check (btrim(display_name) <> ''),
  updated_at    timestamptz not null default now()
);

alter table public.sga_expenses     enable row level security;
alter table public.monthly_closings enable row level security;
alter table public.client_aliases   enable row level security;

-- 権限A：顧客の表示名は、今の sites・reports と同じ扱い（アプリから読み書きできる）
do $$
begin
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'client_aliases' and policyname = 'app_all') then
    create policy app_all on public.client_aliases
      for all to anon, authenticated using (true) with check (true);
  end if;
end $$;
grant select, insert, update, delete on public.client_aliases to anon, authenticated;

-- 権限B：販管費と月の確定は、管理者の印が付いたログイン中のユーザーだけ
--   （auth.jwt() を select で包むのは、Supabase の勧める書き方。行ごとに読み直さず1回で済む）
do $$
declare t text;
begin
  foreach t in array array['sga_expenses', 'monthly_closings'] loop
    if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = t and policyname = 'admin_only') then
      execute format(
        'create policy admin_only on public.%I for all to authenticated
           using (((select auth.jwt()) -> ''app_metadata'' ->> ''role'') = ''admin'')
           with check (((select auth.jwt()) -> ''app_metadata'' ->> ''role'') = ''admin'')', t);
    end if;
  end loop;
end $$;
revoke all on public.sga_expenses, public.monthly_closings from anon, authenticated; -- 一度外してから、要る権利だけ付け直す
grant select, insert, update, delete on public.sga_expenses, public.monthly_closings to authenticated;

commit;

-- 確かめ（読むだけ。流したいときは先頭の「-- 」を消して、この2行だけを選んで Run）
-- select tablename, policyname, roles from pg_policies
--  where schemaname = 'public' and tablename in ('sga_expenses', 'monthly_closings', 'client_aliases');
