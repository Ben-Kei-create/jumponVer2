# JumpOn 2: Event Horizon — 申請前チェック

状態: App Store 申請用のコード準備まで（進行保存・本番アイコン・メタデータ）。**このブランチはまだ Mac の Xcode でビルドしていません。**

## このブランチで直したこと
- 起動のたびに消えていた進行を、バージョン付きキー `jumpon2.progress.v1` の UserDefaults に保存
  - 自己ベスト高度
  - 解除済みマイルストーン
  - Dark Matter と The Lab の強化
- 壊れた保存データは安全に捨てて初期状態から再開
- The Lab に確認付き「RESET PROGRESS」を追加。タイトル画面に BEST を表示
- `PrivacyInfo.xcprivacy` に `NSPrivacyAccessedAPICategoryUserDefaults`（理由 `CA92.1`）を宣言
- 仮アイコンを本番アート `AppIcon-1024.png`（1024×1024 RGB、アルファなし）に差し替え
- CoreHaptics は非対応端末（シミュレータ、ハプティクスなしの iPad など）でエンジンを作らず、再生も no-op
- `project.yml` に縦画面フルスクリーン指定を追加。Bundle ID は `com.fumiakiMogi777.JumpOn2`
- 申請用メタデータを `AppStore_Metadata.md` にまとめた

## Mac / Xcode での残作業
1. この PR ブランチを取得する  
   `git fetch && git checkout cursor/jumpon2-app-store-prep-4b47`
2. `xcodegen generate`
3. `open JumpOn2.xcodeproj` → 実機かシミュレータで起動確認
4. 確認点：
   - タイトル → タップで開始、トランポリンでのジャンプ、マイルストーン表示、The Lab
   - 一度遊んでアプリを終了し、再起動後に BEST / Dark Matter / Lab 強化 / マイルストーンが残ること
   - The Lab の RESET PROGRESS で確認ダイアログのあと初期化されること
   - 実機でハプティクスが動くこと。シミュレータではクラッシュせず無音で進むこと
   - UniverseData.json が読み込まれてマイルストーンが出ること
   - ホーム画面アイコンが本番アートであること
5. 6.9インチ iPhone シミュレータでスクリーンショットを撮る（タイトル、プレイ中、マイルストーン、The Lab、宇宙フェーズ）
6. Product > Archive → Distribute（バージョン 1.0.0 / ビルド 1、Bundle ID `com.fumiakiMogi777.JumpOn2`）
7. App Store Connect に `AppStore_Metadata.md` の文言・URL・「データ収集なし」を転記してアップロード

## 本人の作業として残っているもの
- App Store Connect でアプリ登録（Bundle ID 上記）
- サポート URL: https://givetex.org/apps/jumpon2/support
- プライバシーポリシー URL: https://givetex.org/apps/jumpon2/privacy
- 上記ページの「進行はアプリを閉じるとリセットされます」を、端末内保存の説明に更新
- 6.9インチのスクリーンショット
- App のプライバシー：データ収集なし
