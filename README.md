# 雀心 Janshin

A riichi mahjong web game for quick, casual matches against AI opponents. Built as a lightweight Node.js + WebSocket server with a dependency-free vanilla-JS frontend (tiles are rendered as inline SVG — no image assets, no build step).

## Features

The main game interface uses Japanese, with no language switcher. Some explanatory text and release notes remain in English.

- Full riichi mahjong rule set: all standard yaku and yakuman, dora/ura dora/aka dora, fu/han scoring, furiten, ippatsu, chankan, rinshan, kan (ankan/minkan/kakan), nagashi mangan, tenpai payments, honba/riichi-stick carryover
- Tōnpūsen (東風戦, 4-round) and Hanchan (半荘戦, 8-round) game modes
- Play with 1-4 humans; empty seats are filled by AI bots
- Voice lines, sound effects, and background music with per-track volume controls and selectable voice themes
- Round-end and game-end results panels, in-game chat

## Quick start

Requires Node.js 24+ for local startup without Docker.

```bash
npm install
npm start    # production server on http://localhost:3000
npm run dev  # same, with nodemon auto-restart
npm test     # run the full test suite (node:test)
```

Open `http://localhost:3000` in a browser (or several tabs/devices, for a real multiplayer match) and click **Find Match**.

## Docker で起動

Docker Desktop を起動し、リポジトリのルートで実行します。

```powershell
docker compose up --build -d
```

