# JumpOn 2: Event Horizon — App Store Metadata

申請用メタデータ一式。App Store Connect に転記する。  
Bundle ID / バージョンは `project.yml` と一致させること。

## 基本情報

| 項目 | 値 |
| --- | --- |
| アプリ名（日本語） | JumpOn 2 |
| アプリ名（英語） | JumpOn 2 |
| サブタイトル（日本語） | 地上から宇宙の果てまで跳べ |
| サブタイトル（英語） | Bounce to the edge of space |
| Bundle ID | `com.fumiakiMogi777.JumpOn2` |
| SKU | `jumpon2-event-horizon` |
| バージョン | 1.0.0 |
| ビルド | 1 |
| プライマリ言語 | Japanese |
| カテゴリ（プライマリ） | Games / Casual |
| カテゴリ（セカンダリ） | Games / Simulation |
| 対象 | iPhone（iOS 17.0 以降）、縦画面のみ |
| 価格 | 無料 |
| App内課金 | なし |
| 広告 | なし |
| 著作権 | 2026 GiveTex |
| 暗号化 | 独自暗号化なし（`ITSAppUsesNonExemptEncryption = NO`） |

## URL

| 項目 | URL |
| --- | --- |
| サポート URL | https://givetex.org/apps/jumpon2/support |
| プライバシーポリシー URL | https://givetex.org/apps/jumpon2/privacy |
| マーケティング URL | https://givetex.org/apps/jumpon2/ |
| 問い合わせ | https://givetex.org/contact/ |

サポート／プライバシーページは公開済み。ただし現行コピーは「進行はアプリを閉じるとリセット」と書いている。本ビルドでは端末内に進行を保存するため、公開前にサイト文言を更新すること。

## キーワード

App Store のキーワード欄は 100 文字以内。カンマ区切り、カンマ後のスペースなし。

**日本語（App Store 日本語ローカリゼーション）**

```
ジャンプ,トランポリン,物理,宇宙,棒人間,カジュアル,高度,マイルストーン,相対論
```

**英語**

```
jump,trampoline,physics,universe,stickman,casual,altitude,space,relativity
```

## プロモーションテキスト

**日本語**（170文字以内）

```
タイミングよくタップして、棒人間を地上から観測可能な宇宙の果てまで送り出そう。高度が上がるほど重力も空気抵抗も変わる。自己ベストと The Lab の強化は端末に保存されます。
```

**英語**

```
Tap in time and launch a stickman from the ground to the edge of the universe. Gravity and drag change with altitude. Best height and Lab upgrades stay on device.
```

## 説明文

### 日本語

```
JumpOn 2: Event Horizon は、トランポリンで跳ねる棒人間を、地上 0 m から観測可能な宇宙の果て（約 138 億光年）まで送り出す物理ジャンプゲームです。

■ 遊び方
・トランポリンが沈み切った瞬間にタップすると PERFECT。打ち上げが大きく伸びます。
・高度が上がるほど重力は弱まり、空気抵抗は薄くなります。
・光速に近づくと時間が伸び、タップの窓が狭くなります。

■ マイルストーン
東京タワー、エベレスト、カーマン・ライン、月、1天文単位、1光年、アンドロメダなど、高度ごとの到達点が用意されています。突破した記録は端末に残ります。

■ The Lab
上空で集めた Dark Matter を使い、棒人間を改造できます。空気抵抗を減らす、バネを強くする、重力を弱める——効果は走りの物理にそのまま反映されます。

■ 進行の保存
自己ベスト高度、解除したマイルストーン、Dark Matter、The Lab の強化は、この iPhone の中にだけ保存されます。アカウント登録はありません。The Lab の「RESET PROGRESS」から、確認のうえ進行を初期化できます。

■ そのほか
・広告なし、課金なし
・ハプティクスは対応端末でのみ動作します（シミュレータや一部 iPad では無音で進行します）
・縦画面、オフラインでプレイ可能

開発: GiveTex
サポート: https://givetex.org/apps/jumpon2/support
```

### English

