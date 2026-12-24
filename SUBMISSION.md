# JumpOn 2: Event Horizon — 申請前チェック

状態: 申請直前の準備まで（2026-12-24, Claude）。**このブランチはまだXcodeでビルドしていません。**

## このブランチで直したこと
- SwiftPMのライブラリ（Package.swift）のままだとiPhoneアプリとしてビルド・申請できないため、XcodeGen の project.yml でアプリターゲットに作り替え（Package.swiftは削除）
- 仮アプリアイコン（1024px）と PrivacyInfo.xcprivacy を追加
- Info.plistは自動生成（表示名 JumpOn 2、縦固定、暗号化申告 NO、ゲームカテゴリ）
- Swiftのコードは変更していません

## Xcodeでのビルド手順
1. `git clone https://github.com/Ben-Kei-create/jumponVer2.git && cd jumponVer2 && git checkout claude/submission-prep`（既にあるなら `git fetch && git checkout claude/submission-prep`）
2. xcodegen generate
3. `open JumpOn2.xcodeproj` → 実機かシミュレータで起動確認
4. 確認点：
- タイトル→タップで開始、トランポリンでのジャンプ、マイルストーン表示、ゲームオーバー画面の共有ボタン、The Lab
- 実機でハプティクスが動くか（CoreHaptics）
- UniverseData.json が読み込まれてマイルストーンが出るか
5. Product > Archive → Distribute（バージョン 1.0.0 / ビルド 1、Bundle ID `com.fumiakiMogi777.JumpOn2`）

## 本人の作業として残っているもの
- App Store Connect でアプリ登録（Bundle ID 上記）
- サポートURL・プライバシーポリシーURL（GiveTeX に /apps/jumpon2/ のページ案を別ブランチで用意、公開は確認後）
- スクリーンショット（6.9インチ）
- アイコンは仮（絵文字ベース）。差し替え先は JumpOn2/Sources/Assets.xcassets/AppIcon.appiconset
- 進行状況は保存されない作りです（毎回最初から）。そのままで良いか確認
- Appのプライバシー：データ収集なし
