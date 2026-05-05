# pg-cms-poc

PostgreSQL だけで作る CMS の PoC プロジェクト。バックエンドコードを一切書かず、すべての機能を PostgreSQL の SQL 関数として実装しています。

## コンセプト

通常の Web アプリケーションはデータベース・アプリケーションサーバー・フロントエンドの三層構成をとります。このプロジェクトはその構成を極限まで削ぎ落とし、**PostgreSQL の SQL 関数そのものが HTML を返す**アーキテクチャを採用しています。

```
ブラウザ → PostgREST → PostgreSQL (SQL 関数が HTML を生成)
```

[PostgREST](https://postgrest.org/) が PostgreSQL のスキーマを自動的に REST API として公開するため、アプリケーションサーバーは不要です。認証・セッション管理・検索・HTML レンダリングのすべてが SQL で完結しています。

---

## PostgreSQL の技術スタック

### HTML レンダリング

`api.layout()` 関数がすべてのページの共通レイアウト（`<!DOCTYPE html>`・サイドバー・`<head>` タグ）を生成します。各ページの関数はボディ部分の HTML のみを構築して `api.layout()` に渡す設計になっており、重複を排除しています。

PostgreSQL の `FORMAT()` 関数とドル引用符（`$body$...$body$`）を組み合わせてテンプレート的な HTML 生成を行っています。戻り値の型は `"text/html"` ドメインで、PostgREST が適切な `Content-Type` ヘッダーを付与します。

### 認証・認可

- **パスワードハッシュ**: `pgcrypto` 拡張の `crypt()` + `gen_salt('bf', 10)` で bcrypt ハッシュを生成
- **ペッパー**: 環境変数 `APP_SECRET` を PostgreSQL GUC (`app.secret`) 経由で参照し、パスワードに付加してからハッシュ化
- **認証チェック**: `api.require_auth()` 関数が未認証リクエストに 302 リダイレクトを返す

### セッション管理

- **セッションストア**: `UNLOGGED TABLE api.sessions` をキーバリューストアとして使用。キーは UUID トークン、値は JSONB（`user_id` などを格納）。`UNLOGGED` を指定することで WAL（Write-Ahead Logging）への書き込みが省略され、通常のテーブルと比較して挿入・更新・削除が高速になります。セッションデータはサーバー再起動時に消去されますが、セッションの性質上（再ログインで復旧可能）これは許容できるトレードオフです
- **Cookie**: ログイン成功時に `response.headers` 設定を通じて `Set-Cookie` ヘッダーを発行（`HttpOnly; SameSite=Lax`）
- **セッション読み取り**: `current_setting('request.cookies', true)::jsonb->>'session'` でリクエストの Cookie を参照
- **有効期限**: セッションは 24 時間で失効（`expires_at` カラムで管理）

### 関数オーバーロード

PostgREST の仕様と PostgreSQL の関数オーバーロードを組み合わせることで、同一 URL でメソッドに応じた挙動を実現しています。

| エンドポイント | メソッド | 関数 | 役割 |
|---|---|---|---|
| `/rpc/login` | GET | `api.login()` | ログインページ表示 |
| `/rpc/login` | POST | `api.login(_username, _password)` | 認証処理 |
| `/rpc/posts` | GET (引数なし) | `api.posts()` | 記事一覧 |
| `/rpc/posts` | GET (`?_id=N`) | `api.posts(_id int)` | 記事詳細 |

### 全文検索・ファジー検索

- **全文検索**: `tsvector` 型の生成カラム (`search_vector`) に GIN インデックスを付与し、`websearch_to_tsquery()` で自然言語クエリに対応
- **ファジーマッチ**: `pg_trgm` 拡張によるトライグラム類似度 (`similarity()`) で部分一致・曖昧一致を実現
- **スコアリング**: `ts_rank` とトライグラム類似度を合算してランキング
- **ハイライト**: `ts_headline()` でマッチ箇所を `<mark>` タグで強調表示。長文は `MaxFragments=2` で前後の文脈とともに抜粋

> [!NOTE]  
> 現在、全文検索機能は日本語には対応していません。

### ページネーション

`generate_series()` でページ番号ボタンを動的に生成し、htmx の `hx-get` + `hx-swap="outerHTML"` でページ切り替えをクライアントサイドのリロードなしに行います。

### XSS 対策

`api.sanitize_html()` 関数がすべてのユーザー入力を HTML エスケープします（`&`, `"`, `>`, `<`, `'` の五文字）。`ts_headline()` の強調表示にはプレースホルダー (`##S##`, `##E##`) を使い、最後に置換することでエスケープと `<mark>` タグの挿入を両立しています。

---

## PostgreSQL 以外の技術スタック

### PostgREST

PostgreSQL のスキーマを自動的に REST API として公開するミドルウェア。`api` スキーマの関数・テーブル・ビューがそのまま HTTP エンドポイントになります。アプリケーションコードはゼロです。

### htmx

HTML 属性だけで AJAX 通信・DOM 更新・ナビゲーションを実現するライブラリ。

- `hx-boost="true"` を `<body>` に設定し、全リンクをフルリロードなしの AJAX ナビゲーションに
- 検索フォームは `hx-get` + `hx-trigger="input changed delay:300ms"` + `hx-sync="this:replace"` でリアルタイム検索を実現
- ページネーションは `hx-swap="outerHTML"` でテーブル領域だけを差し替え

### Tailwind CSS v4 (Play CDN)

CDN 経由で読み込む Tailwind CSS v4。ビルドステップ不要で利用できます。ダッシュボードの UI はスレート系のカラーパレットとインディゴアクセントで統一しています。

---

## ローカル環境での起動方法

### 前提条件

- Docker および Docker Compose

### 手順

**1. 環境変数の設定**

```bash
cp .env.example .env
```

`.env` の `APP_SECRET` はパスワードハッシュのペッパーとして使われます。**初回起動前に**任意の文字列に変更することを推奨します。一度データを作成した後に変更すると既存ユーザーがログインできなくなります。

**2. 起動**

```bash
docker compose up
```

初回起動時に `db/init/` 以下の SQL が自動実行され、テーブル・関数・シードデータが作成されます。

**3. ブラウザでアクセス**

```
http://localhost:8000/rpc/login
```

| 項目 | 値 |
|---|---|
| ユーザー名 | `admin` |
| パスワード | `admin` |

### サービス構成

| サービス | イメージ | ポート |
|---|---|---|
| db | postgres:18 | 5432 |
| postgrest | postgrest/postgrest:latest | 8000 |

### 停止・リセット

```bash
# コンテナのみ停止（データは保持）
docker compose down

# コンテナとボリュームを削除してデータをリセット
docker compose down -v
```

DB の初期化 SQL を再実行したい場合（スキーマ変更の反映など）は、ボリュームを削除してから再起動してください。

```bash
docker compose down -v && docker compose up
```

## 謝辞

このプロジェクトは以下にインスパイアされて開発しました。

[USE POSTGREST AND HTMX TO BUILD RESTFUL APIS FROM POSTGRESQL DATABASES](https://www.koyeb.com/tutorials/use-postgrest-and-htmx-to-build-restful-apis-from-postgresql-databases)
