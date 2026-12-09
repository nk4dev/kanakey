# KanaKey

**KanaKey** は、**Meta Quest 3S**（Meta Horizon OS）向けに設計された、軽量・スタンドアロン動作の日本語入力（IME）2Dパネルアプリです。Flutter で構築されており、**VRChat** などの没入型 VR アプリの隣に 2D パネルとして浮かべて配置することで、**ハンドトラッキング／コントローラー操作** と **Bluetooth 物理キーボード** の両方から快適に日本語を入力・送信できます。

EN Readme: docs/en/README-en.md

## 主な特徴

* **デュアル入力モード（ハンドトラッキング ＆ 物理キーボード両対応）:**
  * **ソフトウェアキーボード:** 空間上でのピンチ・ダイレクトタッチ操作でも誤タップしにくい大きめのキーサイズ（高さ `48dp〜56dp`）を採用。**QWERTY配列** と **12キー（テンキー）配列** の切り替えに対応しています。
  * **自動コンパクト表示（短冊モード）:** Bluetooth 物理キーボードからのキー入力を自動検知し、ソフトウェアキーボード部分を折りたたんでスリムな変換候補バーだけの「短冊」表示に切り替えます。VRChat の視界を妨げず快適に入力できます。
* **ローマ字かな漢字変換:**
  * 促音（「っ」）・撥音（「ん」）・拗音に対応した内蔵のローマ字かな変換ステートマシンと、Google 日本語入力 CGI API によるリアルタイム漢字変換候補の取得に対応しています。
* **VRChat とのシームレスな連携:**
  * **UDP OSC チャットボックス直接送信:** 外部ライブラリ不要の自前 OSC パケットビルダーにより、確定したテキストを VRChat の頭上チャットボックス（`127.0.0.1:9000` `/chatbox/input`）へ即座に送信します。
  * **クリップボード自動コピー:** 送信と同時に Android のシステムクリップボードにもテキストをコピーするため、VRChat 内のワールド検索欄や入力フォームへそのまま貼り付けられます。
* **外部パッケージ非依存の軽量設計:** Dart / Flutter の標準ライブラリ（`dart:io`、`dart:convert`、`dart:typed_data`）のみでコア機能を実装しており、高速なビルドと最小限の APK サイズを実現しています。

## 動作要件

* **ヘッドセット:** **開発者モード** を有効にした Meta Quest 3S（または Meta Horizon OS 搭載の互換 Meta Quest デバイス）
* **開発環境（ソースからビルドする場合）:**
  * Flutter SDK（`stable` チャンネル）
  * Android SDK（`platform-tools` / `adb` および `cmdline-tools`）
  * USB-C ケーブル、または同一ローカルネットワーク上のワイヤレス ADB 接続

## セットアップとインストール

### 1. Meta Quest 3S の開発者モードを有効にする

1. [Meta Horizon Developer Dashboard](https://developer.oculus.com/manage/organizations/create/) にアクセスし、開発者組織（Organization）を作成します。
2. スマートフォンの **Meta Horizon** アプリを開き、**メニュー > デバイス > Quest 3S > ヘッドセットの設定 > 開発者モード** を **オン** にします。
3. Quest 3S 本体を再起動します。

### 2. クローンとビルド

```bash
# リポジトリをクローン
git clone https://github.com/nknighta/kanakey.git
cd kanakey

# ADB で Quest 3S の認識を確認
adb devices
flutter devices

# リリースモードでビルドして Quest 3S 実機で起動
flutter run --release
```

*(任意)* サイドロード用の単体 APK をビルドする場合：

```bash
flutter build apk --release
# 出力先: build/app/outputs/flutter-apk/app-release.apk
```

## VRChat での使い方

1. Meta Quest 3S で **VRChat** を起動します。
2. VRChat のアクションメニューを開き、**Options > OSC > Enabled** をオンにします。
3. **Meta ボタン** を押してユニバーサルメニューを開き、**アプリライブラリ > 提供元不明** から **KanaKey** を起動します。
4. KanaKey の 2D パネルを VRChat ウィンドウの横や下など見やすい位置に配置します。
5. ハンドトラッキングのピンチ操作または接続した Bluetooth キーボードで文字を入力し、変換候補を選んで **送信** アイコンをタップします：
   * OSC 経由で VRChat の頭上チャットボックスに即座にメッセージが表示されます。
   * 同時にクリップボードにもコピーされているため、ワールド検索欄などにも貼り付け可能です。

## プロジェクト構成

* `lib/` — Flutter / Dart ソースコード（UI パネル、ローマ字変換ステートマシン、Google IME API クライアント、UDP OSC パケットビルダー）
* `android/` — Android プラットフォーム設定（`resizeableActivity="true"` および `INTERNET` 権限を設定済みの `AndroidManifest.xml` など）
* `docs/ai/` — AI 開発支援向けの設計メモ、UI モック仕様、環境構築ナレッジなどのコンテキスト資料
* `AGENTS.md` — 本リポジトリで作業する AI コーディングエージェント向けのガイドライン・開発規約

## ロードマップ

* [ ] `SKK-JISYO.L` 辞書アセットを用いた完全オフライン漢字変換のサポート
* [ ] 入力中に VRChat の頭上へタイピングインジケーター（`/chatbox/typing`）を送信する機能
* [ ] `shared_preferences` によるユーザー辞書・定型文プリセットの保存機能
* [ ] 12キー（テンキー）配列でのフリック入力ジェスチャー対応

## ライセンス

このプロジェクトは MIT ライセンスのもとで公開されています。詳細は [LICENSE](LICENSE) ファイルをご覧ください。
