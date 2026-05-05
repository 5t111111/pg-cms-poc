# pg-cms-poc

PostgreSQL + PostgREST によるシンプルな CMS の PoC プロジェクト。

## 構成

| サービス | イメージ | ポート |
|---|---|---|
| db | postgres:18 | 5432 |
| postgrest | postgrest/postgrest:latest | 8000 |

DB の初期化 SQL は `db/init/` に格納されており、ボリュームが空の初回起動時に自動実行されます。

## 起動

```bash
docker compose up
```

## 動作確認

ブラウザまたは curl でアクセスします。

```bash
# ノート一覧ページ
curl http://localhost:8000/rpc/index

# ノート投稿ページ
curl http://localhost:8000/rpc/new

# ノート一覧を JSON で取得
curl http://localhost:8000/notes

# ノートを追加
curl -X POST http://localhost:8000/rpc/add_note \
  -H "Content-Type: application/json" \
  -d '{"_title": "タイトル", "_content": "本文"}'
```

## 停止

```bash
# コンテナのみ停止（データは保持）
docker compose down

# コンテナとボリュームを削除（データもリセット）
docker compose down -v
```

## DB の再初期化

`db/init/` のSQLを再実行したい場合は、ボリュームを削除してから再起動します。

```bash
docker compose down -v
docker compose up
```