```
JumpOn 2: Event Horizon is a physics jumper. Bounce a stickman on a trampoline from ground level to the edge of the observable universe, about 13.8 billion light-years away.

HOW TO PLAY
• Tap when the trampoline is fully compressed for a PERFECT launch.
• Gravity weakens and air drag thins as you climb.
• Near light speed, time stretches and the tap window shrinks.

MILESTONES
Pass Tokyo Tower, Everest, the Kármán line, the Moon, 1 AU, 1 light-year, Andromeda, and more. Unlocked milestones stay on this device.

THE LAB
Spend Dark Matter collected at altitude to mutate the stickman: less drag, stronger springs, weaker gravity. Upgrades feed straight into the physics.

PROGRESS
Best altitude, unlocked milestones, Dark Matter, and Lab upgrades are stored only on this iPhone. No account is required. Use RESET PROGRESS in The Lab to erase local progress after a confirmation.

ALSO
• No ads and no in-app purchases
• Haptics play only on devices with a Taptic Engine; Simulator and devices without haptics continue silently
• Portrait orientation, playable offline

Developer: GiveTex
Support: https://givetex.org/apps/jumpon2/support
```

## App Privacy（栄養ラベル）

**Data Not Collected（データを収集していない）**

理由:
- アカウント、解析 SDK、広告 SDK、独自サーバー通信はない
- 進行状況は UserDefaults により端末内にのみ保存する
- トラッキングなし（`NSPrivacyTracking = false`）
- 収集データタイプは空（`NSPrivacyCollectedDataTypes` は空配列）

Privacy Manifest（`JumpOn2/Sources/PrivacyInfo.xcprivacy`）:
- `NSPrivacyAccessedAPICategoryUserDefaults` / 理由 `CA92.1`（アプリ自身の UserDefaults へのアクセス）

申告時の注意:
- 「Data Not Collected」を選ぶ
- トラッキング「いいえ」
- 第三者パートナーによる収集「いいえ」

## 年齢制限（目安）

4+。暴力・ギャンブル・成人向け表現なし。物理ジョークとマイルストーンの軽いユーモアのみ。最終判断は App Store Connect の質問票に従う。

## App Review メモ

```
JumpOn 2: Event Horizon is a free, offline iPhone game. No login, no ads, no in-app purchases, and no network APIs.

How to review:
1. Launch the app. Tap TAP TO BEGIN.
2. The stickman drops onto a trampoline. Tap when the trampoline is fully bent to jump higher.
3. Altitude milestones appear as banners. Dark Matter accumulates above 100 km.
4. Tap the flask icon to open The Lab and spend Dark Matter on upgrades.
5. Pause, then QUIT, returns to the title screen. Best altitude is shown on the title screen after a run.
6. Progress (best altitude, milestones, Dark Matter, Lab upgrades) is stored locally with UserDefaults and survives relaunch.
7. The Lab includes RESET PROGRESS with a confirmation alert.

Haptics: CoreHaptics is used on devices that support it. On Simulator and devices without a Taptic Engine the game continues with haptics disabled.

Encryption: the app uses only standard HTTPS if the user opens a support link from outside the app; the binary itself does not implement custom encryption. ITSAppUsesNonExemptEncryption is NO.

Contact: https://givetex.org/apps/jumpon2/support
Privacy: https://givetex.org/apps/jumpon2/privacy
```

## スクリーンショット

- 必須: 6.9インチ iPhone（例: iPhone 16 Pro Max / 15 Pro Max 系シミュレータ）
- 推奨カット:
  1. タイトル画面（BEST 表示があればなお良い）
  2. 低高度のジャンプ中 HUD
  3. マイルストーン到達バナー
  4. The Lab
  5. 宇宙フェーズ（星空）
- 縦画面。ステータスバーは非表示設定。

## 審査前チェックリスト

- [ ] `xcodegen generate` 後、実機またはシミュレータで起動
- [ ] 進行がアプリ再起動後も残る
- [ ] The Lab の RESET PROGRESS で初期化できる
- [ ] アイコンが本番アート（1024×1024、アルファなし）
- [ ] サポート URL / プライバシー URL が開ける
- [ ] サイトの「進行はリセット」文言を保存ありに更新
- [ ] App Privacy を Data Not Collected で提出
- [ ] 6.9インチのスクリーンショットをアップロード