[http://localhost:3002](http://localhost:3002) を開きます。ポートを変更する場合は、起動前に PowerShell で `$env:JANSHIN_PORT = '3003'` のように指定してください。デフォルトでは、このPCからのみ接続できます。

停止は `docker compose down` です。対局履歴とプロフィールは Docker ボリュームに保存され、通常の停止や再ビルドでは消えません。初回は空のデータベースで起動し、ローカルの既存データは自動移行されません。`docker compose down -v` はボリュームを削除するため、データを残す場合は使わないでください。

### SQLite をブラウザーで編集

管理作業が必要なときだけ、ゲームと同じ SQLite データベースを [sqlite-web](https://github.com/coleifer/sqlite-web) で開けます。PowerShell で管理用パスワードを入力して起動してください。

```powershell
$env:SQLITE_WEB_PASSWORD = Read-Host 'SQLite Web password' -MaskInput
docker compose -f compose.yaml -f compose.sqlite.yaml up --build -d
```

`-MaskInput` は PowerShell 7.2 以降で使えます。それ以外では、Git に含めない `.env` に `SQLITE_WEB_PASSWORD` を設定してください。

[http://localhost:3004](http://localhost:3004) でログインすると、行の閲覧・追加・編集・削除や SQL の実行ができます。ゲームは引き続きポート 3002 です。エディターはこの PC のみに公開されます。直接編集はゲーム側の入力チェックを通らないため、バックアップを取ってから作業してください。

#### デプロイ先で外部から接続する

まず、クラウド側のファイアウォールや Docker の公開ポートに適用されるルールで、TCP 3004 を管理端末の IP アドレスだけに許可します。Linux では Docker が UFW の通常の受信ルールを経由しない場合があるため、許可していない端末から接続できないことを確認してください。

ゲームを起動したときと同じ Compose プロジェクトで、[example.env](./example.env) を `.env` にコピーして、次のように変更します。すでに `.env` がある場合は、必要な項目だけ追加・変更してください。パスワードは実際の強い値に置き換え、`.env` はコミットせず、Linux では `chmod 600 .env` でアクセスを制限します。

```dotenv
SQLITE_WEB_BIND_IP=0.0.0.0
SQLITE_WEB_PORT=3004
SQLITE_WEB_PASSWORD='REPLACE_WITH_A_LONG_RANDOM_PASSWORD'
```

`0.0.0.0` は全 IPv4 インターフェースで待ち受けます。管理用インターフェースがある場合は、その IP アドレスを指定してください。`SQLITE_WEB_BIND_IP` を省略すると従来どおりローカルからのみ接続できます。

```bash
docker compose -f compose.yaml -f compose.sqlite.yaml up -d sqlite-web
```

VPN 経由なら `http://サーバーのVPNアドレス:3004` を開き、設定したパスワードでログインします。インターネット経由では、ファイアウォールだけでは通信が暗号化されないため、HTTPS リバースプロキシを使い、エディターのポートにはプロキシからだけ接続できるようにしてください。パスワードを変更したら、同じ起動コマンドを再実行します。

ゲームを残してエディターだけ停止する場合は、同じパスワード設定で `docker compose -f compose.yaml -f compose.sqlite.yaml stop sqlite-web` を実行します。

## 牌の表面テクスチャ

[public/tile-face.svg](public/tile-face.svg) を自作または利用許諾のある画像で差し替え、そのファイルを含めて配信すると、全プレイヤーに反映されます。初期画像は透明で、従来の牌の色をそのまま表示します。PNG や WebP を使う場合は、画像を `public` に置き、[public/style.css](public/style.css) の `url('./tile-face.svg')` を実際のファイル名に変更してください。

画像は中央を基準に牌の表面を覆います。縦長（幅:高さが約 5:7）で、牌の絵柄が読みやすい淡い画像がおすすめです。牌の文字・模様や伏せ牌の裏面は変わりません。ローカルで差し替えを確認するには `Ctrl+F5` で再読み込みしてください。

萬子の絵柄は [public/texture](public/texture) の `Man1.png`〜`Man9.png` を使用します。赤五萬は `Man5-Dora.png` です。絵柄を変更する場合は同じファイル名で差し替えてください。筒子・索子・字牌の絵柄は従来のSVG描画です。

## Project structure

```
server/
  index.js        WebSocket server + matchmaking (one shared "waiting room" per game mode)
  room.js         Game state machine: turns, calls, scoring, round/game lifecycle
  mahjong.js      Pure game logic: tile decomposition, win checking, yaku/fu/scoring
  bot.js          Simple heuristic AI for empty seats
  *.test.js       node:test suites, one per module (mahjong, room, bot, stats, …)
public/
  index.html      All screens (lobby, table, results) in one page
  script.js       Client state, WebSocket handling, rendering, SVG tile art
  style.css       Styling
  release-notes.js What's New entries; the newest published one is the game's version
  audio/          Music, sound effects, and per-theme voice lines
scripts/
  release-notes.js Drafts and publishes entries in public/release-notes.js (npm run release-notes)
  sync-version.js Keeps package.json's version in sync with the newest release note
```

There is no build step — `public/` is served as static files directly.

## Architecture notes

- **Server owns all game state.** `room.js` is the single source of truth; the client only ever renders whatever `game_state` it's sent and never computes legality itself.
- **`mahjong.js` is pure and stateless.** It has no notion of turn order, sockets, or players — just "given these tiles, is this a win / what yaku / how many points."
- Each client gets its own filtered `game_state` broadcast (own hand visible, opponents' hands sent as bare counts) — see `_sendState` in `room.js`.

## Testing

Tests use Node's built-in test runner (`node:test` + `assert`), so there are no test dependencies. Every `server/*.test.js` file is picked up automatically.

```bash
npm test                # run every suite once
npm run test:watch      # re-run on file changes
npm run test:coverage   # run with a coverage report; fails below 80% line coverage
node --test --test-name-pattern="Pinfu" server/mahjong.test.js   # run matching tests only
```

The suites cover yaku/fu/dora detection (`mahjong.test.js`), payments and round flow on the real `Room` class (`room.test.js`), bot decisions, achievements, stats, economy, friends and history. Tests that touch persistence point `DATA_DIR` at a fresh temp directory, so they never read or write the real database.

**CI:** `.github/workflows/ci.yml` runs `npm ci`, `npm audit --audit-level=high` and `npm run test:coverage` on every push to `master`/`test` and on every pull request.

## Deployment

Configured for [Railway](https://railway.app) (`railway.json`, `Procfile`) — deploys via Nixpacks and runs `npm start`. `PORT` is read from the environment, defaulting to 3000.

## License

MIT — see `package.json`.
