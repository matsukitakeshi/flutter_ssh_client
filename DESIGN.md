# SSH Client App — 設計ドキュメント

## 概要

dartssh2 + xterm.dart を使ったモバイル向け SSH クライアント。
Android / iOS 両対応、ミニマムな機能から段階的に拡張する。

---

## フェーズ構成

### Phase 1 — ミニマム MVP（現在ターゲット）

基本的な SSH 接続とターミナル操作が完結することを目標とする。

| # | 機能 | 状態 |
|---|------|------|
| 1-1 | ホスト一覧（追加 / 編集 / 削除） | ✅ 実装済 |
| 1-2 | パスワード認証 | ✅ 実装済 |
| 1-3 | 公開鍵認証（PEM 貼り付け） | ✅ 実装済 |
| 1-4 | SSH シェル接続・ターミナル表示 | ✅ 実装済 |
| 1-5 | known_hosts によるホスト鍵検証 | ✅ 実装済 |
| 1-6 | モバイル向けキーボードツールバー | ✅ 実装済 |
| 1-7 | ターミナルリサイズ（キーボード連動） | ✅ 実装済 |
| 1-8 | ターミナル内コピー＆ペースト | ✅ 実装済 |

#### 1-6 モバイル向けキーボードツールバー

スマホキーボードにない特殊キーを補う横スクロールバー。

必要キー候補:
- `ESC` `Tab` `Ctrl` — シェル操作の基本
- `↑` `↓` `←` `→` — カーソル移動・コマンド履歴
- `|` `` ` `` `~` — パイプ・パス入力

実装方針:
- `TerminalScreen` の `TerminalView` 下部に固定配置
- `Ctrl` はトグルボタン（ON 中に文字を押すと Ctrl+X を送信）
- `KeyboardVisibilityBuilder` でキーボード表示時のみ表示

#### 1-7 ターミナルリサイズ

- `TerminalView` の `onResize` コールバックで `SshSession.resize()` を呼ぶ
- `MediaQuery` でキーボード高さを検知して `TerminalView` の高さを調整

#### 1-8 コピー＆ペースト

- 長押しでターミナル上のテキスト選択 → システムのコピーメニュー
- `Clipboard.getData` で貼り付け（ツールバーにペーストボタンも配置）
- xterm の `TerminalController.setSelection` / `onSelectionChanged` を利用

---

### Phase 2 — 利便性向上

| # | 機能 | 概要 |
|---|------|------|
| 2-1 | マルチセッション（タブ） | 複数のホストに同時接続、タブで切り替え |
| 2-2 | セッション維持（バックグラウンド継続） | アプリをバックにしても切断しない |
| 2-3 | SSH Agent 転送 | ローカルの鍵をリモートで使えるようにする |
| 2-4 | 鍵ファイルインポート | ファイルピッカーで `.pem` / `.key` を読み込む |
| 2-5 | 接続プロファイルのエクスポート / インポート | JSON でバックアップ・移行 |
| 2-6 | ポートフォワーディング設定 | Local / Remote トンネルの設定 UI |

---

### Phase 3 — 高機能化

| # | 機能 | 概要 |
|---|------|------|
| 3-1 | SFTP ファイルブラウザ | リモートのファイル一覧・ダウンロード・アップロード |
| 3-2 | スニペット（よく使うコマンド登録） | ワンタップでコマンド送信 |
| 3-3 | テーマ設定 | ターミナルの配色・フォント選択 |
| 3-4 | ウィジェット / ショートカット | ホーム画面から直接接続 |

---

## アーキテクチャ

```
lib/
├── main.dart
├── models/
│   └── host_config.dart          # ホスト設定（認証方式含む）
├── services/
│   ├── ssh_service.dart          # dartssh2 ラッパー・接続管理
│   ├── storage_service.dart      # SharedPreferences + FlutterSecureStorage
│   └── known_hosts_service.dart  # ホスト鍵の検証・信頼登録
├── screens/
│   ├── host_list_screen.dart     # ホスト一覧
│   ├── host_edit_screen.dart     # ホスト追加 / 編集
│   └── terminal_screen.dart      # ターミナル画面
└── widgets/
    ├── fingerprint_dialog.dart   # ホスト鍵確認ダイアログ
    └── terminal_keyboard_bar.dart  # (Phase 1-6) モバイル補助キーバー
```

### データフロー

```
HostListScreen
  → HostEditScreen（ホスト設定を StorageService に保存）
  → TerminalScreen
       ├── SshService.connect()  → SshSession
       ├── SshSession.stdout  →  Terminal.write()  →  TerminalView 表示
       └── Terminal.onOutput  →  SshSession.write()  →  リモートへ送信
```

---

## 技術スタック

| 用途 | パッケージ |
|------|-----------|
| SSH 接続 | `dartssh2` |
| ターミナルエミュレータ | `xterm` 4.x |
| 認証情報の安全な保存 | `flutter_secure_storage` |
| 設定の永続化 | `shared_preferences` |
| 状態管理 | `provider` |
| UUID 生成 | `uuid` |

---

## Phase 1 残タスク 詳細

### タスク A: キーボードツールバー (`terminal_keyboard_bar.dart`)

```
[ESC] [Tab] [Ctrl] [|] [`] [~] [↑] [↓] [←] [→] [Paste]
```

- `Ctrl` はステートフルトグル。ON 時は次の1文字入力で `\x01`〜`\x1a` を送信
- 矢印キーは ANSI エスケープシーケンスを直接送信
  - ↑: `\x1b[A`  ↓: `\x1b[B`  →: `\x1b[C`  ←: `\x1b[D`

### タスク B: ターミナルリサイズ

- `TerminalView(onResize: (w, h) => _session?.resize(w, h))`
- `Scaffold` の `resizeToAvoidBottomInset: true` でキーボード表示時に自動リサイズ

### タスク C: コピー＆ペースト

- `TerminalController` の選択状態を監視 → `Clipboard.setData`
- ツールバーの `[Paste]` ボタン → `Clipboard.getData` → `_session?.write()`
