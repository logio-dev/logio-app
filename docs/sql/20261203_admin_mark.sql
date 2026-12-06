-- =====================================================================
-- LOGIO: 管理者の印を付ける（ステップ2　管理者ログイン）
-- 作成日: 2026-12-03
--
-- 実行する人: 西さん（Supabase ダッシュボード → SQL Editor → New query）
-- 実行する時: Authentication → Users → 「Add user」で管理者ユーザーを作ったあと。
--
-- 流し方
--   1. このファイルの中身を全部、New query に貼り付ける
--   2. 下の「ここに管理者のメールアドレス」の所（1か所）を、Add user で作ったユーザーのメールアドレスに書き換える
--      （' ' の中だけを書き換える。' は消さない）
--   3. 右下の緑の「Run」を押す
--   4. 下に表が出て、そのメールアドレスの行の「印」が admin になっていれば成功
--   ・印は、そのユーザーが次にログインしたときから効く（ログイン中なら、一度ログアウトしてログインし直す）
--
-- やること
--   ・そのメールアドレスのユーザーに、管理者の印（app_metadata の role = 'admin'）を付ける
--   ・ほかの中身（ログインのしかたの記録など）は消さずに残す
--
-- 安全のため
--   ・データを消す命令（DROP・DELETE・TRUNCATE）は入っていない
--   ・そのメールアドレスのユーザーが1人でない（見つからない・書き換え忘れ）ときは、何も書き換えずに止まる
--     （赤い字で「… のユーザーが 0 人見つかりました」と出る。メールアドレスを確かめて流し直す）
--   ・何度流しても同じ結果になる
--   ・2026-12-03 に、手元の練習用DB（PostgreSQL）で確かめ済み
--
-- 管理者を増やすとき：Add user でユーザーを作り、メールアドレスを書き換えて、もう一度これを流す
-- 印を外すとき（読むだけでなく書き換えるので、必要なときだけ）：
--   update auth.users set raw_app_meta_data = raw_app_meta_data - 'role' where lower(email) = lower('外す人のメールアドレス');
-- =====================================================================

begin;

do $$
declare
  target text := 'ここに管理者のメールアドレス';   -- ← ここだけ書き換える
  n int;
begin
  select count(*) into n from auth.users where lower(email) = lower(btrim(target));
  if n <> 1 then
    raise exception 'メールアドレス「%」のユーザーが % 人見つかりました（1人のはず）。何も書き換えていません', btrim(target), n;
  end if;
  update auth.users
     set raw_app_meta_data = coalesce(raw_app_meta_data, '{}'::jsonb) || jsonb_build_object('role', 'admin')
   where lower(email) = lower(btrim(target));
end $$;

commit;

-- 確かめ（読むだけ）：ユーザーの一覧と印
select email as メールアドレス,
       raw_app_meta_data ->> 'role' as 印,
       email_confirmed_at is not null as メール確認済み,
       created_at as 作った日時
from auth.users
order by created_at;
