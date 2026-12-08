# 雀心 Janshin

ブラウザーで遊べるリーチ麻雀ゲームです。AIとの対局に加え、クイック対戦やルーム対戦を楽しめます。主要な画面は日本語で、一部の説明と更新履歴は英語です。

- 四人麻雀・三人麻雀、東風戦・半荘戦に対応
- 赤ドラ、喰いタン、ダブロンなどのルールを設定可能
- 対局履歴、牌譜、打牌レビュー、戦績、ランキング
- フレンド、対局への招待、対局中のチャット

## Docker で起動

Docker Compose が使える環境で、リポジトリのルートから実行します。Windows では先に Docker Desktop を起動してください。

```powershell
docker compose up --build -d
```

[http://localhost:3002](http://localhost:3002) を開き、「開始」から対戦方法を選びます。[compose.yaml](./compose.yaml) はゲームをホストの全 IPv4 インターフェース（`0.0.0.0`）で公開します。別の端末から直接接続する場合は、ホストやクラウドのファイアウォールでゲーム用 TCP ポート（既定は `3002`）を許可し、`http://サーバーのIP:3002` を開きます。インターネット公開では、WebSocket に対応した HTTPS リバースプロキシを使い、ゲーム用ポートへの直接アクセスを制限してください。SQLite Web の公開範囲は別設定です。

停止するには `docker compose down` を実行します。プロフィールや対局履歴は名前付きボリューム `janshin-data` に保存され、再ビルドや通常の停止では消えません。Docker を使わずに作成した既存のデータは自動移行されません。データを残す場合は `down -v` を使わないでください。

## SQLite をブラウザーで管理

[sqlite-web](https://github.com/coleifer/sqlite-web) は必要なときだけ起動します。ゲームと同じ SQLite データベースを開き、行の閲覧・編集や SQL の実行ができます。データを直接編集する前にバックアップしてください。

1. [example.env](./example.env) を `.env` にコピーします。既存の `.env` がある場合は、上書きせず必要な項目だけ追加してください。
2. `SQLITE_WEB_PASSWORD` に長くランダムなパスワードを設定します。`.env` は Git に含めず、Linux では `chmod 600 .env` でアクセスを制限してください。
3. ゲームを起動したときと同じ Compose プロジェクトで、次を実行します。

```powershell
docker compose -f compose.yaml -f compose.sqlite.yaml up --build -d sqlite-web
```

[http://localhost:3004](http://localhost:3004) を開き、設定したパスワードでログインします。パスワードを変更したら、同じ起動コマンドを再実行します。エディターだけ停止するには、同じ設定で次を実行します。

```powershell
docker compose -f compose.yaml -f compose.sqlite.yaml stop sqlite-web
```

### 設定項目

| `.env` の項目 | 既定値 | 用途 |
| --- | --- | --- |
| `JANSHIN_PORT` | `3002` | ホスト側のゲーム用ポート |
| `SQLITE_WEB_PORT` | `3004` | ホスト側のエディター用ポート |
| `SQLITE_WEB_BIND_IP` | `127.0.0.1` | エディターの待ち受け IP |
| `SQLITE_WEB_PASSWORD` | なし | エディターの起動に必須 |

### デプロイ先のエディターに接続する

- **SSH または同じホスト上の HTTPS プロキシ経由**：`SQLITE_WEB_BIND_IP` は `127.0.0.1` のままにし、エディターのポートは外部に開けません。SSH の場合は手元で `ssh -N -L 127.0.0.1:3004:127.0.0.1:3004 user@server` を実行し、手元の `localhost:3004` を開きます。
- **VPN 経由で直接接続**：先にファイアウォールでエディターの TCP ポートを管理端末の IP にだけ許可し、`.env` の `SQLITE_WEB_BIND_IP` をサーバーの VPN 側 IP に変更して起動します。`0.0.0.0` を指定すると全 IPv4 インターフェースで待ち受けます。Docker が UFW の通常の受信ルールを経由しない場合があるため、許可外の端末から接続できないことも確認してください。

インターネット経由では、パスワードを平文で送らないよう HTTPS を使ってください。ファイアウォールで接続元を制限しても、通信は暗号化されません。

## Docker を使わずに起動・開発する

Node.js 24 以上が必要です。フロントエンドのビルドは不要です。

```powershell
npm.cmd ci
npm.cmd start
```

[http://localhost:3000](http://localhost:3000) を開きます。アプリは環境変数 `PORT` でポート、`DATA_DIR` で SQLite の保存先を変更できます。保存先の既定値は `server/data` です。

```powershell
npm.cmd test
npm.cmd run test:coverage
```

テストは `node:test` を使用します。カバレッジコマンドは行カバレッジが 80% 未満だと失敗します。Railway 向けの起動設定は [railway.json](./railway.json) と [Procfile](./Procfile) にあります。

## 牌の見た目を変更する

- **表面の素材**：透明な初期画像 [tile-face.svg](./public/tile-face.svg) を差し替えます。PNG や WebP を使うなら `public` に置き、[style.css](./public/style.css) の `url('./tile-face.svg')` をそのファイル名に変更します。目安は幅と高さの比が 5:7 の淡い画像です。伏せ牌の裏面には適用されません。
- **萬子の絵柄**：[public/texture](./public/texture) の `Man1.png`〜`Man9.png`、赤五萬の `Man5-Dora.png` を同名で差し替えます。筒子・索子・字牌は SVG 描画です。

Docker では画像を変更したあとにイメージを再ビルドしてください。ブラウザーで古い画像が残る場合は `Ctrl+F5` で再読み込みします。

## 主なファイル

| ファイル・ディレクトリ | 役割 |
| --- | --- |
| [server/index.js](./server/index.js) | HTTP 配信、WebSocket、マッチング |
| [server/room.js](./server/room.js) | 対局の進行とプレイヤー別の状態配信 |
| [server/mahjong.js](./server/mahjong.js) | 役・和了・点数の判定 |
| [server/db.js](./server/db.js) | SQLite の初期化と永続化 |
| [public](./public) | 画面、クライアント処理、音声、画像 |
| [public/release-notes.js](./public/release-notes.js) | 更新履歴と公開バージョン |

## ライセンス

MIT（[package.json](./package.json)）
