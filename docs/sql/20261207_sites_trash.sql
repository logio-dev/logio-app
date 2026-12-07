-- =====================================================================
-- LOGIO: 現場のゴミ箱（sites に「ゴミ箱に入れた日時」と「入れた人」の欄を足す）
-- 作成日: 2026-12-07
--
-- 実行する人: 西さん（Supabase ダッシュボード → SQL Editor → New query）
-- 実行する時: 「現場の削除を管理者だけ・ゴミ箱つき」のアプリを本番に出す前
--
-- 流し方
--   1. このファイルの中身を全部、New query に貼り付ける
--   2. 右下の緑の「Run」を押す
--   3. 下に1行の表が出て、「現場の数」が今の現場の数（2026-12-07 に139）、「ゴミ箱の数」が 0 なら成功
--
-- やること
--   ・sites に2つの欄を足す
--       deleted_at（timestamptz）：ゴミ箱に入れた日時。空（NULL）＝ふつうの現場
--       deleted_by（text）       ：ゴミ箱に入れた管理者のメールアドレス
--   ・今ある現場は、どちらの欄も空のまま（＝今までどおりのふつうの現場）
--   ・project_info・reports は変えない
--
-- 安全のため
--   ・データを消す命令（DROP・DELETE・TRUNCATE）と、今ある行を書き換える命令（UPDATE）は入っていない
--   ・欄が足してあれば何もしない（何度流しても同じ結果になる）
--   ・アプリは、この欄が無いあいだも今までどおり動く（ゴミ箱へ・元に戻すのボタンが出ないだけ）
--   ・2026-12-07 に、手元の練習用DB（PostgreSQL）で2回続けて流し、2回とも同じ結果（139・0）になることを確かめ済み
-- =====================================================================

alter table public.sites add column if not exists deleted_at timestamptz;
alter table public.sites add column if not exists deleted_by text;

comment on column public.sites.deleted_at is 'ゴミ箱に入れた日時（空＝ふつうの現場）。管理者ページの「ゴミ箱」から元に戻せる';
comment on column public.sites.deleted_by is 'ゴミ箱に入れた管理者のメールアドレス';

-- アプリ（PostgREST）に新しい欄をすぐ知らせる
notify pgrst, 'reload schema';

-- 確かめ（読むだけ）
select count(*) as "現場の数",
       count(deleted_at) as "ゴミ箱の数"
from public.sites;
