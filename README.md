# Flutter SSH Client

Android / iOS 向けの SSH クライアントアプリ。

## 開発環境

Docker のみあれば動く（Flutter / Android SDK のホストインストール不要）。

### イメージのビルド（初回のみ）

```bash
docker compose -f docker/docker-compose.yml build
```

### APK ビルド

```bash
# デバッグ
docker compose -f docker/docker-compose.yml run --rm flutter flutter build apk --debug

# リリース
docker compose -f docker/docker-compose.yml run --rm flutter flutter build apk --release
```

出力先: `build/app/outputs/flutter-apk/`

### その他のコマンド例

```bash
docker compose -f docker/docker-compose.yml run --rm flutter flutter analyze
docker compose -f docker/docker-compose.yml run --rm flutter flutter test
```

## デプロイ

ビルドした APK を USB 経由でインストール:

```bash
adb install build/app/outputs/flutter-apk/app-debug.apk
```

Google Play に出す場合は App Bundle を使う:

```bash
docker compose -f docker/docker-compose.yml run --rm flutter flutter build appbundle --release
```

> リリースビルドには署名キー（`android/key.properties` + `upload-keystore.jks`）が必要。
