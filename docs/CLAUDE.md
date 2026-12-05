# writersbase-tools 開発ガイド

VPS 上で定期実行する保守バッチの受け皿。**2026-09-02 に独立したプロジェクトとして扱うことにした。**

- 何であるか・誰が使っているか → [positioning.md](positioning.md)。⚠ **名前に反して writersBASE 向けではない**
- どう配られるか・運用の罠 → [deployment.md](deployment.md)
- ツール一覧・設定キー → [README.md](../README.md)

## 規約の正本

⚠⚠ **Ruby の書き方・進め方・表記の正本は [pooza/ginseng-style](https://github.com/pooza/ginseng-style) の `docs/`。** 以下には writersbase-tools 固有の差分だけを置く。

| ドキュメント | 内容 |
| --- | --- |
| [docs/ruby.md](https://github.com/pooza/ginseng-style/blob/main/docs/ruby.md) | 暗黙の return を使わない／論理的 2 スペース／`disable?` パターン／文字列のエンコーディング |
| [docs/workflow.md](https://github.com/pooza/ginseng-style/blob/main/docs/workflow.md) | Issue 駆動・ブランチ・マイルストーンとサイズラベル・リリース前レビュー・依存の制約 |
| [docs/writing.md](https://github.com/pooza/ginseng-style/blob/main/docs/writing.md) | 用語・パスとキーの書き方・⚠ マーカーの使い方・クロスリポジトリの Issue 参照 |

⚠ **共通に見える緩和を `.rubocop.yml` に足さないこと。** 共通化したい場合は pooza/ginseng-style に Issue を立てる。

### 固有の差分

- `.rubocop.yml` は `inherit_gem` の上に **`TargetRubyVersion: 3.3`** だけを置く。⚠ **CI の matrix の最小が 3.3**（Ubuntu の system ruby）のため（配る既定は 3.4）。matrix は実機の system ruby の系列を並べる（3.3 = Ubuntu、3.4 = FreeBSD）。⚠⚠ **実機の版と食い違うと CI が緑のまま実機で落ちる**（2026-07-18 に pkg から `ruby33` が消え、FreeBSD 機の自動ダンプが 2 か月止まった）。最小を上げたらここも上げる
- ⚠⚠ **Ruby は pin しない（`.ruby-version` を置かない・rbenv を要求しない）。** 道具の性質上、**導入のコストを低く保つことを優先**する（2026-09-29 オーナー判断）。OS 標準の Ruby で動かなければそれは仕方がない、という割り切り。⚠ pin すれば pkg から系列が消える事故や、apt で 3.3 以上が入らない台（Ubuntu 24.04）は解消するが、**全ノードで rbenv のビルドとパッチ版の追従が要る**ようになり、上の優先と逆になる。**守りは CI の matrix を実機の系列に合わせることで取る**
- `Gemfile` の `ginseng-style` は **SHA 固定**（`19506d0d…` ＝ v1.1.16・#177 で v1.1.14、#213 で v1.1.15、#230 で v1.1.16 へ上げた）。⚠ **タグは付け替えられるので `tag:` へ戻さない**（pooza/ginseng-style#75・#70）
- CI は ginseng-style の composite action（`ruby-check`）を使う（#69）。⚠⚠ **参照の SHA は `Gemfile` の ginseng-style と同じものに揃える。**版を上げるときは 2 か所を同時に書き換える
- ⚠ `ginseng-core` は `Gemfile` で **タグ固定**（`tag: 'v5.0.0'`・#177 で v1.24.0 → v2.4.2、#185 で v4.0.0、#199 で v5.0.0 へ上げた）。導入は #94 ＝ pooza/ginseng-style#103 のロールアウトで、⚠ **移行時は revision が 1 ビットも動いていない**（`b6e736d` は v1.23.7 のタグそのもので、`Gemfile.lock` の差分は `tag:` の 1 行だけ）。狙いは**破綻の受け皿を、無関係な `bundle update` から版を上げる PR の CI へ移すこと**
- ⚠⚠ **同じ「固定」でも ginseng-style は SHA、ginseng-core は tag。矛盾ではない。**ginseng-style は **CI で実行されるコード**（composite action。`release-tag` は呼び出し側の `contents: write` を受け取る）なので、**付け替え可能なタグ自体が脅威**になる（pooza/ginseng-style#75）。ginseng-core は**実行時の依存**で、要件は「いつ版が動くかを人が決めること」だけなので tag で足りる（#103 も「`tag:`（または SHA）」と書いている）。⚠ **どちらかに揃えようとして倒さないこと**

- ⚠ **`ginseng-*` は Dependabot の version update から外してある**（`.github/dependabot.yml` の `ignore`・#139・2026-10-11 オーナー判断）。固定した版をいつ・どこまで上げるかは人が決めていて、Dependabot の PR はその判断を持てなかった（#159 → #172 は上流が v2.4.2 のときに v2.0.0 止まりで、json 3.0 / facets 4.0 を連れてきた。SHA 固定の ginseng-style には PR が 1 本も来ていない）。⚠⚠ **ずれに気づく経路はセッション同期だけになった** —— 同期のスキル（`.claude/skills/sync/scripts/ginseng_pin_drift.rb`）を毎回回すこと。⚠ 止め方は `ignore`（`allow` で絞ると security update まで止まる）。⚠⚠ **`ignore` は名前だけ（`update-types` を付けない）**（#198・2026-11-03 オーナー判断）
  - #182 では「名前だけの `ignore` は **security update にも効く**」（Codex の指摘・GitHub のドキュメント）ので `version-update:*` の 3 種を並べたが、⚠ **その形は git 参照の ginseng-core に効かず、2026-11-02 に PR #197（v4.0.0 → v4.3.0・version update）が来た**
  - ⭕ **名前だけにしても失うものは無い。**ginseng-* は 2 本とも rubygems に無く（API が 404）、Advisory Database は registry の gem を名前で引くので、**アドバイザリが付く経路がそもそも無い** ＝ security update は来ない。⚠⚠ **Codex に同じ指摘をされても戻さないこと**
  - ⚠ 効いたかどうかは、次の週次実行（月曜 03:00 JST）で ginseng-* の PR が来ないことで見る

### 保留中の依存の更新

- ⏳ **`sentry-ruby` 7.x（PR #221 ＝ 7.3.0）は意図的に保留**。⚠ 元の PR #93（7.0.0）は **2026-10-04 に #171（7.1.0）へ、#171 は 2026-11-02 に #196（7.2.0）へ、#196 は 2026-11-22 に #221 へ、Dependabot が自分で差し替えた**（判断を変えたわけではない。#221 の CI は 3.3 / 3.4 とも緑だが、下の確認は CI では取れない）。tools が触る API（`Sentry.init` / `capture_exception` / `before_send` / `close`）は無傷だが、7.0.0 で **logs / metrics が既定で有効**になり（`enable_logs` / `enable_metrics` は撤去）、`send_default_pii` が deprecated（`data_collection` へ）。⚠⚠ **1.6.0 は「失敗が Sentry に出るようになる」リリースなので、送信経路の挙動が黙って変わるのは最も避けたい**。dev1 で例外を 1 件飛ばし `env` 付きで着弾するのを確認してからマージする。**閉じないこと**（⚠ Dependabot が新しい版で差し替えるのは構わない。番号が変わったらここを直す）

## ブランチ

⚠ **`main` だけを使う。**feature ブランチを切って `main` へ直接 PR を出す。

- 命名は `fix/<issue>-<slug>` / `feat/<issue>-<slug>` / `chore/<issue>-<slug>`（実績は `feature/<issue>-<slug>` も混在）
- ✅ **`origin/develop` は 2026-09-19 に削除した。**⚠ **2025-04-13 〜 2026-02-23 は主力として使っていた**（PR #6〜#29 の **20 本**が `develop` → `main`。最後は #29 ＝ `fc6ace6`）が、⚠ **この規模の道具には合わない運用**だと判断して feature ブランチ直 PR へ移り、以後 7 か月使われないまま `main` に対し **behind 112 / ahead 0** になっていた（固有コミット 0 件・tip の `8591f92` は `main` の祖先だったので、失われたものは無い）。⚠⚠ **復活させないこと。**
- ⚠ **リモートに残っているブランチは `main` と作業中のものだけ**にする。マージ済みのブランチは PR のマージ時に消す（⚠ squash マージだと tip が `main` の祖先にならないので、`--merged` ではなく **PR の状態**で判断する）
- ⚠ `gh pr create` は `--base main` を明示する
- コミットメッセージには対応する Issue 番号を含める（`#37 Sentry を導入して…`）

## Issue とマイルストーン

- 課題・タスクは GitHub Issue で管理する。⚠ **docs に書いただけでは管理されていない扱い**
- サイズラベル（`size:S` = 1 / `size:M` = 3 / `size:L` = 8）と重み予算（1 マイルストーン 20〜25）は ginseng-style の `docs/workflow.md` が正本
- ⚠ **新しいマイルストーンに着手したら、まずバージョンをバンプする**（開発中の版を常に識別できる状態に保つ）。⚠⚠ **バンプは出荷の合図ではない。**出荷を確定させるのはタグ
- ⚠ **元の要件を先送りするときは、受け皿の後続 Issue を起票するまでクローズしない**

## リリース運用

**バージョンの正本は `config/application.yaml` の `/package/version`。**

1. マイルストーンの Issue をすべて消化する
2. **リリース前レビュー**（下記）。赤のみ本リリースで対応し、黄・緑は Issue 起票して次リリースへ送る
3. セキュリティ確認（Dependabot アラート・`bundle update`）
4. **実機での確認**（下記「リリース前の実機確認」）
5. `/package/version` をバンプ（着手時に済んでいれば不要）
6. `main` の CI が緑であることを確認する
7. `gh release create vX.Y.Z --target main --title "X.Y.Z"` でタグとリリースノートを作る
8. **リリース後**: 利用側へ反映する。⚠ **タグを打っただけでは 1 台にも届かない** — [deployment.md](deployment.md) の 2 経路を回し、pooza/chubo2 の `docs/infra-history.md` に反映を記録する

### v1.14.0（2026-12-05 タグ）—— ✅ **2026-12-05 に chubo2 管理の 13 台へ配った**

**最新タグは v1.14.0**（公開 2026-12-05）。マイルストーン `1.14.0` は閉じた。v1.13.0 が配られないうちに出したので、反映の受け皿は v1.13.0 のもの（pooza/chubo2#325 と tsunagal/writersbase-env#258）へ相乗りさせた（タイトルも 1.14.0 へ直した）。✅ **2026-12-05 に chubo2 が 13 台（zugoga → dev24〜27・dev29・noah・shallu・gomander・vulcan・pirazal・pirazis → deas）を v1.12.0 から上げた**（v1.13.0 を飛ばした・`bin/chubo --recipes=writersbase_tools`・全台 `bundle check` 通過）。**pooza/chubo2#325 はクローズ**・記録は chubo2 `bb95328`。⚠ こちらでも zugoga・deas・vulcan・dev27・dev29 で `git describe --tags` が v1.14.0 なのを見た。✅ **zugoga に入ったので pooza/mastodon#1037 へ知らせた**（2026-12-05）。⏳ **writersBASE 側のノードは別経路**（tsunagal/writersbase-env#258・open）

`/package/version` は 1.14.0（#229 でバンプ）。

| Issue | 内容 | 状態 |
| --- | --- | --- |
| #229 | バンプ | ✅ #231 |
| #157 | `misskey_emoji_sync` が tootctl の非ゼロ終了でも、出ている下書きは送ってから失敗として報告する（pooza/mastodon#975 の仕様が 2026-12-05 に決まった） | ✅ #233 |
| #230 | ginseng-style を v1.1.15 → v1.1.16 へ上げる（rubocop 1.93 系） | ✅ #232 |

- ⚠⚠ **#157 は反映の順番が決まっている。**tools の見直しを zugoga に入れる → pooza/mastodon#1037（#975 の実装）をマージ → 次の Mastodon の版上げで zugoga へ。⚠ **逆順だと、一部のコピーに失敗した日に成功ぶんの告知が消える**（次回は差分ゼロで二度と出ない）。向こうは tools が zugoga に入るまで #1037 をマージしない。⚠ **zugoga に入ったら #1037 にコメントで知らせる**
- #975 の仕様: 一部のコピーに失敗 → 成功ぶんの下書きを出し終えてから exit 1（stderr に `Failed to copy N emoji`）。取得の失敗（`MisskeyEmojiSync::Error`）→ 下書きを出さずに exit 1。⚠ 下書きの無い非ゼロ終了は、書式のずれ（#144）ではなく同期の失敗として 1 件だけ積む
- ⚠ 取得の失敗は、以前は例外で抜けていたが、いまは `failure` に積んで返す（`bin/wb` が `ToolError` にするので、Sentry / Kuma へ届くのは同じ）
- ⏳ **1.14.0 の実機確認で、#162 の `env` が YAML からは効いていないことが分かった**（**#234**・ginseng-core の `key_flatten` が名前を小文字にする）。実害は無いので**次の版で直す**（2026-12-05 オーナー判断）。直すと `DB_PORT` を書いた台で接続先が変わるので、残すかどうかを pooza/chubo2#327 で確認してもらっている

#### リリース前レビュー: 2026-12-05（1.14.0）

⚠ **v1.13.0 から `main`（`1a48808`）までのコードの差分（`app` / `bin` / `config` / `Gemfile` / `Gemfile.lock` / `.github`）を単一セッションで全部読んだ。**6 ファイル・約 60 行（実体は #157 の 2 ファイル）。**赤 0・黄 0・緑 2。**既定値の変更は無い。Dependabot の open アラートは 0 件・`main` の CI は緑。

- ⭕ `allow_failure:` を使うのは `misskey_emoji_sync` だけ。ほかの tootctl の道具（`TootctlCommands` / `mastodon_follow`）は従来どおり非ゼロで例外
- ⭕ 失敗の文面は `Tool#command_error` を通る（伏せてから縮める）。tootctl の引数に webhook は載っていない（#127）

**緑（起票せず・次に触るときの申し送り）**

- 取得の失敗は Sentry に `ToolError` として載る（以前は tootctl の失敗の例外そのもの）。文面は同じ stderr
- `MastodonStatusesRemoveToolTest` の 2 件が、配備先の設定（`commands` / `env` の上書き）に左右される → #234 で直す

#### 実機確認: 2026-12-05（1.14.0・zugoga / dev24 / dev27）

`main`（`1a48808`）を `git archive` で `/var/tmp` へ展開し、`BUNDLE_PATH` で gem を別の置き場へ入れ、cron 相当の `sudo env -i ... LANG=C.UTF-8` から回して、終わったら消した（3 台とも `v1.12.0` のまま）。

| 見たこと | 台 | 結果 |
| --- | --- | --- |
| `bundle install` → `bundle check` | zugoga / dev24（FreeBSD 15・ruby 3.4.13）/ dev27（Ubuntu・3.3.8） | ✅ ginseng-style 1.1.16・rubocop 1.93.0 |
| `rake test` | dev24 / dev27 | ✅ 174 件・失敗 0・omission 2 |
| `rake test` | zugoga | ⚠ 2 件失敗（`MastodonStatusesRemoveToolTest`・node yaml の上書きに左右される・#234） |
| `bin/wb reboot_required` | 3 台 | ✅ exit 0 |
| `misskey_emoji_sync`（本物の origin・`ruby` から `body`） | zugoga | ✅ 先に tootctl の dry-run で 0 件を確かめてから。`Nothing to announce.`・`failure` は空 |
| `misskey_emoji_sync`（origin を `https://nonexistent.invalid` へ差し替え） | zugoga | ✅ tootctl が非ゼロで終わり、下書きは無く、`failure` に 1 件（stderr を縮めたもの）・`failed?` は真 |

- ⚠ **一部のコピーに失敗する経路（下書きを送ってから失敗にする）は実機で通していない。**zugoga の tootctl は #975 の前の版。テストでだけ見ている
- ⚠ `ruby` から呼んだので Kuma / Sentry へは送っていない。⚠ zugoga で `rake test` を回したので、テストのログ行が `/var/log/writersbase-tools.log` に混じっている（19:20 前後）

### v1.13.0（2026-12-05 タグ）—— ⏳ **反映待ちのまま v1.14.0 が出た**

**当時の最新タグ**（公開 2026-12-05）。マイルストーン `1.13.0` は閉じた。⏳ **反映の受け皿は pooza/chubo2#325 と tsunagal/writersbase-env#258**（2026-12-05 起票）。⚠ 配るときは `bundle install` が要る（`rake install` は不要）。

`/package/version` は 1.13.0（#217 でバンプ）。⚠ 依頼の無い時期に、依存の追随を済ませる回（1.12.0 と同じ型）。

| Issue | 内容 | 状態 |
| --- | --- | --- |
| #217 | バンプ | ✅ #218 |
| #219 | activesupport 8.1.4.1・addressable 2.9.2・nokogiri 1.19.7 へ上げる（Dependabot のアラート 11 件・うち high 1） | ✅ #220（open のアラートは 0 件に戻った） |
| #213 | ginseng-core を v5.0.0 → **v7.2.0**、ginseng-style を v1.1.14 → v1.1.15 へ上げる（Issue の目標は v7.0.1 だったが、12-05 の同期で v7.2.0 へ進めた） | ✅ #226（addressable 2.10.0 のアラート 14 件も解消） |
| #224 | リポジトリが tsunagal の org へ移った（参照の書き換え） | ✅ #225 |

- ⚠⚠ **このリポジトリは Dependabot の自動のセキュリティ修正が無効**（`automated-security-fixes` は `enabled: false`）。アラートが出ても PR は来ないので、**同期手順の Dependabot の段で拾って手で上げる**（#219 は 11-10〜11-13 に出たアラートを 11-15 の同期で拾った。chubo2 は同じ addressable を自分の PR で上げていた）
- ⚠ #220 で `Gemfile.lock` が動いたのは 3 つの gem だけ（`bundle update --conservative`）。配るときは `bundle install` が要る（nokogiri は FreeBSD では native 拡張をビルドする）
- ⭕ **ginseng-core v5.1.0 〜 v7.0.1 で tools に届くのは、ログの見え方と `/logger/level` だけ**の見込み（突き合わせは #213）。v7.0.0 の破壊的変更は `Daemon#stop`（tools は常駐しない）。v7.0.1 の security（`Logger#unknown` / `add` の直呼びがマスクを通らない）は、tools がどちらも呼んでいないので当たらない
- ⭕ **v7.1.0 〜 v7.2.0 も tools には届かない見込み**（突き合わせは #226 の本文）。`host_validator` も `max_bytes:` も使っておらず、HTTParty / `Addressable::URI` を直接呼んでいない。⚠ v7.1.2 から、読めない URL は `Addressable::URI::InvalidURIError` ではなく `Ginseng::GatewayError` になる（tools に前者の `rescue` は無い）。⚠ `misskey_emoji_sync` の `webhook_masked?` は `Ginseng::URI.parse` を直接呼ぶので、addressable 2.10.0 では読めない webhook が tootctl の前に例外になる（黙って通るより安全な向き）
- ⚠ **#226 で lock が動いたのは ginseng の 2 本・addressable 2.10.0・httparty 0.25.1・rubocop 1.92.3（と regexp_parser の下限）だけ**。multi_json は依存から外れた。配るときは `bundle install` が要る
- ⚠ **2026-12-02 にリポジトリが THE-POWERNEWS から tsunagal の org へ移った**（#224・運用の Tsunagal 社への移管の一部）。参照は #225 で書き換えた。GitHub の転送は効いているが、旧い org に同名のリポジトリができると切れる。✅ **tsunagal でも Codex の `@codex review` は動く**（#225 / #226 で確認）

#### リリース前レビュー: 2026-12-05（1.13.0）

⚠ **v1.12.0 から `main`（`4a817c3`）までのコードの差分（`app` / `bin` / `config` / `Gemfile` / `Gemfile.lock` / `.github`）を単一セッションで全部読んだ。**tools 側のコードは `environment.rb` の 1 ファイルだけ（#212 で上流と同じ写しの `test?` / `development?` / `production?` を消した）。ほかは依存の版と `/package/url`・`/package/version`。**赤 0・黄 0・緑 2。**既定値の変更は無い。Dependabot の open アラートは 0 件・`main` の CI は緑。

- ⭕ **#212 の写しの削除は v7.2.0 でも同じ判定**（上流の `development?` / `production?` は `type.to_s` で比べ、`test?` は `ENV['TEST'].present?`）。`type` は tools が上書きしたまま（`/environment` だけを見る）
- ⭕ v7.1.0〜v7.2.0 の突き合わせは #226 の本文（tools に届くものは無い見込み）

**緑（起票せず・次に触るときの申し送り）**

- HTTP の失敗は、ginseng-core が自分で error の行を 1 本残す（`error:` / `url:` / `count:` 付き・`url:` は `[FILTERED]`）。`Heartbeat` の `ハートビート送信失敗` の warn と並んで出る
- 1.12.0 の 🟡 #207（Sentry へ送る前の伏せ方）は open のまま持ち越し

#### 実機確認: 2026-12-05（1.13.0・dev24 / dev27）

`main`（`4a817c3`）を `git archive` で `/var/tmp` へ展開し、`BUNDLE_PATH` で gem を別の置き場へ入れ、cron 相当の `sudo env -i ... LANG=C.UTF-8` から回して、終わったら消した（両台とも `v1.12.0` のまま）。設定は実機の `local.yaml`、差し替えは展開先の `config/<ホスト名>.yaml` だけ。

| 見たこと | 台 | 結果 |
| --- | --- | --- |
| `bundle install` → `bundle check` | dev24（FreeBSD 15.1・**ruby 3.4.13**）/ dev27（Ubuntu・ruby3.3 `3.3.8-2ubuntu3.2`） | ✅ ginseng-core 7.2.0・addressable 2.10.0・httparty 0.25.1・nokogiri 1.19.7・activesupport 8.1.4.1・`pg` 1.7.0（libpq 18）・`mysql2` 0.5.7 |
| `rake test`（system Ruby で） | 両台 | ✅ 170 件・失敗 0・omission 2 |
| `bin/wb reboot_required` | 両台 | ✅ exit 0・**b-shock の Kuma へ `up` が 200**（`url:` は `[FILTERED]`） |
| `CommandLine` の子の環境 | 両台 | ✅ `env=` の値は届き、`BUNDLE_*` / `GEM_*` / `RUBYOPT` / `RBENV_*` は 0 件。`user: nobody` でも届く |
| httparty 0.25.1 / addressable 2.10.0 の TLS と HTTP | 両台 | ✅ `api.wordpress.org` は 200・Kuma 2 台（b-shock・writersBASE）は無効なトークンで 404 が `Ginseng::GatewayError` になる |
| `wordpress_outdated`（仮の 7.0.3） | 両台 | ✅ `導入 7.0.3 / 最新 7.0.9` を `alert` に出し、`failed?` は偽 |
| `mastodon_maintenance`（`commands` を `version` へ） | dev24 | ✅ exit 0・`{success: ["version"], failure: []}` |

- ⚠ **Sentry へ送る経路（#207）と、ダンプ・スナップショット・rclone は回していない**
- ⚠ dev24 の `/var/tmp` に 10-19（1.10.0 の実機確認）の `wbt-check` / `wbt-check-gems` が残っていた（消し忘れ）

### v1.12.0（2026-11-03 タグ）—— ✅ **2026-11-07 に chubo2 管理の 12 台へ配った**

**当時の最新タグ**（`566f7d7`／公開 2026-11-03）。✅ **2026-11-07 に chubo2 が 12 台（本番 7 台・dev24〜27・noah）を v1.11.0 から上げた**（`chuboctl --recipes=writersbase_tools`・12 台とも `git describe --tags` が v1.12.0・`bundle check` 通過）。**pooza/chubo2#295 はクローズ**・記録は chubo2 `e997924` と `docs/infra-history.md`。⚠ shallu / zugoga の `bundle check` に出る `missing extensions` の警告は FreeBSD 14 の頃の古い gem（nokogiri 1.19.2 など）で、この版とは無関係（chubo2 の見立て）。⚠ **writersBASE 側のノード（dev1 / dev2 / staging）は別経路で、2026-12-02 に env が v1.12.0 を流した**（#224 の本文。tools 側の受け皿だった #223 は取り下げ）。✅ **#198 は 2026-11-15 に閉じた**（11-09 03:00 JST の週次実行で ginseng-* の PR が来なかった。その時点で v6.0.0 / v6.1.x が出ていたので、名前だけの `ignore` は git 参照にも効いた）

`/package/version` は 1.12.0（#201 でバンプ）。マイルストーン `1.12.0`（5 件・重み 5）。⚠ 依頼の無い時期に、依存の追随をまとめて済ませる回。

| Issue | 内容 | 状態 |
| --- | --- | --- |
| #201 | バンプ | ✅ #202 |
| #198 | Dependabot の `ginseng-*` の `ignore` が効いていない（#197 が来た）。名前だけの `ignore` に戻す（2026-11-03 オーナー判断） | ✅ #203（Issue は 11-09 の週次実行を見て 11-15 に閉じた） |
| #199 | ginseng-core を v4.0.0 → v5.0.0 へ上げる | ✅ #204 |
| #195 | `WritersBase::TestCase` の `load` の写しを消す（ginseng-core v4.3.0 から） | ✅ #205 |
| #206 | crass を 1.0.8 へ上げる（GHSA-pq4g-8rxf-4g29・リリース前のセキュリティ確認で検出） | ✅ #208 |

- ⚠ **#199 で `Gemfile.lock` が動いたのは ginseng-core の 1 行だけ**（`bundle update --conservative`）。配るときは `bundle install` が要る。`rake install` の流し直しは不要
- ⭕ **v4.1.0 〜 v5.0.0 の「利用側で変わること」は、ログの見え方を除いて tools に届かない**（突き合わせは #199）。v5.0.0 の破壊的変更は `RedirectGuard` を挿した口だけで、tools は `guard_redirects!` を使っていない
  - ⚠ **ログの見え方は変わる**: v4.4.0 から、URL でない文字列の `key=value` / `key: value` も伏せる（`password: required` → `password: [FILTERED]`）。ツールの失敗の文面（`error:` に載る外部コマンドの出力）の一部が伏せられうる
  - ⚠ v4.1.0 で CA バンドルから eMudhra の 3 本が外れた。tools が TLS で話す相手（Kuma・WordPress の更新 API・webhook）は該当しない見込みだが、リリース前の実機確認で `reboot_required` の push と `wordpress_outdated` を通すこと
  - ⚠ `WritersBase` の 8 クラスが上流のメソッドを上書きしていないことは、上げたあとの実物で確かめた（上書きは `TestCase.load` / `names` / `dir` だけ ＝ #195 で消す写し）
- ✅ **#195 で `TestCase.load` / `names` / `dir` の写しを消した。**⚠ **読めなかったテストファイルは失敗として数えられる**ようになった（以前は `- case:` の 1 行だけで緑。未定義の定数を踏むファイルを 1 本置いて、`LoadError1Test` の失敗になることを確かめた）。`ENV['TEST']` の値は `Package.full_name` から `Package.name` に変わるが、tools は `.present?` しか見ていない。⚠ 意図して飛ばすファイルが要るときは `skip_case?` を上書きする（`rescue` へ落とさない）

- ⏳ **2026-11-07 の同期で、ginseng-core が v5.1.0 / v6.0.0（⚠ 破壊的変更・既定の HTTP の経路もリダイレクトを自前で追う）、ginseng-style が v1.1.15 を出していた。**受け皿は **#213**。⚠ 11-15 には ginseng-core が v7.0.1 まで進んでいた → 1.13.0 で上げる（下記）

#### リリース前レビュー: 2026-11-03（1.12.0）

⚠ **v1.11.0 から `main`（`9dc0fdf`）までのコードの差分（`app` / `bin` / `config` / `Gemfile` / `Gemfile.lock` / `.github`）を単一セッションで全部読み、ginseng-core v4.0.0 → v5.0.0 の `lib/` の差分（10 ファイル・約 490 行）も読んだ。**tools 側は 5 ファイル・約 50 行（実体は #195 の削除と #198 の設定）。**赤 0・黄 1・緑 3。**既定値の変更は無い。`main` の CI は緑。⚠ Dependabot の open アラートが 1 件（crass・#206）あり、このリリースで上げた。

| | Issue | 観点 |
| --- | --- | --- |
| 🟡 黄 | [#207](https://github.com/tsunagal/writersbase-tools/issues/207) Sentry へ送る前の伏せ方を `Masking#mask` に寄せる | セキュリティ |

- **#207** … v4.4.0 から `Logger` は文字列の中の `key: value` も伏せるが、`scrub_sentry_text` は `mask_urls_in` しか通さないので、**`token: abc` がログでは伏せられ Sentry では素通り**する（実物で確認）。⚠ v4.0.0 のときから Sentry 側の伏せ方は変わっていない（退行ではない）ので送る
- ⭕ **`CommandLine` の子プロセスの環境は同等。**v5.0.0 は `Bundler.with_unbundled_env`（プロセスの `ENV` を差し替える）をやめ、`Bundler.unbundled_env` ＋ `child_env` を `unsetenv_others: true` で渡す。どちらも元は bundler 起動時の環境で、⚠ **tools は起動後に `ENV` を足して子へ渡していない**（`ENV['BUNDLE_GEMFILE']` は `BUNDLE_*` なのでどちらでも剥がれる）。dump の `MYSQL_PWD` / `PGPASSWORD`・tootctl の `env` は従来どおり `env=` で渡る
- ⭕ `webhook_masked?` は v5.0.0 でもモロヘイヤの webhook のパスを伏せる（`MisskeyEmojiSyncToolTest`）。v4.2.0 の `mask_url_host_paths` は Slack / Discord のホストだけ

**緑（起票せず・次に触るときの申し送り）**

- v5.0.0 の `sudo` の経路は、`env` の値を `sudo` 自身の環境にも載せる（以前は `sudo` の引数だけ）。`sudo` が環境を捨てるので子には効かず、`ps` から読めるのは従来どおり引数のほう
- `writers_base.rb` の `mask_urls_in` のコメント（1.7.1 から持ち越し）は #207 で消す
- v4.1.0 で CA バンドルから eMudhra の 3 本が外れた。下の実機確認で、Kuma（b-shock・writersBASE）と WordPress の更新 API への TLS を通す

#### 実機確認: 2026-11-03（1.12.0・dev24 / dev27）

`main`（`181c44c`）を `git archive` で `/var/tmp` へ展開し、`BUNDLE_PATH` で gem を別の置き場へ入れ、cron 相当の `sudo env -i ... LANG=C.UTF-8` から回して、終わったら消した（両台とも `v1.11.0` のまま）。設定は実機の `local.yaml`、差し替えは展開先の `config/<ホスト名>.yaml` だけ。

| 見たこと | 台 | 結果 |
| --- | --- | --- |
| `bundle install` → `bundle check` | dev24（FreeBSD 15.1・ruby 3.4.9）/ dev27（Ubuntu・3.3.8） | ✅ ginseng-core 5.0.0・crass 1.0.8・`pg` 1.7.0（libpq 18.6）・`mysql2` 0.5.7 |
| `rake test`（system Ruby で） | 両台 | ✅ 170 件・失敗 0・omission 2（#195 の後の core の `load` が system Ruby でも通る） |
| `bin/wb reboot_required` | 両台 | ✅ exit 0・**b-shock の Kuma へ `up` が 200**（`url:` は `[FILTERED]`） |
| `CommandLine` の子の環境（v5.0.0 の `unsetenv_others`） | 両台 | ✅ `env=` の値は届き、`BUNDLE_*` / `GEM_*` / `RUBYOPT` / `RBENV_*` は 0 件。`user: nobody`（`sudo` の経路）でも `env=` が届く。非ゼロ終了は例外 |
| 同梱の CA で TLS（v4.1.0 で eMudhra 3 本が外れた） | 両台 | ✅ `uptime.writersbase.net` は無効なトークンで 404（TLS は通る）・`api.wordpress.org` は 200 |
| `wordpress_outdated`（仮の 7.0.3） | 両台 | ✅ `導入 7.0.3 / 最新 7.0.8` を `alert` に出し、`failed?` は偽（Kuma へは送っていない） |
| `mastodon_maintenance`（`commands` を `version` へ） | dev24 | ✅ `{success: ["version"], failure: []}`（`sudo -u mastodon` ＋ `bash -lc` の経路） |

- ⚠ 最初の回は、仮の `version.php` を `<?php $wp_version = ...` と 1 行で書いたため、`$wp_version を読めません` の例外になった（`VERSION_PATTERN` は行頭を見る）。**読めなければ黙らず例外にする設計どおり**で、仮のファイルを直して回し直した
- ⚠ **Sentry へ送る経路（#207）と、ダンプ・スナップショット・rclone は回していない**（`CommandLine` は上の `env` の確認で代えた）

### v1.11.0（2026-10-24 タグ）—— ✅ **2026-10-25 に chubo2 管理の 12 台へ配った**

**当時の最新タグ**（公開 2026-10-24）。✅ **2026-10-25 に chubo2 が 12 台（本番 7 台・dev24〜27・noah）を v1.9.0 から v1.11.0 へ上げた**（v1.10.0 を飛ばした・`bundle install` と `rake install` は `chuboctl --recipes=writersbase_tools` で兼ねた・12 台とも `bundle check` 通過・`reboot_required` を宣言した 10 台で periodic を `env -i` で回して exit 0）。**pooza/chubo2#282 はクローズ**・記録は chubo2 `f20728a` と `docs/infra-history.md`。⚠ `--keep-tags` の行（#175）が weekly のログに残るかは、chubo2 側が zugoga の次の weekly で見る。⚠ **writersBASE 側のノードは別経路**（tsunagal/writersbase-env#137・open。版は未確認）

`/package/version` は 1.11.0（#187 でバンプ）。マイルストーン `1.11.0`（3 件）。

| Issue | 内容 | 状態 |
| --- | --- | --- |
| #187 | バンプ | ✅ #189 |
| #188 | `rsync_backup` で送り先の名前をエントリごとに付けられるようにする（旧 ginseng の `rsync` からの移行。kues ＝ #34・MINC ＝ pooza/chubo-minc#4 / #5） | ✅ #190 |
| #185 | ginseng-core を v2.4.2 → v4.0.0 へ上げる | ✅ #191 |

- ⚠ **#188 は受けられる形を用意するだけ。**kues と MINC の機を移すかどうかは利用側（chubo2#211 / chubo-minc#4・#5）が決める。⚠ 文字列の書き方で通っていた設定は、下の 2 つに当たらない限りそのまま通る（shallu / zugoga の node yaml は当たらないことを 2026-10-19 に確かめた）
  - ⭕ **kues は 2026-10-23 に Ubuntu 26.04 へ上がり、system の Ruby が 3.3 になった**（chubo2#265・`5eccd44`）。tools が動く系列（CI の matrix の最小 3.3）に入ったので、Ruby の側では移す妨げが無くなった
- ✅ **#192（Ruby の正規表現・String の脆弱性）は 2026-12-05 に閉じた。**確かめる版は 11-19 に 3.3.14 / 3.4.13 へ変わった（11-18 の告知の 7 件）。FreeBSD は ports の `main` と `2026Q4` の両方が 3.3.14 / 3.4.13、Ubuntu resolute は `ruby3.3 3.3.8-2ubuntu3.2`（11-19）の changelog に 7 件が入っている（版番号は 3.3.8 のまま）。⚠ **実機に入るのは利用側の pkg / apt の更新**
- ⚠⚠ #188 から次は**設定エラー**になる（1 件も送らずに落ちる）。どれも `--delete` で受け側を壊しうる形
  - 送り先が重なる `sources`（同じ送り先が 2 回・一方がもう一方の下）
  - 空の要素（YAML の `- ` だけの行。以前は `File.join(path, nil)` で落ちていたが、`to_s` で丸めると送り元 `/`・送り先 `dest` の直下になる）、`.` / `..` の段を含むパス
- ⚠ `name` に使える文字は英数字と `.` `_` `-` だけ（送り先は受け側のシェルを通るので、`*` `?` `[` が展開される）。⚠ **従来の文字列の書き方には掛けていない**（挙動を変えないため）
- ⚠ #190 で Codex が 4 回指摘した（P3 1・P1 2・P2 1）。うち P1 の 1 件（空の要素）は**私の変更で入った退行**だった。`--delete` を持つ道具の設定の入口は、「`to_s` で丸めない」「送り先が受け側のシェルを通る」を前提に読むこと
- ⚠ **#185 は 1.10.0 には入れていない**（1.10.0 はレビューと実機確認を v2.4.2 で済ませたため）。v3.0.0 / v4.0.0 の「利用側で変わること」との突き合わせは #185 に書いた。⚠ tools に効くのはログの見え方だけ（`secrets=` に渡すのは配列だけ・`guard_redirects!` を使っていない・`mask_url` を直接呼ぶのは単一の URL を渡す `webhook_masked?` だけ）

#### リリース前レビュー: 2026-10-24（1.11.0）

⚠ **v1.10.0 から `main`（`85e2744`）までのコードの差分（`app` / `bin` / `config` / `Gemfile` / `Gemfile.lock` / `.github`）を単一セッションで全部読んだ。**4 ファイル・約 120 行（実体は `rsync_backup_tool.rb` と ginseng-core の版）。**赤 0・黄 0・緑 3。**従来の文字列の書き方の送り先（`File.join(path, src)`）は v1.10.0 と同じ。既定値の変更は無い。Dependabot の open アラートは 0 件・`main` の CI は緑。

- ⭕ 設定の誤りは `entries` が**送る前に**まとめて検査し、`Ginseng::ConfigError` で落ちる（以前はソースごとの失敗）。`--delete` を持つ道具なので、こちらへ倒すのが正しい
- ⭕ **ginseng-core v4.0.0 の `required_ruby_version` は `>= 3.3`**。system Ruby（Ubuntu 3.3・FreeBSD 3.4）で動く

**緑（起票せず・次に触るときの申し送り）**

- `{src:, name:}` の `src` は相対パスも受ける（文字列と同じ。periodic はチェックアウトへ `cd` してから走るので、チェックアウトの下を送る）
- `{src:, name:}` の `src` の `.` / `..` は検査していない。送り元の側なので受け側は壊さない
- 成功の記録は `src` だけ。同じ `src` を別の `name` で 2 回送ると見分けられない

#### 実機確認: 2026-10-24（1.11.0・dev24 / dev27）

形は 1.10.0 と同じ（`main` ＝ `85e2744` を `/var/tmp` へ別 clone・`BUNDLE_PATH` で gem を別の置き場へ・cron 相当の `sudo env -i ... LANG=C.UTF-8`・終わったら消す。両台とも `v1.9.0` のまま）。⚠⚠ **`rsync_backup` は外へ送っていない** —— `RSYNC_RSH` を「ホスト名を捨てて手元の `sh -c` で実行する」ラッパーに差し替え、受け側のシェルを通る経路ごと台の中で回した。heartbeat は `127.0.0.1` へ向け、Sentry は切った。

| 見たこと | 台 | 結果 |
| --- | --- | --- |
| `bundle install` → `bundle check` | dev24（FreeBSD 15.1・ruby 3.4.9）/ dev27（Ubuntu 26.04・3.3.8） | ✅ ginseng-core 4.0.0・`pg` 1.7.0（libpq 18.6）・`mysql2` 0.5.7 が読める |
| `bin/wb reboot_required` | 両台 | ✅ exit 0・**Kuma へ `up` が 200**（`url:` は `[FILTERED]`） |
| `rsync_backup`（文字列 1・`{src:, name:}` 2。うち 1 つは `nested/c.d`） | 両台 | ✅ exit 0・`<dest>/var/tmp/.../a`（従来の形）・`<dest>/local.b`・`<dest>/nested/c.d`（`--mkpath`）。`local.b` の先客のファイルは `--delete` で消え、**隣の `keep/` は無傷**・`.git` は除外 |
| 設定エラー（送り先の重なり・`dest:` の写し・空の要素・`name: 'a*'`） | 両台 | ✅ 4 つとも `Ginseng::ConfigError` で、**送り先のディレクトリが作られていない**（1 件も送っていない） |

- ⚠ **本物の受け側（seas）へ送る経路は回していない。**ssh の部分は 1.10.0 から変わっていない

### v1.10.0（2026-10-19 タグ）—— ⚠ **配らないまま v1.11.0 が出た**

**当時の最新タグ**（`ea89e49`／公開 2026-10-19）。⚠⚠ **1 台にも届いていない**（全台 v1.9.0 のまま・dev24 / dev27 で実測）。chubo2 管理の台は `chuboctl --recipes=writersbase_tools`（`bundle install` と `rake install` を兼ねる）・writersBASE 側は env のレシピ。反映の受け皿は **pooza/chubo2#282**（2026-10-19 起票）

`/package/version` は 1.10.0（#176 でバンプ）。マイルストーン `1.10.0`。⚠ **`1.9.1` ではなく `1.10.0`** なのは、#174 で periodic スクリプトの中身が変わる（配るときに `rake install` の流し直しが要る）ため。

| Issue | 内容 | 状態 |
| --- | --- | --- |
| #176 | バンプ | ✅ #178 |
| #175 | tootctl の標準出力を縮めてログへ残す（pooza/chubo2#261 で「`Keeping` の行が periodic 経由だと残らない」と分かった） | ✅ #179 |
| #174 | periodic が `bundle check` で落ちたとき、Kuma へ `down` を送ってから終わる（pooza/chubo2#240 の pdns ダンプ停止） | ✅ #181（⚠ **配るには `rake install` の流し直しが要る**） |
| #177 | ginseng-core を v1.24.0 → **v2.4.2**、ginseng-style を v1.1.12 → **v1.1.14** へ上げる | ✅ #180 |
| #139 | ginseng-* を Dependabot の version update から外す | ✅ #182 |

- 🔴 **1.10.0 は「配布物が変わる」リリース**（1.7.0 と同じ型）。配るときは **`bundle install`（#177）→ `rake install`（#174）** の両方が要る。⚠ **`rake install` を流し直すまで古いスクリプトが残る**（＝ `bundle check` で落ちても `down` を送らない）。chubo2 は `chuboctl --recipes=writersbase_tools` が両方を兼ねる
- ⚠⚠ **#174 の `down` は `bin/heartbeat_down.rb` が送る。bundler を通さない**（bundle が壊れているときに動く道具なので、`HeartbeatFallback` は stdlib だけ）。⚠ **設定の読み方は `Ginseng::Config#load` の写し**（置き場・拡張子・「ホスト名 > local > application」・shadow）で、本体とずれていないことは `HeartbeatFallbackTest` で見る。**ここに gem の require を足さないこと**
  - ⚠⚠ **push URL は引数に載せていない**（#121）。スクリプトに書くのはツール名と文言だけで、URL は `ruby` が設定から読む。**`curl <URL>` に書き換えないこと**
  - ⚠ **拾えるのは「`ruby` は動くが bundle が未充足」の止まり方だけ**（pooza/chubo2#240 の型）。**`ruby` 自体が起動しない止まり方（07-18 の `ruby33` 消失の型）は、従来どおり Kuma の interval 切れ待ち**
  - ⚠ Kuma の msg は固定の `bundle check failed`。`bundle check` の出力そのものは periodic / cron のメールに出る（従来どおり）
  - ⚠ 送れなくても終了コードは 1 のまま（`|| true`）。トークンを書いていないツールでは何も送らない
- ⚠ **#175 でログに `実行完了` の行が増えた**（`TootctlCommands` を使う `mastodon_maintenance` / `mastodon_media_cleanup` / `mastodon_statuses_remove`）。`output` に tootctl の標準出力が載る。⚠ **進捗バーの行（`Progress: |===|`）は落とし、先頭 800 ＋ 末尾 1200 文字に縮める**（FreeBSD の syslogd の 8,087 バイトに収める。失敗時の 200 ＋ 700 は Sentry の 1,024 文字に合わせた値で、そのまま使うと `removed N out of M statuses` が省略に落ちた）
- ⚠ `output` の先頭には Mastodon の `[dotenv] Loaded .env.production` の行が毎回載る（tootctl が標準出力へ出している）。害は無いので落としていない
- ⚠⚠ **#177 で Gem の版が動いたので、1.10.0 を配るときは `bundle install` が要る**（ginseng-core v2.4.2 と、その依存で新しく入る `resolv` 0.8.1）。⚠ `Gemfile.lock` は `bundle update --conservative` で上げたので、**動いたのは ginseng-* 2 本・rubocop 系・`resolv` だけ**（Dependabot の PR #172 が連れてきた json 3.0 / facets 4.0 は入れていない）。⚠ その後 **#183（`parallel` 2.3.0・`pg` 1.7.0）も入った**（2026-10-19）。#177 の実機確認より後に動いた版なので、リリース前の実機確認は #183 込みの `main` で回すこと
- ⏳ **ginseng-core は上流が v3.0.0（10-15）・v4.0.0（10-18）と 2 つ major を出した**（2026-10-19 の同期で検出）。⚠ **1.10.0 には入れない**（レビューと実機確認を v2.4.2 で済ませているため）。受け皿は **#185**（次のマイルストーン）
- ⚠ 2026-10-19 に**別のセッションが 1.10.0 のリリース前レビューの記録を足して、すぐ取り下げた**（`c801909` → `ea89e49`）。レビューは同日こちらで回し直した（下記）
- ⭕ **ginseng-core v2.0.0 〜 v2.4.2 の「利用側で変わること」は、どれも tools に届かない**（2026-10-11 にリリースノートと突き合わせた）
  - v2.0.0 / v2.4.1 / v2.4.2 のリダイレクト拒否は `Slack` / `LineService` と `guard_redirects!` を挿した HTTP の話。tools は `WritersBase::HTTP < Ginseng::HTTP` を素で使い、`guard_redirects!` も `host_validator` も呼んでいない
  - v2.2.0 / v2.3.0 は `Daemon`（tools は常駐しない）。v2.1.0 の `PublicHost` は使っていない
  - v2.4.0 の `CommandLine#exec(timeout:)` は**締切つきの呼び出しだけ**が変わる。tools は `timeout:` を 1 か所も渡していない（`Heartbeat` の `timeout` は HTTP のもの）
  - ⚠ **ログの見え方は変わる**（v2.4.1 / v2.4.2）: クエリの `signature` / `sig` / `hm` / `jwt` / `authorization` などの値が `[FILTERED]` になる。tools が叩く URL（Kuma の push・WordPress の更新 API・webhook）にこの名前のクエリは無い
  - ⚠ `WritersBase` の 8 クラスが上流のメソッドを上書きしていないこと（#85 の名前衝突の型）は、上げたあとの実物で確かめた（上書きは `TestCase#teardown` だけ）
- ⚠ **`mastodon_follow` / `misskey_emoji_sync` は対象外**（`TootctlCommands` を使っていない。後者は必要な行を自前で拾っている）

#### リリース前レビュー: 2026-10-19（1.10.0）

⚠ **v1.9.0 から `main`（`ea89e49`）までのコードの差分（`app` / `bin` / `config` / `Gemfile` / `Gemfile.lock` / `.github`）を単一セッションで全部読んだ。**230 行ほど・**10 コミット**（`--no-merges`）。**赤 0・黄 0・緑 3。**新しい破壊的操作は無く、既定値の変更も無い（`Heartbeat` の既定値を `HeartbeatFallback` の定数へ寄せただけで、値は同じ）。Dependabot の open アラートは 0 件。`rake lint` 0 件・`rake test` 158 件（失敗 0・omission 2）。

- ⭕ **`HeartbeatFallback` は stdlib だけ**で、push URL は引数にも出力にも載らない（失敗時は例外のクラス名か状態コードだけ）。2xx 以外は `ResponseError`（#181 で Codex の指摘を受けて足した）
- ⭕ `output_summary` は `command.masked` を通してから縮める。テスト時（`exec` しない）は `stdout` が `nil` で、`to_s` で受けている
- ⭕ **#183 の `pg` 1.7.0 は native 拡張**で、毎時の `postgresql_snapshot`（`PG::Connection`）が使う。下の実機確認でビルドと接続まで見た

**緑（起票せず・次に触るときの申し送り）**

- `output_summary` は成功のたびにログへ最大 2,000 文字を足す。`mastodon_maintenance` を daily で回す台ではログが太る（syslog の回転に任せている）
- `heartbeat_down.rb` は `ArgumentError`（ツール名なし）も `ハートビート送信失敗 (ArgumentError)` と出す。呼ぶのは生成したスクリプトだけなので実害は無い
- ⚠ **#174 の `down` は pooza/chubo2#277 の型（`bundle check` は通るのに native 拡張が読めない）を拾わない**（「反映後に見えた失敗」）。拾うなら `bin/wb.rb` の `require 'writers_base'` の失敗（`LoadError`）からも fallback を呼ぶ形になるが、**起票はしない** —— Kuma の interval 切れで拾えていて、hourly なら 2 時間

#### 実機確認: 2026-10-19（1.10.0・dev24 / dev27）

形は #177 と同じ（`main` ＝ `ea89e49` を `/var/tmp` へ別 clone・**`BUNDLE_PATH` で gem を別の置き場へ**・cron 相当の `sudo env -i ... LANG=C.UTF-8`・終わったら消す。両台とも `v1.9.0` のまま）。⚠ #177 の実機確認より後に入った **#183（`pg` 1.7.0）を通すのが主目的**。

| 見たこと | 台 | 結果 |
| --- | --- | --- |
| `bundle install` → `bundle check` | dev24（FreeBSD 15.1・ruby 3.4.9）/ dev27（Ubuntu・3.3.8） | ✅ 両台とも通る。`pg` 1.7.0（libpq 18.6）・`mysql2` 0.5.7 が読める |
| `pg` 1.7.0 で PostgreSQL へ接続 | 両台 | ✅ `postgres` ユーザーで unix socket から `select version()`（18.6） |
| `bin/wb reboot_required` | 両台 | ✅ exit 0・**Kuma へ `up` が 200**（`url:` は `[FILTERED]`） |
| `mastodon_maintenance`（clone の `config/<ホスト名>.yaml` で `commands` を `version` へ） | dev24 | ✅ `{success: ["version"]}`・`実行完了` の行の `output` に `4.7.3` |

- ⚠ **`postgresql_snapshot` そのものは回していない**（専用の ZFS データセットが要る）。`PG::Connection` の経路は上の接続で代えた

#### 実機確認: 2026-10-11（#175・dev24）

1.9.0 と同じ形（チェックアウトに触れず `/var/tmp` へ別 clone・cron 相当の `sudo env -i`・終わったら消す。dev24 は `v1.9.0` のまま）。

| 道具 | 回し方 | 結果 |
| --- | --- | --- |
| `mastodon_statuses_remove` | `ruby` で `env/DB_PORT: 5432` と `--keep-tags=tag,美食丼` を与えて `exec` | ✅ `/var/log/writersbase-tools.log` に **`Keeping statuses tagged with: tag, 美食丼`** と **`removed 0 out of 0 statuses`** が残る。1 行 1,172 バイト |
| `mastodon_maintenance` | `commands` を `version` へ差し替え | ✅ `output` に `4.7.3` |

- ⚠ **実際に消す件数が多い回（進捗バーが長い・`media remove` の出力）は見ていない。**dev24 にリモート投稿が無いため。縮め方は単体テストでだけ見ている

#### 実機確認: 2026-10-11（#177・dev24 / dev27）

`/var/tmp` の別 clone に **`BUNDLE_PATH` で gem を別に入れて**（root の gem の置き場には触れない）、cron 相当の `sudo env -i` から回し、終わったら消した。両台とも `bundle install` → `bundle check` が通る。

| 道具 | 台 | 結果 |
| --- | --- | --- |
| `reboot_required` | dev24（FreeBSD 15.1）/ dev27（Ubuntu） | ✅ exit 0・**Kuma へ `up` が 200**（`url:` は `[FILTERED]`） |
| `mastodon_maintenance`（`commands` を `version` へ差し替え） | dev24 | ✅ `sudo -u mastodon` ＋ `bash -lc` の経路が通り、`output` に `4.7.3` |

- ⚠ **ダンプ・スナップショット・rclone の経路は回していない。**`CommandLine` と `HTTP` を通る代表として上の 2 本を選んだ。リリース前の実機確認で改めて見る

#### 実機確認: 2026-10-11（#174・dev24 / dev27）

`/var/tmp` の別 clone で、**生成された periodic スクリプトをそのまま**（`cd` の行だけ差し替え）cron 相当の `sudo env -i` から回した。bundle は `BUNDLE_PATH` を空の置き場へ向けて壊した。⚠⚠ **Kuma の実モニタは鳴らしていない** —— clone の `config/<ホスト名>.yaml` で `heartbeat.base` だけを手元（`127.0.0.1`）の受け口へ向け、**トークンは実機の `local.yaml` のまま**読ませた（ホスト名の yaml は local より強い）。

| 見たこと | 台 | 結果 |
| --- | --- | --- |
| `bundle check` で落ちる → `down` が届く | dev24（system ruby 3.4.9）/ dev27（3.3.8） | ✅ 受け口に `GET /api/push/<トークン>?status=down&msg=bundle+check+failed`。スクリプトは **exit 1 のまま**・stderr の文言も従来どおり |
| トークンの無いツール | 両台 | ✅ 何も送らず exit 0 |
| system ruby から Kuma への HTTPS | 両台 | ✅ 無効なトークンで叩いて 404 が返る（TLS まで通る） |

- ⚠ **pooza/chubo2#240 の壊れ方そのもの（OS の更新で root の gem の native 拡張が外れる）は再現していない。**「`bundle check` が非ゼロ」という入口が同じ、というところまで。⚠ あの状態でも stdlib の `yaml`（psych）と `net/http`（openssl）は Ruby 本体と一緒に入れ替わるので動くはずだが、**実測はしていない**。次に 14.5 の台を上げるときに見られる
- ⚠ **実際の Kuma のモニタが `down` になるところは見ていない**（上の受け口まで）。送る形は `Heartbeat#down` と同じ `status` / `msg`

### v1.9.0（2026-10-02 タグ）—— ✅ **2026-10-02 に chubo2 管理の 11 台へ配った**

**当時の最新タグ**（`0c03924`／公開 2026-10-02）。マイルストーン `1.9.0`（重み 7）。⚠ **2 件とも chubo2 からの依頼**。✅ **2026-10-02 に chubo2 が 11 台へ配った**（本番 7 台と dev24〜27・11 台とも `bundle check` 通過・**pooza/chubo2#264 はクローズ**・記録は chubo2 `docs/infra-history.md`）。⚠ **writersBASE 側のノードは別経路**（tsunagal/writersbase-env#137 / #177・どちらも open）。⚠ **版を上げるだけなら** `bundle install` / `rake install` の流し直しは不要（Gem の版も periodic スクリプトの中身も変わらない）。⚠⚠ **ただし periodic に道具を足したら `rake install` が要る**（`Installer` は導入時の一覧からスクリプトを作るので、node yaml に書いただけでは走らない・#170 で Codex が指摘。chubo2 は `chuboctl --recipes=writersbase_tools` がこれを兼ねる）

- ✅ **`stale_days: 14`** は chubo2 が platform yaml（FreeBSD / Ubuntu）に置いて配った（chubo2#260・monit / `reboot-sweep` と同じ 14 日に揃った）。⚠ **「起動後に入った最も古いパッケージ」から待ち始めを取る経路は、まだ実データで通っていない**（配った時点で再起動待ちの台が無かった）。突き合わせは chubo2#260 に残っている（open）
- ✅ **`mastodon_statuses_remove`** は zugoga（10-02）・shallu・gomander（10-05）の weekly に載った（**chubo2#261 は 2026-10-04 にクローズ**）。手で 1 回回して exit 0・3〜4 分
- ⚠⚠ **periodic 経由だと `Keeping statuses tagged with: ...` の行はどこにも残らない**（道具が tootctl の標準出力をログへ出していない・chubo2#261 で実測）。chubo2 は「守るタグ付きの 90 日超リモート投稿の件数が減っていないこと」で確かめた。✅ **1.10.0（#175）でログの `実行完了` の行に残るようにした**（⚠ 配るまでは v1.9.0 のまま ＝ 残らない）

| Issue | 内容 | 状態 |
| --- | --- | --- |
| #164 | バンプ | ✅ #165 |
| #160 | `reboot_required` を稼働日数ではなく「再起動待ちになってからの日数」で判定する（chubo2#260・しきい値 14 日で使うため） | ✅ #166 |
| #162 | `mastodon_statuses_remove` を足し、tootctl へ渡す環境変数（`DB_PORT`）を設定で持てるようにする（chubo2#261） | ✅ #167 |

- ⚠⚠ **#160 の待ち始めは chubo-core の monit・chubo2 の `reboot-sweep.rb` と同じ測り方**（Debian 系は `.pkgs` の dpkg の `.list` の mtime のうち起動後で最も古いもの・FreeBSD は `/boot/kernel/kernel` の mtime）。取れなければ稼働日数に戻す。⚠ `msg` は `稼働N日` → `待ちN日` に変わる。既定の `stale_days: 42` は変えない（利用側が 14 を入れる）
- ⚠⚠ **#162 の `env` は `sudo -u <user> env K=V ...` の引数に載り、`ps` から読める。**資格情報を置かないこと。`RAILS_ENV` は `/mastodon/rails_env` が勝つ。口は `MastodonTootctl` 全体にあるが既定は無し
- ⚠ **`--keep-tags` はカンマ区切りの 1 引数**（`--keep-tags=a,b`）。pooza/mastodon の tootctl は `type: :string` で受けて本体が `split(',')` する。⚠ Codex は「Thor の配列オプションなので分割されない」と P1 を付けたが**誤り**（#167 で根拠を返して指摘なし扱い）。差分しか見ないので、再レビューしても同じことを言う
- ⚠ `mastodon_statuses_remove` は**実際に投稿を消す**ので、実機確認は chubo2#261 の段取りと合わせる

#### リリース前レビュー: 2026-10-02（1.9.0）

⚠ **`main`（`d0befe4`）の `app/lib` 配下 35 ファイルと `bin/` を単一セッションで全部読んだ。**v1.8.0 から **6 コミット**（`--no-merges`・うち docs / CI / バンプが 4）。**赤 0・黄 0・緑 4。**新しい破壊的操作は `mastodon_statuses_remove`（`statuses remove --days 90`）だけで、**node yaml の weekly に名前を書くまで走らない**。既定値の変更は無い（`reboot_required` の `stale_days: 42` は据え置き）。Dependabot の open アラートは 0 件。

- ⭕ **`reboot_required` は読むだけ**（`.pkgs`・dpkg の `.list`・カーネルの mtime）。読めないときは例外で `bin/wb` の集約点へ出る（`Dir.children` の `ENOENT` など）。⚠ 待ち始めが取れないときは稼働日数（上限）へ倒れるので、**黙って鳴らなくなる向きには倒れない**
- ⭕ **`tootctl_env` は名前を検査し**（`[A-Za-z_][A-Za-z0-9_]*`）、値は `sudo_command` が `shellescape` する。`RAILS_ENV` は `/mastodon/rails_env` が勝つ。⚠ 口は `MastodonTootctl` の 5 道具すべてにあるが、既定は無しなので挙動は変わらない
- ⭕ `statuses remove` が消すのは**リモートの投稿だけ**（tootctl の `NOT local`）。`--keep-tags` の指定が無くても `DEFAULT_TAG` は守られる（pooza/mastodon#977）

**緑（起票せず・次に触るときの申し送り）**

- `MastodonStatusesRemoveToolTest#teardown` が `TestCase#teardown`（`config.reload`）を `super` せずに上書きし、足したキーを手で消している。次に触るときは `super` に寄せる
- `tootctl_env` は値を `to_s` するだけなので、**スカラー前提**（配列やハッシュを書くと崩れた文字列が渡る）
- ⚠ **初回の大掃除が着地していない機体の weekly に載せると、数時間走る**（千万件単位）。載せる順は chubo2#261 が「着地した機体から」と承知している
- 持ち越し 2 件（`writers_base.rb` の `mask_urls_in` のコメント・`DumpRotation#delete_old_files` の `Logger#warn` のコメント）は今回も触っていない

#### 実機確認: 2026-10-02（1.9.0・dev24 / dev27）

⚠ **今回はステージングで確かめた**（dev24 ＝ FreeBSD 15・美食丼ステージング・pgbouncer あり／dev27 ＝ Ubuntu の LXC）。1.8.0 と同じく⚠⚠ **チェックアウトには触れず**、`main`（`5dea380`）を `/var/tmp` へ別に clone し、cron 相当（`sudo env -i ... LANG=C.UTF-8`）から回して、終わったら消した（両台とも `v1.8.0` のまま）。⚠ Gem の版は v1.8.0 から動いていないので、root の gem の置き場のまま `bundle check` が通った。

| 道具 | Issue | 台 | 回し方 | 結果 |
| --- | --- | --- | --- | --- |
| `reboot_required` | #160 | dev24 / dev27 | `bin/wb` | ✅ exit 0（両台とも再起動待ちではない） |
| `reboot_required` | #160 | dev24 | `ruby` で待ち状態を差し替え | ✅ カーネルの mtime（08-31）が起動（09-29）より前なので**起動時刻に揃い**、待ち 2 日。`stale_days` 14 で `up / OK 要再起動(…/待ち2日)`、0 で `down` |
| `reboot_required` | #160 | dev27 | `ruby` で `.pkgs` を差し替え（`libc6` / `linux-base` / `base-files`） | ✅ `libc6:amd64.list` を拾い、どれも起動前なので `nil` → 稼働日数（3 日）へ戻る |
| `mastodon_statuses_remove` | #162 | dev24 | `ruby` で `env/DB_PORT: 5432` と `--keep-tags` を与えて `body` | ✅ exit 0・`failure` 空・**0 件中 0 件**（dev24 にリモート投稿は無い）。`ANALYZE` と会話の掃除まで走った |
| `mastodon_statuses_remove` | #162 | dev24 | 同じ経路で `rails runner` | ✅ **`inet_server_port()` が 5432**（`.env.production` は `DB_PORT=6432` ＝ pgbouncer）。⚠ 渡した環境変数が dotenv に上書きされないことの実測 |
| `mastodon_statuses_remove` | #162 | dev24 | `--keep-tags=tag,美食丼` | ✅ tootctl が `Keeping statuses tagged with: tag, 美食丼` と出した（**日本語のタグ名が 2 段のシェルを通って届く**） |

- ⚠ **最初は `--keep-tags=precure_fun,宮本佳那子` で回して `Keeping` の行が出なかった。**dev24 にその Tag 行が無く、`DEFAULT_TAG` も空のため（#977 の仕様どおり、無い名前は黙って無視される）。⚠⚠ **タグの綴りを間違えても tootctl は何も言わない**ので、node yaml に入れた直後は `Keeping` の行を見ること（⚠ **v1.9.0 では手で回したときだけ見える**。1.10.0 からは `/var/log/writersbase-tools.log` の `実行完了` の行に残る ＝ #175）
- ⚠ **「起動後に入ったパッケージのうち最も古いもの」を選ぶ経路は、実データでは通せていない**（staging 2 台とも起動後の更新が 0 件）。単体テストでだけ見ている。配ったあと、再起動待ちの台で `待ちN日` を chubo2 の `reboot-sweep` と突き合わせる
- ⚠ **`DB_PORT` を付けない失敗側は回していない。**この版の tootctl は一時テーブルではなく**実テーブル `statuses_to_be_deleted`** を作って最後に消すので、途中で落とすと残りうる
- ⚠ **実際に投稿が消える経路**は tools の変更の外（tootctl 側）で、#977 のときに dev24 で確かめてある（pooza/mastodon#978）

### v1.8.0（2026-09-26 タグ）—— ✅ **2026-09-29 に chubo2 管理の 11 台へ配った**

**当時の最新タグ**（`7e9bd8a`／公開 2026-09-26）。マイルストーン `1.8.0` の 5 件（重み 7）。✅ **2026-09-29 に chubo2 が 11 台へ配った**（本番 7 台＝ shallu / zugoga / gomander / vulcan / deas / pirazal / pirazis と dev24〜27・pooza/chubo2#258 はクローズ・記録は chubo2 `1116991`）。⚠ vulcan は 09-26〜28 に v1.6.0 → v1.7.1 を経ている（chubo2 `d38b3ba`）。⚠ **writersBASE 側のノードは別経路**（tsunagal/writersbase-env#137 / #177）。⚠ `bundle install` / `rake install` の流し直しは不要（zugoga の本番の gem の置き場で、v1.8.0 の lock に対して `bundle check` が通るのを確認した）。⚠ FreeBSD では再起動待ちが稼働 42 日を超えると、monit と `reboot_required` の 2 本のモニタが同時に `down` になる（⚠ **chubo-core 側は 2026-09-29 に「待ち始めから 14 日」へ変えた**＝ `fddff73`・chubo2#260。⚠⚠ **tools はまだ稼働日数で判定しているので、14 日では使えない** —— 追随は **#160**）

| Issue | 内容 | 状態 |
| --- | --- | --- |
| #149 | バンプ | ✅ #151 |
| #150 | `Gemfile.lock` に `amd64-freebsd-15` を足す（FreeBSD 15 のノードでチェックアウトが汚れる） | ✅ #152（PLATFORMS の 1 行だけ・gem の版は動かしていない） |
| #144 | `misskey_emoji_sync` が下書きを拾えなかったとき、告知が出ないまま成功で終わる（1.7.1 のレビューの 🟡） | ✅ #153（下書きも `Nothing to announce.` も無ければ `failure`・`announced` は投稿できた件数） |
| #157 | ➡️ **#144 から切り出した後続（1.14.0 で対応）**（tootctl が非ゼロ終了でも、出ている下書きは送ってから失敗として報告する） | ⏳ **pooza/mastodon#975 の仕様待ち**。⚠⚠ **#975 を zugoga へ入れる前に配ること**（逆順だとコピーに成功したぶんの告知が消える）。1.8.0 には入れない |
| #141 | `reboot_required` の heartbeat を 3 段にする（chubo2 からの依頼・しきい値 42 日） | ✅ #154 |
| #138 | WordPress の自動更新が当たっていないノードを検出する道具 | ✅ #155（`wordpress_outdated`） |

- ⚠⚠ **#141 で「失敗ではないが要対応」を heartbeat へ伝える口（`Tool#alert` / `#status_message`）を足した。**`alert` が文字列を返すと `bin/wb` が `down` を送るが、**Sentry へは送らず終了コードも 0**。失敗の経路に混ぜると本物の失敗が埋もれるため。使っているのは `reboot_required` と `wordpress_outdated`
- ⚠ **再起動待ちの日数は稼働日数で近似した**（Issue の提案した `/var/run/reboot-required` の mtime ではない）。あちらは更新のたびに `touch` し直されるので、**溜めているノードほど鳴らない**。chubo-core の monit と同じ近似・同じしきい値 ⚠⚠ **1.9.0 で「待ち始めからの日数」へ変えた**（#160・下記）
- ⚠ `wordpress_outdated` は**効くのが dev1 だけ**。✅ writersBASE 側にも **2026-09-29 に自前の Kuma（`uptime.writersbase.net`）の push モニタができた**（writersbase-env#137 / #182・`tools.heartbeat.base` で向け直す）。どの道具にモニタを付けるかは writersbase-env 側の判断

#### リリース前レビュー: 2026-09-26（1.8.0）

⚠ **`main`（`6a37a8b`）の `app/lib` 配下 34 ファイルと `bin/` を単一セッションで全部読んだ。**v1.7.1 から **7 コミット**（`--no-merges`）。**赤 0・黄 0・緑 4。**新しい破壊的操作は無く、既定値の追加は `reboot_required` の `stale_days: 42` と、`wordpress_outdated` の `dirs: []`（空なら何もしない）・`api`（WordPress の更新 API。⚠ 素の `config[...]` で読むので、node yaml で消すと例外）だけ。

- ⭕ **`alert` の経路は失敗の経路と交わらない。**`bin/wb` は `failed?` を先に見て raise するので、失敗した回に `alert` が `up` / `down` を上書きすることはない。`alert` を持たない道具は `Tool#alert` の `nil` で従来どおり `up / OK`
- ⭕ 新しく外部コマンドを叩くのは `sysctl -n kern.boottime` だけで、`Tool#execute` を通っている（非ゼロなら例外）。`/proc/uptime` が読めなければ `File.read` が例外。どちらも「稼働 0 日」へ倒れない
- ⭕ `wordpress_outdated` の HTTP は更新 API だけで、資格情報を持たない。ログの `url:` に載るのは導入版（`?version=`）だけ

**緑（起票せず・次に触るときの申し送り）**

- ⚠ **FreeBSD では、42 日を超えると monit と `reboot_required` の 2 本のモニタが同時に down になる**（chubo-core の `kuma-push.erb` がノードの総合状態に同じ判定を混ぜている）。依頼元（chubo2#141）は承知のうえだが、**配る側への申し送り**として chubo2 の反映 Issue に書く
- `wordpress_outdated` は**開発版（`7.2-alpha` など）を入れたノードで例外になる**（API にそのブランチが無い）。本番で開発版は使わないので送る
- `bin/wb` の `alert` の分岐はスクリプトなのでテストが無い（下の実機確認で通した）
- 持ち越し 2 件（`writers_base.rb` の `mask_urls_in` のコメント・`DumpRotation#delete_old_files` の `Logger#warn` のコメント）は今回も触っていない

#### 実機確認: 2026-09-26（1.8.0・zugoga）

1.7.1 と同じく、⚠⚠ **本番のチェックアウトには触れず**、`main`（`6a37a8b`）を `/var/tmp` へ別に clone して cron 相当（`sudo env -i ... LANG=C.UTF-8`）から回し、終わったら消した（本番は `v1.7.1` のまま）。設定は同じ `/usr/local/etc/writersbase-tools/local.yaml`。

| 道具 | Issue | 回し方 | 結果 |
| --- | --- | --- | --- |
| `reboot_required` | #141 | `bin/wb` | ✅ exit 0・**Kuma へ `up` が 200**（`url:` は `[FILTERED]`）。zugoga は再起動待ちではない（14.5-RELEASE 同士） |
| `reboot_required` | #141 | `ruby -e` で `boot_time` / 差し替えた待ち状態 | ✅ 稼働日数が `kern.boottime`（09-12 起動 → 14 日）と一致。`usec` の大きい値を与えても `sec` を読む。待ち＋120 日で `alert` が `要再起動(14.5-RELEASE→14.5-RELEASE-p1/稼働120日)`（⚠ Kuma へは送っていない） |
| `wordpress_outdated` | #138 | `ruby -e`（仮の 7.0.3） | ✅ FreeBSD から実際の API を引き、`導入 7.0.3 / 最新 7.0.6`・`failed?` は偽 |
| `wordpress_outdated` | #138 | `bin/wb`（`dirs` 空） | ✅ 何もせず exit 0 |
| `misskey_emoji_sync` | #144 | 先に tootctl の dry-run で 0 件を確かめてから `bin/wb` | ✅ `Nothing to announce.` を拾って `failure` は空・**`announced: 0`**（1.7.1 では `true` と出ていた）・Kuma へ 200 |

- ⚠ **再起動待ちで実際に `down` を送る経路は、本番では回していない**（Kuma の実モニタが鳴るため）。判定までは上の差し替えで、送信の形は `Heartbeat#down` の既存の経路（#91 で実績あり）
- ⚠ `misskey_emoji_sync` の**下書きを取りこぼしたときの `failure`** は、いまの tootctl が必ず正しい書式を出すので実機では起きない（テストでだけ見ている）

### v1.7.1（2026-09-25 タグ）—— 2026-09-29 に v1.8.0 へ置き換わった

**当時の最新タグ**（`253852c`／公開 2026-09-25・`/package/version` は #131 でバンプ済み）。マイルストーン `1.7.1` の 6 件。⚠ 配るときは `bundle install` が要る（ginseng-core v1.24.0）が、periodic スクリプトの中身は 1.7.0 から変わらないので **`rake install` の流し直しは不要**。⚠ `access_log_compress` の対象が `access_YYYYMMDD.log` に絞られるので、**別の名前でローテートしているノードは `patterns` を上書きすること**（chubo2 の実測では 2026-09-26 時点の 8 台すべてが既定の形）

✅ **2026-09-26 に chubo2 側が配った**（受け皿 pooza/chubo2#254・記録は chubo2 `docs/infra-history.md`）。

| ノード | 版 | 備考 |
| --- | --- | --- |
| shallu / zugoga / gomander | ✅ v1.7.1 | v1.7.0 から。直後の hourly が成功し Kuma への push も 200（`0c54d3e`） |
| dev24〜27 | ✅ v1.7.1 | 1.7.0 を飛ばした。dev27 の「宣言と実機のずれ」も解消（`b76211c`） |
| deas | ✅ v1.7.1 | ⚠ **v1.5.0・chubo2 の管理外で 07-18 から全停止していた**（`ruby33-gems` の取り残しで `bundle` が起動しない）。chubo2#255 で管理に載せた |
| pirazal / pirazis | ✅ v1.7.1 | ⚠ **v1.2.3・管理外で pdns のダンプが 07-18 から止まっていた**（原因は deas と同じ）。chubo2#256 |
| vulcan | ✅ v1.7.1（09-28） | v1.6.0 から。chubo2#193（rclone を自前の client_id へ）の速度判定（77 分 → 1 分半）を済ませてから（`d38b3ba`）。⚠ 翌 09-29 に他のノードと一緒に v1.8.0 へ |

- ⚠⚠ **管理外のノードは 2 か月止まっていても誰も気づかなかった**（deas / pirazal / pirazis）。道具は 1 行も走っていないので、Sentry にも何も出ない。**止まっていることは道具の側からは見えない** —— 拾えるのは「成功したときだけ叩く」Kuma の push（#91 / chubo2#248）だけで、この 3 台にも今回モニタが付いた
- ⚠ dev24〜26（FreeBSD 15）では `bundle install` が `Gemfile.lock` に `amd64-freebsd-15` の 1 行を足していて、chubo2 側は捨ててから進めた。⚠ `Gemfile.lock` の `PLATFORMS` には **`amd64-freebsd-14` しか無い**ので、FreeBSD 15 のノードでは毎回同じ差分が出うる

| Issue | 内容 | 状態 |
| --- | --- | --- |
| #119 | 失敗したときだけログが残らない | ✅ `Tool#abbreviate`（先頭 200 ＋ 末尾 700 文字）。⚠ **配るまで効かない** |
| #127 | `misskey_emoji_sync` の webhook URL が `ps` から読める | ✅ #137（tootctl には `--announce` だけ渡し、告知は道具から POST する。⚠ 投稿の失敗は `failure` へ。**ログで伏せられない URL（パスが `mask_url_paths` に当たらないもの）は同期の前に設定エラー**）。✅ **実機確認は 2026-09-25 に zugoga で**（下記。⚠ 実際の投稿までは未確認） |
| #122 | 未対応プラットフォームで黙って倒れる 2 か所 | ✅ `Environment.platform_family` へ寄せて例外にした（`Installer` も同じ判定を使う） |
| #123 | `access_log_compress` の既定が生ログに当たりうる | ✅ 既定を `access_YYYYMMDD.log` に絞り（`patterns`）、失敗を 1 件ずつログへ出す |
| #124 | 同じ処理が 2 か所に写経されている | ✅ concern へ寄せた（`TootctlCommands` / `DumpRotation` / `SnapshotRotation`）。⚠ **ツール名は変えていない**（node yaml と periodic が名前で呼ぶため）。寄せた先が使われていることを `ToolConcernsTest` で見る |
| #82 | `CommandLine#log_exec` の上書きを本体へ寄せる | ✅ **ginseng-core を v1.24.0 へ上げて上書きを外した**（下記） |

- ✅ **#82 の上流が出た。**pooza/ginseng-core#645 は **2026-09-20 にマージ**され、**v1.24.0** に `CommandLine` の secrets（#642）として入っている。✅ **#82 で `Gemfile` を `tag: 'v1.24.0'` へ上げ、`WritersBase::CommandLine` から `secrets` / `masked` / `log_exec` / `FILTERED` の上書きを外した**（呼び出し側の `secrets=` は変えていない）。⚠⚠ **配るまでは本番に届かない**（git 参照・#70 と同じ経路）
  - ✅ **v1.25.0 〜 v2.4.2 は先送りにしてきたが、1.10.0（#177）でまとめて v2.4.2 へ上げた**（下の 1.10.0 の節）
  - ⚠ v1.24.0 は **`Daemon` まわりの security 修正**（pid ファイルの symlink / ハードリンク）も含むが、**tools は常駐しないので影響しない**。⚠ `masked_env`（#646）は**当初「dump 系の `MYSQL_PWD` / `PGPASSWORD` に効きうる」と見ていたが、効かない**。`masked_env` は **`secrets` が空なら `@env` をそのまま返し**、⚠ **tools で `secrets:` を渡している道具はいま 0 本**（唯一だった `misskey_emoji_sync` も #127 で `--webhook` を引数から外した。口は `Tool#execute` / `tootctl_command` に残してある）。⚠ パスワードはもともと `/logger/mask_fields` がキー名で落としている
- ✅ **ginseng-style も 1.10.0（#177）で v1.1.14 へ上げた**（v1.1.12 から 2 版。gem として効く中身は rubocop 1.91.0 と rubocop-minitest 0.41.0 への追随だけで、**新しく掛かった指摘は 0 件**）。⚠⚠ **上げるときは `Gemfile` と CI の composite action の SHA を同時に**書き換える

#### リリース前レビュー: 2026-09-25（1.7.1）

⚠ **`main`（`2f8eb5a`）の `app/lib` 配下 33 ファイルと `bin/` を単一セッションで全部読んだ。**v1.7.0（`cba2604`）から **18 コミット**（`--no-merges`）。**赤 0・黄 1・緑 3。**⚠ 1.7.1 は**直す側のリリース**（1.7.0 のレビューで送った #119 / #122 / #123 / #124 と #127）で、新しい破壊的操作・設定の既定値の変更は `access_log_compress` の `patterns`（絞る方向）だけ。

| | Issue | 観点 |
| --- | --- | --- |
| 🟡 黄 | [#144](https://github.com/tsunagal/writersbase-tools/issues/144) `misskey_emoji_sync` が下書きを拾えなかったとき、告知が出ないまま成功で終わる | エラー処理・観測性 |

- **#144** … tootctl（`origin/delmulin`）は `Nothing to announce.` か下書きの**どちらかを必ず出す**が、道具は「0 件」を区別しない。⚠ **いまの書式とは一致している**（`DRAFT_PATTERN` を tootctl の `say_drafts` と突き合わせた）ので止めない。⚠ `--announce` を知らない tootctl は Thor が落とすので、黙るのは**書式だけがずれた**場合
- ⭕ **#124 の concern は挙動を変えていない。**`SnapshotRotation#exec` の「設定エラーも `failure` に積んで返す」は v1.7.0 の `PostgresqlSnapshotTool#exec` と同じ。include 側が `dump_args` / `dump_env` / `create_snapshot` を書き忘れても、**引数付きなので `Tool#method_missing` に吸われず `NoMethodError` で落ちる**（fail loud）
- ⭕ **#127 の投稿経路**は `webhook_masked?` で「ログの `url:` が伏せられる URL」を保証してから tootctl を走らせ、失敗の文面は HTTP コードか例外クラスだけ。`mask_url` / `mask_urls_in` / `CommandLine#masked` は **v1.24.0 で public**（実物で確認）

**緑（起票せず・次に触るときの申し送り）**

- `writers_base.rb` の `scrub_sentry_event` の上にあるコメントが「**いまの Gemfile.lock の ginseng-core には `mask_urls_in` がまだ無い**」のまま。⚠ **v1.24.0 には public で入っている**ので、`respond_to?` の分岐と `/sentry/scrub_patterns` 側の URL の重ね掛けは、次に触るときに整理してよい
- `DumpRotation#delete_old_files` のコメント「`WritersBase::Logger#warn` は error へ転送される」は **#85 で撤去済みの挙動**（#124 で写経元からそのまま運んだ）
- **`bundle update` は取り込まない。**Dependabot の open アラートは 0 件で、丸ごと上げると **sentry-ruby 7.0.0（#93 で保留）と json 3.0（メジャー）**が入る。残りは activesupport 8.1.4・regexp_parser・unicode-* の小版だけ（rubocop 1.91.0 は ginseng-style のピン＝ #139 に従う）

#### 実機確認: 2026-09-25（1.7.1・zugoga）

⚠⚠ **本番のチェックアウト（`/home/mastodon/repos/writersbase-tools`）には触れていない。**`git pull` した瞬間に periodic がその版で走るため、`main`（`c1690c1`）を **`/var/tmp` へ別に clone**し（`bundle config set --local path vendor/bundle`）、cron 相当（`sudo env -i ... LANG=C.UTF-8`）から単発で回して、終わったら消した。設定は同じ `/usr/local/etc/writersbase-tools/local.yaml` を読む。

| 道具 | Issue | 回し方 | 結果 |
| --- | --- | --- | --- |
| `reboot_required` | #122 | `bin/wb` | ✅ exit 0（`14.5-RELEASE` 同士） |
| `postgresql_snapshot` | #124 | `bin/wb`（本物の `zroot/pg/data`） | ✅ 1 枚作成・exit 0（余分な 1 枚は毎時の掃除が消す） |
| `postgresql_dump` | #124 | ⚠ **`databases` を `postgres`・`dest/dir` を `/var/tmp` へ差し替え** | ✅ `zstd -t` 通過・0640 root:wheel・`command:` 行は `"env":{}` |
| `mastodon_maintenance` | #124 | ⚠ **`commands` を `version` へ差し替え** | ✅ `TootctlCommands` → `bash -lc` の経路が通る |
| `misskey_emoji_sync` | #127 | `bin/wb`（本物の webhook） | ✅ **実機の webhook が `webhook_masked?` を通る**（設定エラーにならない）。引数は v1.7.0 の `--webhook [FILTERED]` → **`--announce` だけ**になった |
| `access_log_compress` | #123 | `bin/wb` | ✅ 1 日未満の `access_*.log` 2 本を正しく見送り、生きている `error/error.log` に触れない |

- ⚠ **`postgresql_dump` を本物のまま回さなかった理由。**当日のダンプ（4.2 GB）と**同じ名前**に書くので、⚠⚠ **失敗すると `dump` の `rescue` が当日の正常なダンプを消す**（`FileUtils.rm_f(path)`）。日次の 1 回だけなら起きない形だが、手で 2 回目を回すときは宛先を変えること
- ⚠ **モロヘイヤへの実際の投稿までは確かめられていない。**dry-run で取り込み待ちの絵文字が 0 件（`Nothing to announce.`）だったため。⚠ 最初に絵文字が届いた日に初めて Ruby 側の POST が本番で走る。失敗すれば `failure` として Sentry / Kuma に出る（#137）
- ⚠ **`announced: true` が何も投稿していない回にも出た**（`webhook.present?` をそのまま載せている）。**#144 に追記**（✅ 1.8.0 で「投稿できた件数」に変えた）
- ⚠ 直下の `/var/log/nginx/error.log.zst` は、**旧既定の `*.log` が生きた `error.log` を圧縮した跡**と見られる（#123 が塞いだ形の実例）

### v1.7.0（2026-09-20 タグ）

**当時の最新タグ**（`cba2604`／公開 2026-09-20）。マイルストーン `1.7.0` の 7 件。
✅ **shallu / zugoga / gomander は 2026-09-25 に v1.7.0 へ上がり**（chubo2#246・`a5ffba3`）、
**翌 09-26 に v1.7.1 へ進んだ**（上記）。⚠ dev24〜27・deas・pirazal / pirazis は 1.7.0 を飛ばして 1.7.1 へ入った。

⚠ 当時、dev27 は実機確認のため手で `cba2604` へ上げてあり、宣言と実機がずれていた（✅ 09-26 の v1.7.1 で解消）。

🔴 **1.7.0 は「配布物と設定が変わる」リリース。**配るときは下の 3 つを外さないこと。

1. ⚠⚠ **`rake install` を流し直す**（#68 で periodic スクリプトの中身が変わる）。
   流し直すまで**古いスクリプトが残り、従来どおり `bundle install` し続ける**
2. ⚠ **先に `bundle install` を済ませる。**新しいスクリプトは `bundle check` で落ちる
   （⭕ **設計どおりの挙動**。dev27 で実際に踏んで確認した）
3. ⚠⚠ **`google_drive_backup` の `path` が必須になった**（#120・破壊的変更）。
   ✅ 配る前に 8 台すべてに `path` があることを実測済みなので、**1 台も落ちない**

| Issue | 内容 | 状態 |
| --- | --- | --- |
| #105 | 設定の置き場が実態とずれている | ✅ #110 |
| #68 | periodic が毎回 root で `bundle install` | ✅ #111 |
| #104 | 「無ければ既定」風の書き方が機能していない | ✅ #112（`Config#lookup`） |
| #91 | 失敗に気づける通知経路が無い | ✅ #113（⚠ **受け皿は pooza/chubo2#248**） |
| #101 | `mysql_dump` が MyISAM の混在を検出しない | ✅ **道具は直さない**（tsunagal/writersbase-env#171 へ依頼） |
| #82 | `CommandLine#log_exec` の上書きを本体へ寄せる | ➡️ **1.7.1 へ送った**（⚠ 1.7.0 出荷時点では上流 pooza/ginseng-core#645 が open。✅ **2026-09-20 にマージ・v1.24.0**＝ 1.7.1 の節） |
| #120 | `google_drive_backup` の `path` 既定が共有の宛先を指す | ✅ #126（⚠ **破壊的変更**） |
| #121 | 資格情報がコマンドラインに載る | ✅ #128（⚠ `--webhook` は **#127** へ送り、1.7.1 で解消） |

#### リリース前レビュー: 2026-09-20（1.7.0）

⚠ **`main`（`a0ae750`）の `app/lib` 配下を単一セッションで全部読んだ。**v1.6.1（`8737a1c`）から **21 コミット**（`git rev-list --count --no-merges 8737a1c..a0ae750`。⚠ マージを含めると 35・first-parent なら 13）。赤 2・黄 3・緑 2。
⚠⚠ **赤 2 件はどちらも「1 行書き忘れたら壊れる」型**で、#67 / #87 で潰したはずの
**「それらしい既定」と「秘密の置き場」**が別の場所に残っていた。

| | Issue | 観点 |
| --- | --- | --- |
| 🔴 赤 | [#120](https://github.com/tsunagal/writersbase-tools/issues/120) `google_drive_backup` の `path` 既定が共有の宛先を指す | 破壊的操作・設定の既定値 |
| 🔴 赤 | [#121](https://github.com/tsunagal/writersbase-tools/issues/121) 資格情報がコマンドラインに載り、非 root から読める | セキュリティ |
| 🟡 黄 | [#122](https://github.com/tsunagal/writersbase-tools/issues/122) 未対応プラットフォームで黙って倒れる 2 か所 | エラー処理 |
| 🟡 黄 | [#123](https://github.com/tsunagal/writersbase-tools/issues/123) `access_log_compress` の既定が生ログに当たりうる | 破壊的操作・観測性 |
| 🟡 黄 | [#124](https://github.com/tsunagal/writersbase-tools/issues/124) 同じ処理が 2 か所に写経されている | 規約整合性 |

- **#120** … `path: /backup` にホスト名が入らないので、**既定のまま 2 台目を走らせると 1 台目の `/backup/etc` を `rclone sync` が消す。**⚠ 4 台とも `local.yaml` で上書きしているので事故っていないだけ。⚠⚠ **`rsync_backup` の `dest`（#67）・`postgresql_snapshot` の `dsn`（#87）と同じ理由がここにだけ効いていない**
- **#121** … ⚠⚠ **`CommandLine#secrets`（#65）はログと例外を伏せるが、`ps` は伏せない。**実測で **vulcan は非 root（`misskey`）から root の `/proc/1/cmdline` が読め**、shallu は `security.bsd.see_other_uids: 1`。🔴 **`Heartbeat` の push URL は 1.7.0 で新しく入れた経路**。⚠ `misskey_emoji_sync` の `--webhook` は tootctl の仕様に縛られる（⚠ 当時は「道具側だけでは閉じない」と見たが、**tootctl の `--announce` で下書きだけ出させ、投稿を道具側へ移せば閉じられた**・#127）
- ⚠ **#119（失敗時にログが残らない）も赤だが、1.7.1 へ送ると判断した。**道具の欠陥ではあるが、**出荷を止めるより先に 1.7.0 の push モニタを届けるほうが効く**（いま本番に居るのは v1.6.1 で、失敗は誰も見ていない）

**緑（起票せず・次に触るときの申し送り）**

- `Environment.rake?` / `test?` が `rescue false` 修飾子で**例外を丸ごと握っている**。⚠ 環境判定なので実害は薄いが、同じ書き方を増やさないこと
- ⚠ **テストの無い道具が 3 つ**（`mastodon_follow` / `service_restart` / `help`）。⚠ レビュー時点では `reboot_required` / `mastodon_media_cleanup` を含む 5 つだったが、**#122 / #124 で当事者になったので直すときに足した**

⚠ **パスワードの扱いは正しかった。**`MYSQL_PWD` / `PGPASSWORD` は環境変数経由で、
**コマンドラインには載っていない**（`/proc/<pid>/environ` は所有者と root しか読めない）。
⚠ ログ側も `/logger/mask_fields` でキーごと落ちており、実機の `command:` 行は `"env":{}` と出る（実測）。

⚠⚠ **1.7.0 は「配布物が変わる」リリース**になった。#68 で periodic スクリプトの中身が変わるので、⚠ **`rake install` を流し直すまで古いスクリプトが残る**（＝ 従来どおり `bundle install` し続ける）。詳細は [deployment.md](deployment.md) の「1.7.0 を配るときに知っておくこと」。

- **#101 は「道具は直さない」で決着。**⚠ **MyISAM を積極的に使う方針は無い**ので、居たらそれ自体が事故 —— 道具が黙って `--lock-tables` へ戻すより、**テーブルを InnoDB へ直すのが正しい対処**。⚠⚠ **実測も是正も writersBASE のインフラ作業**なので、tsunagal/writersbase-env#171 として依頼した
  - ⭕ 事前調査では**自分たちのコードに `MyISAM` は 0 件**、テーブルを作るプラグインは `user-access-manager` だけで **`ENGINE=` 句を持たない**（＝ サーバ既定の InnoDB）。⚠ **残る経路は「持ち込んだダンプ」だけ**（`mysqldump` は `ENGINE=MyISAM` をそのまま書き出す）
  - ⚠ 検査クエリは **`table_type = 'BASE TABLE'` で絞ること。**VIEW は `engine` が InnoDB にならないので、付けないと誤検出する
- **#82 は上流（pooza/ginseng-core）へ `CommandLine#secrets` が入ってから。**✅ **2026-09-19 に pooza/ginseng-core#642 として起票し、同日 PR #645 も出した**（`feat/642-mask-command-secrets`・3 コミット・**CI は 3.3 / 3.4 / 4.0 とも緑**・✅ **2026-09-20 にマージされ v1.24.0 で出た**＝ 1.7.1 の節）。形は #642 に転記してある（`secrets` / `masked` / `log_exec`。⚠ **既定は空配列なので breaking ではない**）。⚠ **`waiting:pr` はあえて付けていない** —— 忘れたときに誰も動けなくなるため。⚠⚠ **こちらの `Gemfile` は tag 固定なので、PR がマージされても、版を上げる PR を通すまで 1 バイトも届かない。1.7.0 はこれを待たない**
- ⚠ **#104 は「手元で閉じる」を選んだ。**`Config#lookup(key, default)` に寄せ、**fail closed にしたい設定（`postgresql_snapshot` の `target` / `dsn`）は素の `config[...]` のまま**にしてある。⚠⚠ **#82 とは判断が逆**（あちらは本体へ寄せる側）なので、混ぜないこと

### v1.6.1（2026-09-18 タグ）

**当時の最新タグ**（`8737a1c`／公開 2026-09-18）。マイルストーン `1.6.1` の 3 件（#97 / #79 / #87）。⚠ **FreeBSD 3 台は 2026-09-18〜09-25 にこの版で走り、その後 v1.7.0 へ上がった**（上記）。⚠⚠ **vulcan は v1.6.1 / v1.7.0 を経ていない**（v1.6.0 から 09-28 に v1.7.1 へ飛んだ）。

✅ **shallu / zugoga / gomander が 2026-09-18 に `8737a1c` で走り出した**（実測は 2026-09-19・chubo2#246）。⚠ **3 台とも 8 ソース全て成功・失敗 0**、`.rclonelink` の本数はローカルの symlink 数と完全一致、**破壊的変更（`postgresql_snapshot` の `dsn` 必須化）も通過して健在**。反映の受け皿 **pooza/chubo2#246 は 2026-09-27 にクローズ**（vulcan が最後に v1.7.1 へ上がった）。

- 🔴 **vulcan と dev27 は #193 の後に回した**（⚠ dev27 は結局 09-26 に #193 の判定を待たず v1.7.1 へ上げた）。同日朝の実測で **vulcan の日次は 06:42 → 07:59 の 77 分**、うち `/var/backups/db`（2.3G）だけで 61 分、`/etc` は **exit 1** で終わっている。⚠ **ここへ `.rclonelink` 約 1065 本の一度きりの増分を乗せない**
- ⚠ dev27（ステージング）は実機確認のため手で `8737a1c` に上げてあるが、`bin/chubo` を通していないので**宣言と実機がずれた状態**だった（✅ 09-26 の v1.7.1 で解消）
- ⚠ **当時、利用側が `git pull --ff-only` で main を追うと未リリースの 1.7.0 を掴んだ**（v1.6.1 の直後に `cf62324` でバンプしていたため）。**向こうはタグで指定する運用に変えた**（`git merge --ff-only refs/tags/v1.6.1`）。⚠⚠ **運用は続ける** —— 1.7.0 が出た 2026-09-20 以降も、main は次の開発版を指しうる

⚠⚠ **本番で走っている版は、chubo2 のどの道具の視野にも入らない**（2026-09-19 に判明）。periodic の各スクリプトは `cd <チェックアウト> && bin/wb <tool>` で、**チェックアウトを `git pull` した瞬間にその版が本番になる**。cookbook は `git` リソースを持たず、`drift-sweep` は itamae のリソースを・`peer-diff` は宣言を見るだけ。🔴 **「chubo2 の Issue が open ＝ 届いていない」と読まないこと** —— #246 はまさにその形で、起票の翌日には前提が外れていた。**版を知るには実機に ssh して `git describe --tags` する**（手順は chubo2 `docs/infra-common.md` の writersbase-tools 節）。⚠⚠ **`--tags` を省くと必ず失敗する** —— `gh release create` が作るのは**軽量タグ**で、素の `git describe` は注釈付きタグしか見ないため（`fatal: No annotated tags can describe ...`）。⚠⚠ **`--tags` を付けても、ノードがタグを fetch していなければ版の名前は出ない** —— 2026-09-20 の実測で **vulcan は `v1.5.2-48-gd3500df`** と答えた（`d3500df` ＝ v1.6.0 なので**実体は v1.6.0**だが、v1.6.0 / v1.6.1 のタグがローカルに無い）。⚠ **`v<新しい版>-<N>-g<SHA>` と出たら、まず `git fetch --tags` を疑い、SHA でタグと突き合わせること。**（FreeBSD 3 台は `v1.7.0` と答える・2026-09-25 実測）

⚠ **3 件とも「黙って落ちているもの」を塞ぐ変更**だった。

- **#97** `--links` … 🔴 **リンクが全ノードでバックアップから落ちていた**（`/etc` だけで vulcan 1063・zugoga 176・gomander 7）。`rclone` は `exit 0` で終わるので誰にも見えていなかった
- **#79** `--single-transaction` … ⚠ `mysqldump` の既定は `--opt` で一貫性は元から取れており、**止まっていたのは書き込みのほう**だった。🔴 代償（MyISAM が無保護）の受け皿は #101
- **#87** `dsn` 必須化 … ⚠⚠ **破壊的変更。**配る前に 4 台の `local.yaml` を見ること。✅ **FreeBSD 3 台は通過して健在**

⚠⚠ **`WRITERSBASE-TOOLS-4` はこの版では止まらない。**原因は Drive API のクォータ（pooza/chubo2#193）。

✅ **配る順番は決着した**（2026-09-19）。`.rclonelink` が一度だけ増える（vulcan 約 1065・zugoga 約 200・gomander 約 40）ため、**#193 の影響下に無い FreeBSD 3 台（rclone 1.75.1・日次は数分）を先行させ、クォータに張り付いている vulcan と dev27 を #193 の後に回した**。⚠ 実測の増分コストは shallu で +35 分程度・一度きり。⚠⚠ **rclone の共有 client_id は 2026 年中に停止する**（rclone 自身が NOTICE で警告）ので、#193 は期限のある作業。

#### リリース前レビュー: 2026-09-18（v1.6.1）

⚠ **赤 0。**黄 2 件は 1.7.0 へ送った（**#104** 設定の「無ければ既定」風の書き方が機能していない／**#105** README の設定の置き場が実態とずれている）。

⚠ **実機確認は dev27 で、実際の periodic スクリプトを cron 相当の非ログインシェルから実行**した（`postgresql_dump` / `access_log_compress` / `reboot_required` とも exit 0）。⚠ `google_drive_backup` は**意図的に回していない**（900 ファイルのアップロードが本番のクォータを食うため、1 リンクの最小構成で挙動だけ実測した）。🔴 `mysql_dump` は**どのノードでも動いていない**ので実機確認できない。

⚠⚠ **この実機確認で、#99 で書いた因果が誤りだと分かった**（下記「反映後に見えた失敗」）。**出荷物のコメントまで誤っていたので #106 で訂正してからタグを打った。**リリース前の実機確認が効いた実例。

### v1.6.0 は出荷済み（2026-09-08 タグ・#71）

⚠ **当時の最新タグ**（`d3500df`／公開 2026-09-08）。⚠⚠ **いまの最新タグは v1.13.0**（上記）。⚠ **vulcan は 2026-09-28 までこの版で走っていた**（その後 v1.7.1 → 09-29 に v1.8.0）。v1.5.2（2026-04-12）から 48 コミットぶんで、マイルストーン `1.6.0` の 11 件・#37 Sentry 導入・misskey_emoji_sync 追加・#44 tootctl の login shell 経由をすべて含む。

⚠ **利用側への反映は先に済んでいる**（chubo2 `#214`・2026-09-04 に 9 台すべてを `d3500df` へ／記録は pooza/chubo2 `docs/infra-history.md`）。**タグはその状態を後から確定させたもの**なので、今回は「タグを打ったが 1 台にも届いていない」状態ではない。

⚠⚠ **1.6.0 は「失敗が見えるようになる」リリース。**これまで黙っていた失敗が periodic のメールと Sentry に出始める。**反映後の最初の数回は新しい失敗が増えたように見える**（実際には見えていなかったもの）。⚠ 実際に 2026-09-04 以降、**これまで見えていなかった失敗が Sentry に出ている**（下記「反映後に見えた失敗」）。

⚠⚠ **手でタグを打つ運用は滞留する**（pooza/ginseng-style は 4 gem に計 8 版ぶんの滞留を実測している）。⚠ ただし ginseng-style の `release-tag` composite action は**配布物（gem）を持つリポジトリ向け**で、そのままは載らない。**「version とタグのずれを検査して知らせる」部分だけを採るのが現実的**。⚠ **v1.6.1 では滞留しなかった**（マイルストーン着手時にバンプ → 消化 → 即日タグ）。⚠⚠ **バンプとタグ打ちは 2026-09-18 に委譲された**（バンプは新マイルストーン着手時、タグはリリース手順を通してから）。

### 反映後に見えた失敗（2026-12-05 時点・Sentry `writersbase-tools`）

⚠ **1.6.0 が見せてくれたもの。**Sentry に出ているのは計 8 件。うち 3 件（`-1` / `-2` / `-5`）は疎通確認のために意図的に投げたもので、**実害があるのは次の 4 件**。⚠ **未解決は 7 件**（`-7` だけ 2026-09-18 に resolved）。✅ **2026-09-26（`-8`）を最後に、2026-12-05 まで新規は 1 件も無い**（v1.12.0 を配ってからの 1 か月を含む）。⚠ **ただし下の「道具が 1 行も走らない止まり方」は Sentry に出ない**。

- 🔴 **FreeBSD を 15.1 へ上げた DNS 機 2 台（pirazal / pirazis）で、pdns の日次ダンプが 2026-10-04 から 4 日止まった**（chubo2#240・記録は chubo2 `docs/infra-history.md` の 2026-10-08）。`pkg-static upgrade -f` で ruby が `amd64-freebsd15` 向けに入れ替わって **root の gem（native 拡張）が外れ**、periodic スクリプトが先頭の `bundle check` で exit 1 になった。⚠ **#68 の設計どおりの落ち方**（黙って `bundle install` しない）で、⚠⚠ **Ruby が起動しないので Sentry にも `writersbase-tools.log` にも何も出ない**。拾ったのは **Kuma の push モニタ**（interval 32 時間なので検知まで 1 日半）。07-18 の `ruby33` 消失（deas / pirazal / pirazis）と同じ型。⚠ **残りの 14.5 の台（deas / zugoga / shallu ほか）でも同じことが起きる** —— chubo2 は手順に「レシピを流して periodic を手で 1 回回す」を足した（`docs/infra-common.md`）。✅ **1.10.0（#174）で、`bundle check` で落ちたときに Kuma へ `down` を送るようにした**（⚠ 配って `rake install` を流し直すまでは効かない。⚠ `ruby` 自体が起動しない止まり方は、それでも interval 切れ待ち）
- 🔴 **gomander / zugoga の hourly（`mastodon_follow` / `postgresql_snapshot`）が 2026-10-18 に約 5 時間止まった**（chubo2#277・記録は chubo2 `docs/infra-history.md`）。rbenv の Ruby を base の OpenSSL へ移す作業で ports の openssl を消したら、**root の pkg Ruby の `mysql2.so` が ports の `libssl.so.12` にリンクしていて読めなくなった**（エラーは「ginseng を読めない」と出るが実体は mysql2）。`gem pristine mysql2` で直り、同じ状態の dev24〜26 も同時に直した。拾ったのは Kuma の interval 切れ（hourly 2h）。⚠⚠ **#174 の `down` はこの型を拾えない見込み** —— `bundle check` は gem が揃っているかを見るだけで native 拡張を読まないので通り、落ちるのは `bin/wb` の `Bundler.require`（Sentry の初期化より前）。⚠ 判定は chubo2 の手順どおり **`sudo ruby -rmysql2 -e 1` のように実際に読ませる**

- ✅ **`mysql_dump` が `sh: bash: not found`**（`WRITERSBASE-TOOLS-8`・2 件／**pirazis・`release` 1.7.1・2026-09-26 08:28 JST**）。chubo2#256 で管理に載せた直後の手動実行で踏んだもの。`Tool#pipefail_args`（#62）は **`bash -o pipefail` に依存**しており、FreeBSD の base に bash は無い。✅ **chubo-core が FreeBSD の依存に `bash` を足して解消**（`068d2d9`）し、2 台とも当日のダンプが完走している。⚠ **Sentry の `-8` は未 resolve のまま**。⚠ 道具の側は**落ちるべきところで落ちている**（pdns のダンプを「成功」と記録していない）

- ✅ **`google_drive_backup` が継続失敗していた**（`WRITERSBASE-TOOLS-4`・**計 7 件**／初回 2026-09-04・**直近 2026-09-24 07:41 JST**・⚠ Sentry 上は unresolved のまま）。✅ **vulcan のクォータの型は chubo2#193 で解消**（下記）。⚠ **zugoga の redis の型（稼働中のファイルを直接 sync する）は塞がっていない**（chubo2#194）。**原因は 2 つの型に分かれる**（2026-09-25 にイベント API で全 7 件を実測）
  - **vulcan の 6 件（09-04〜09-23・`release` は 1.6.0）**… ⚠⚠ **Drive API のクォータ**（`Error 403 ... rateLimitExceeded`・1 回の実行で 6 回・8 分走って `Transferred: 0 B`）。**pooza/chubo2#193（rclone 既定の共有 client_id）そのもの**で、⚠ **#97 を入れても止まらない。**⚠ `release` が 1.6.0 なのは、**当時の vulcan に v1.6.1 / v1.7.0 が届いていなかった**ことの裏づけ。⚠ **捕捉時刻は実行の終わり**で、09-19 の回は 06:42 に始まり 07:59 に落ちている
  - ⚠⚠ **zugoga の 1 件（09-24・`release` 1.6.1）… FreeBSD で初。クォータではない。**`/var/db/redis` の `dump.rdb` が**転送中に書き換わり**、3 回の試行とも `corrupted on transfer: md5 hashes differ` で落ちている（アップロードが 20 KB/s → 444 B/s まで落ちて 20 分かかり、その間に Redis の保存が走る）。⚠ **道具の欠陥ではなく「稼働中のファイルを直接 sync する」sources の問題**なので、直すのは chubo2 側（#194 へ申し送り済み）
- ⚠ **`-4` の 09-20〜09-22 は新規なし**（`lastSeen` は当時 2026-09-18T22:59Z ＝ **09-19 07:59 JST**）。**2026-09-20 に実機で実測した**ところ、`cron.daily` は 09-18 / 09-19 / 09-20 とも **06:42 に走っており**、⚠ **09-20 の回は 5 ソース全成功・6 分 22 秒で終わっている**（09-19 は `/etc` だけ `status: 256` ＝ exit 1・**888 秒**、他 4 ソースは成功）。🔴 **「直った」と読まないこと** —— 当時は `rclone.conf` に `client_id` が**無く**（rclone も **1.60.1-DEV** のまま）、⚠⚠ **共有 client_id のクォータは間欠的**なので、成功する日と失敗する日がある
- ✅ **chubo2#193 は 2026-09-26 に手が入った。**本番 4 台 ＋ dev24〜27 の rclone を**自前の OAuth クライアント**へ切り替えた（`c0a4ba2`）。✅ **効いた**: vulcan の日次は **77 分 → 1 分半**（chubo2 `d38b3ba`）。09-29 に旧 `rclone` の許可を Google アカウントから取り消し、**chubo2#193 はクローズ**。✅ **`-4` は 09-24（zugoga の redis の 1 件）を最後に、2026-10-02 まで新規なし**
- 🔴 **失敗した日は、ローカルに 1 行も記録が残らない**（2026-09-20 に実測 → **#119**）。`--verbose` を付けた rclone の stderr が 300 KB を超え、**journald が行ごと捨てる**（FreeBSD の syslogd は **8,087 バイト**で切り詰め）。⚠⚠ **`logger.error` は syslog では `warning`（PRIORITY 4）**になるので、`-p err` / `*.err` で拾う監視は道具の失敗を 1 件も拾わない。✅ **1.7.1 で道具側を直した**（#119）—— 外部コマンドの失敗は**先頭 200 ＋ 末尾 700 文字**に縮めてから載せる。⚠ `warning` になる件は**道具では直さない**（`fatal` へ変えると意味がずれる。**拾う側の条件を直すのが筋**で、chubo2#248 へ申し送り済み）
- ⚠⚠ **`-4` の原因は Sentry の一覧・画面の見出しからは読めない。**`metadata.value` が **1024 文字で切り詰められ**、先頭から `Can't follow symlink` の `NOTICE` が埋め尽くすため、**末尾にあるはずの `rateLimitExceeded` が 1 件も見えない**（2026-09-19 に全 5 件の `metadata.value` を実測）。🔴 **Sentry の本文だけを見て原因を決めない** — 実機の rclone ログに当たること。**この見え方こそが「symlink が原因」という誤読（#99・#106 で訂正）を生んだ経路**。✅ **1.7.1（#119）で末尾を残す形にした**ので、失敗 1 件なら 1024 文字の中に原因まで収まる。⚠ **1.7.1 以前に着弾した件も、イベント API（`/issues/{id}/events/?full=true` の exception の value）なら約 8 KB まで取れ、原因行まで読める**（2026-09-25 に全 7 件で実測）
- ⚠⚠ **`Can't follow symlink` は失敗の原因ではなかった**（2026-09-18 に実測して訂正）。rclone は **1.60.1 / 1.75.1 とも NOTICE を出して `exit 0`** で終わる。🔴 **つまりリンクは全ノードで黙ってバックアップから落ちていた**（`/etc` だけで vulcan 1063・zugoga 176・gomander 7）。#97 の `--links` は**その静かな欠落**を塞ぐもので、Sentry の失敗を止めるものではない
- ✅ **`postgresql_dump` が shallu / zugoga で継続失敗していた**（`WRITERSBASE-TOOLS-7`・8 件／初回 2026-09-17・最後 2026-09-18・**2026-09-18 に解消**）。`zstd: error 25 : Write error : No space left on device`。⚠⚠ **道具の側は正しい** — 失敗を拾い（#63）、壊れた `.zst` を消し、**ローテーションを走らせずに**（#62）終わっており、既存の 7 世代は無事。原因は 2026-09-13 の backups 縮小（pooza/chubo2#233）で撮った `zfs` スナップショット `@move1` / `@move2` が残り、**保持期間を過ぎて消したはずのダンプを掴んだまま** 16.5G / 11.9G を占めていたこと。⚠ 起票は pooza/chubo2#242（直すのは向こうのディスク）。**ただし 09-17 / 09-18 のダンプは取れていない**。✅ **2026-09-18 に chubo2#242 がクローズ**され、`-7` も **resolved**（`lastSeen` 09-17T19:44Z 以降は再発なし）。⚠ resolve は chubo2 の `sentry-resolve.rb`（#242 の副産物）で Issue 単位に打てる
- ⚠ **`mastodon_follow` が `account: info` で `No such account`**（`WRITERSBASE-TOOLS-3`・1 回・2026-09-04）。⚠ 2026-09-15 の棚卸しでは意図的な 3 件にも実害にも数えていなかった**取りこぼし**。実機の設定を見て、消えたアカウントなら node yaml から外す
- ⚠ **`bin/wb <存在しない名前>` が `NameError: uninitialized constant WritersBase::ConfigTool` として Sentry に載る**（`WRITERSBASE-TOOLS-6`・1 回・2026-09-12）。`bin/wb.rb` の集約点がツールの失敗と打ち間違いを区別しないため。**害は無いがノイズになる**

✅ **道具の側は #113 で Uptime Kuma の push へ送るようになり、2026-09-25 から実際に拾われ始めた。**chubo2#248 が（ノード × ツール）ごとに push モニタを作ってトークンを配り（`011a1a5`・interval は hourly 2h / daily 32h / weekly 8.5d・`maxretries 0`）、**FreeBSD 3 台の 26 本**から始めて、09-26 に deas / pirazal / pirazis にも付いた。✅ **2026-10-10 に vulcan と dev24〜27 にも 28 本が張られ、chubo2#248 はクローズした**（`wb …` のモニタは計 62 本。⚠ 閉じた時点で daily / weekly の 27 本は未着で、**届かなければ interval を過ぎた時点で Kuma が DOWN にする**、という閉じ方）。上の `-4` / `-7` も、ダッシュボードを開くまで誰も気づいていなかった。**「Sentry に出ている」は「気づかれている」ではない**。⚠ `-7` は **2 日間・本番 2 台でバックアップが取れていない**状態を誰も知らなかった。**monit 側にも同じ穴があった**（89% / 92% で鳴っていない・pooza/chubo2#242）。✅ **monit 側は 2026-09-18 に塞がった**（pooza/chubo2#244 ＝ alert を Uptime Kuma の push モニタへ繋いだ）。✅ **利用側の受け皿だった pooza/chubo2#248 は 2026-10-10 にクローズ**（chubo2#227 から引き継いだ「Ubuntu の `reboot_required` の出口」も、vulcan / dev27 のモニタで口ができた）。

⚠ **Sentry の件数をそのまま実行回数と読まない。**`-7` の 8 件は **2 台 × 2 日 × 1 日 2 回**だった。`periodic daily` が anacron と cron の両方から走っていて、**`daily` に並べた道具が 1 日 2 回実行されている**（pooza/chubo2#243）。⚠⚠ **起票時の前提は 2 つとも外れていた**（2026-09-18 に chubo2 側で実測）—— **「3 台」ではなく FreeBSD 10 台すべて**、**daily だけでなく weekly / monthly も二重**。✅ **anacron ごと外して解消済み**（chubo2 `8f3d37b`・**chubo2#243 は 2026-09-18 にクローズ**）。⚠ **解消は 09-18 以降の話**なので、それ以前の件数は依然 2 倍で読む。

⚠⚠ **1 日 1 回にはなったが、着火時刻は今も固定ではない**（2026-09-19 に chubo2 側で実測。shallu の daily は 09-18 が 00:10・09-19 が **03:27** と 3 時間以上ずれる）。🔴 **「何時に終わるか」を前提にした監視を作らないこと** —— #91 で入れた Uptime Kuma の push モニタの interval は、これを織り込んだ値にする（受け皿は pooza/chubo2#248）。⚠ hourly（`postgresql_snapshot` / `mastodon_follow`）は数十秒で終わるので素直でよい。

### リリース前レビュー

ginseng-style が最低限として置く 3 観点に、本プロジェクト固有の観点を足す。

| 観点 | 焦点 |
| --- | --- |
| セキュリティ | 認証情報の取り扱い、Sentry の `scrub_patterns`、コマンドラインへの秘密の露出（`MYSQL_PWD` / `PGPASSWORD`） |
| エラー処理・観測性 | ⚠ **外部コマンドの終了ステータスを本当に拾っているか**（`zfs destroy` の取りこぼし前例）、ログが「やった」と嘘をつかないか |
| コーディングスタイル・規約整合性 | RuboCop、ginseng-style の表記規約 |
| **破壊的操作** | ⚠⚠ **`rclone sync` / `zfs destroy` / `rm` の宛先と保持期間。**既定値のまま別ノードへ写すと消してはいけないものを消す |
| **設定の既定値** | ⚠ 配列キーは**置換**される（[deployment.md](deployment.md)）。既定を変えるときは、利用側の node yaml が上書きしている前提で影響を見る |

分類は 赤（必修）／黄（余力があれば）／緑（送り）。

#### 外部レビュアー（OpenAI Codex）

PR に `@codex review` と書くとレビューが返る。⚠⚠ **PR を開いた時点でも走ることがあるが、当てにしないこと**（2026-09-18 の実測: #98 は開いた 35 秒後に自動で走ったが、**#100 / #102 は走らなかった**）。**確実なのは明示的に投げること。**⚠ **人のレビューの代わりではなく、上の観点を回す前の当て木**として使う。

- ⚠⚠ **GitHub App の導入は org ごと。**pooza 個人の repo で動いていても、**THE-POWERNEWS の repo では別に入れる必要があった**（2026-09-18 に導入。それまで #94 の `@codex review` は 3 日間**無反応**だった）。⚠ **2026-12-02 に tsunagal の org へ移った**（#224）ので、tsunagal 側の導入の有無を #224 の PR で確かめた（結果は下記）
- ⚠ **App を入れただけでは足りない。**repo ごとに https://chatgpt.com/codex/cloud/settings/environments で環境を作る。未作成なら bot が `To use Codex here, create an environment for this repo` と返す（pooza/ginseng-style#73 / #77 の実績）
- ⚠ **無反応と「環境が無い」は別物。**何も返らないときは **App が届いていない**（org 未導入・repo 未選択）
- ⚠⚠ **指摘の有無で返り方が違う。**指摘があれば **review ＋ 行コメント**（`pulls/{n}/reviews` と `pulls/{n}/comments`）、無ければ **`Didn't find any major issues.` という PR コメント**（`issues/{n}/comments`）。⚠ **`reviews` だけを見ていると「返ってきていない」と誤読する**（2026-09-18 に実測）。応答は依頼から 2〜3 分
- ⚠⚠ **差分だけを見た指摘は意図を誤読する。**#94（`branch: main` → `tag: v1.23.7`・**指す SHA は同じ**）のような「更新ではなく記録」の PR では特に。**返ってきた指摘も赤／黄／緑に仕分けてから扱う**

### リリース前レビューの記録: 2026-09-02（初回）

`main`（v1.5.2 + 20 コミット）の全コードを対象に、上表の 5 観点で実施した。**赤 6・黄 6・緑 3。**マイルストーン `1.6.0` に赤と小粒の黄を割り当てた（重み 13）。

⚠⚠ **赤 6 件のうち 4 件が「失敗が成功に見える」型だった。**外部コマンドへ shell out する道具の集まりなので、**終了ステータスの扱いが割れていること自体が最大の欠陥**（`Tool#compress` / `GoogleDriveBackupTool` / `RsyncBackupTool` / `MastodonTootctl` は見ているが、`zfs` / `service` / `pg_dump` / `mysqldump` は見ていない）。

| | Issue | 観点 | 状態（2026-09-15） |
| --- | --- | --- | --- |
| 🔴 赤 | [#61](https://github.com/tsunagal/writersbase-tools/issues/61) スナップショットの掃除が「日時を持たない名前」を無条件に削除する | 破壊的操作 | ✅ #76 |
| 🔴 赤 | [#62](https://github.com/tsunagal/writersbase-tools/issues/62) ダンプの失敗を検出できず、直後のローテーションで正常なダンプを消す | 破壊的操作 | ✅ #78 |
| 🔴 赤 | [#63](https://github.com/tsunagal/writersbase-tools/issues/63) 外部コマンドの終了ステータスを見ていない箇所がある | エラー処理 | ✅ #77 |
| 🔴 赤 | [#64](https://github.com/tsunagal/writersbase-tools/issues/64) ツールが握った失敗が Sentry に届かず、終了コードも 0 | エラー処理 | ✅ #80 |
| 🔴 赤 | [#65](https://github.com/tsunagal/writersbase-tools/issues/65) misskey_emoji_sync の webhook URL がログに平文で出る | セキュリティ | ✅ #81 ⚠ **webhook の再発行が要る** |
| 🔴 赤 | [#72](https://github.com/tsunagal/writersbase-tools/issues/72) `rake install` は一部が失敗しても成功として終わる | エラー処理 | ✅ #83 |
| 🟡 黄 | [#66](https://github.com/tsunagal/writersbase-tools/issues/66) `/logger/mask_fields` 未定義でマスクが丸ごと無効 | セキュリティ | ✅ #85（ginseng-core の bump 込み） |
| 🟡 黄 | [#67](https://github.com/tsunagal/writersbase-tools/issues/67) 他ノードで黙って失敗する既定値 | 設定の既定値 | ✅ #88（⚠ dsn だけ #87 へ送り） |
| 🟡 黄 | [#68](https://github.com/tsunagal/writersbase-tools/issues/68) periodic が毎回 root で `bundle install` する | セキュリティ | ✅ **1.7.0**（`bundle check` へ／⚠ 配るには `rake install` の流し直しが要る） |
| 🟡 黄 | [#69](https://github.com/tsunagal/writersbase-tools/issues/69) CI がテストを実行していない | 規約整合性 | ✅ #86 |
| 🟡 黄 | [#70](https://github.com/tsunagal/writersbase-tools/issues/70) ginseng-style をタグではなく SHA で固定する | 規約整合性 | ✅ #84 |
| 🟡 黄 | [#71](https://github.com/tsunagal/writersbase-tools/issues/71) v1.5.2 から 20 コミットが未リリース | 規約整合性 | ✅ **v1.6.0**（2026-09-08 タグ） |

**緑（起票せず・次に触るときの申し送り）** — 3 件とも 1.6.0 で処理済み

- ✅ 「削除対象ファイルなし」を error レベルで出していた件 → #78 で info へ。⚠ **`WritersBase::Logger#warn`（error への転送）は #85 で撤去**したので、いまは `warn` も素の warn
- ✅ `dump` の `ensure logger.info('ダンプ完了')` が失敗時にも「完了」と出す件 → #78
- ⏳ `mysqldump` の `--single-transaction` → **#79 として起票**（⏳ open・1.6.0 には載らず）

⚠ **レビューはサブエージェントの並列ではなく、単一セッションで全ファイルを読んで実施した。**規模（app/lib 配下 30 ファイル弱）では並列にする利得が無いため。**次回も同じでよい。**

⚠ **赤の再発検査は「その場の回帰テスト」までしか入っていない**（#61 の `obsolete?`、#62 の `pipefail_args`、#63 の `command_error`、#64 の `failed?`、#65 のログのマスク、#66 の `_mask_error`、#72 の未対応プラットフォーム）。**新しい道具を足したときに同じ轍を踏まない仕掛けは無い**ので、次のレビューでもここは人が見る。

### 1.6.0 で分かった、レビューでは見えていなかったこと

- ⚠⚠ **`Ginseng::CommandLine#status` は `Process::Status#to_i` の生値**で終了コードではない（`exit 3` は **768**）。**ログの `status` をそのまま終了コードと読まない**
- ⚠⚠ **`WritersBase::Logger#mask` が `Ginseng::Masking#mask(arg)` と名前衝突していた。**ginseng-core を上げた瞬間に fail closed で**全ログが `_mask_error` になる**形（#85 で実測）。**正本にある名前で独自メソッドを生やさないこと**
- ⚠ **Dependabot の PR は古い main から切られていることがある。**#57 / #58 はいずれも Sentry 導入前のブランチで、`Gemfile.lock` の突き合わせが怪しかった。**取り直したほうが安全**

### リリース前の実機確認

⚠⚠ **CI の緑はリリース判断の根拠にならない。**#69 で CI は `rake lint` ＋ `rake test` を回すようになったが、**ツールの本体は外部コマンド（`zfs` / `rclone` / `pg_dump` / `tootctl`）への shell out** なので、CI で検証できる範囲は限られる。⚠ 前提を満たさないケースは `disable?` で **omission** になる（**「実行されていない」が緑に埋もれないよう、件数がサマリに出る**）。

- 手元・ステージングで `bin/wb <ツール名>` を単発実行して確かめる（`bin/wb help` で一覧）
- テストは `bundle exec rake test`（全件）または `bin/test.rb <ケース名>`（単体）
- cron から走る道具なので、**非ログインシェル相当（`env -i`）で確かめる**。⚠ ログインシェル前提の rbenv 初期化に依存している経路がある（#44）
- ステージングに載せていない／載せられないタスクがある（`postgresql_snapshot` は専用 ZFS データセット、`mastodon_follow` は実アカウントを触る）。**載せられないものは本番で慎重に一度手で回す**

## 進捗の同期手順

⚠ **正本は [`.claude/skills/sync/SKILL.md`](../.claude/skills/sync/SKILL.md)**（#215 でここから移した）。「進捗を同期してください」で起動する。ginseng-* のピンのずれ・Ruby 本体の版・利用側の動き・直近の PR のコメントを見るスクリプトは同じディレクトリの `scripts/` にある。⚠⚠ **外へ書くもの（起票・PR）は、報告して判断を仰いでから。**

## 情報の記載先ルール

- **課題・タスク** → GitHub Issue。⚠ **どのリポジトリに立てるかは「直すコードがどこにあるか」で決める**
  - ツール本体・設定の既定値・`Installer` → tsunagal/writersbase-tools
  - 配備・node の設定・cookbook（`writersbase_tools`） → pooza/chubo2（実装が chubo-core でも起票は chubo2）
  - writersBASE 側の配備・`tools` cookbook → tsunagal/writersbase-env
  - ⚠⚠ **writersBASE のインフラ作業そのもの**（DB の調査・是正、実機での確認）も **tsunagal/writersbase-env へ「依頼」の形で起票する。**⚠ こちらの Issue に実作業を溜めない（#101 → writersbase-env#171 が実例）
  - 規約・RuboCop 設定 → pooza/ginseng-style
- **プロジェクトで共有すべき知見** → `docs/` 以下（git 管理下）。⚠ Issue とセッションメモリだけで済ませない
- **インフラの現況・手順・罠** → pooza/chubo2 の `docs/infra-note.md` / `docs/infra-history.md`。⚠ **こちらの docs に写しを作らない**（正本を 2 つにしない）
- **進捗の同期** → `MEMORY.md` だけでなく `docs/CLAUDE.md` も更新する。⚠ **特にリリース済みバージョンの反映**を忘れない

## push 前の必須手順

1. `bundle exec rake lint`（lint が通ること）
2. `bundle exec rake test`（テストが通ること。⚠ omission の件数も見る）
3. 触ったツールを `bin/wb <ツール名>` で実行
4. その上で push
