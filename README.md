# ReMake

メイク（化粧）を写真とコスメ情報つきで記録・管理・比較できる iOS アプリです。
「使ったコスメを部位ごとに記録し、後から見返したり、複数のメイクを並べて比べたりする」ことを目的としています。

**App Store : https://apps.apple.com/jp/app/re-make/id6747360871**

## 概要

ReMake は次のような流れで使うメイク記録アプリです。

1. **マイコスメを登録** — 楽天市場の商品検索で手持ちのコスメを探し、商品画像つきでカテゴリ別に登録（手入力も可能）
2. **メイクを記録** — 顔・目元の写真を撮り、部位ごとに「どのコスメを使ったか」を登録
3. **一覧・詳細で見返す** — 保存したメイクをグリッド一覧やカード詳細で閲覧。各部位に使ったコスメを商品画像で確認
4. **2つのメイクを比較** — 過去のメイクを2件選んで並べて比較

## 主な機能

- **コスメ管理**
  - 化粧下地・ファンデーション・コンシーラー・チーク・ハイライト・シェーディング・アイシャドウ・アイライナー・マスカラ・カラコン・アイブロウ・リップの11カテゴリに対応
  - カテゴリごとに折りたたみ表示（DisclosureGroup）、スワイプで削除
  - 各コスメの行に楽天の商品画像を表示
- **コスメ検索（楽天市場 商品検索API）**
  - コスメ追加時にキーワード検索し、商品名・価格・画像つきの検索結果から選んで登録
  - 選択した商品の画像URLを保存し、以降の各画面で商品画像として表示
  - 検索に失敗したときは「通信に失敗しました」などユーザー向けの文言だけを表示し、ステータスコードなどの詳細はログにのみ出力
- **メイク記録の作成**
  - 顔イラスト・目元イラスト上の各部位に配置した「＋」ボタンから、登録済みコスメを選択
  - 選択したコスメは商品画像（画像が無い場合は名前）でイラスト上に重ねて表示。部位名とコスメの後ろに白背景を敷いて読みやすくしている
  - 1つの部位に複数のコスメを選択でき、選んだ順に表示
  - 選択済みのコスメをタップすると確認ダイアログが出て、その部位から外せる
  - ベースメイクは「化粧下地・ファンデーション・コンシーラー」をまとめて選択可能
  - 顔全体・目元の写真をカメラで撮影して添付（撮影画像の向きを自動補正）
  - メイクのタイトル・コメント・参考にした記事/動画のURLを記録
  - ナビゲーションバー右上の「完了」ボタンで保存（キーボード表示中も押せる）
- **保存・削除に失敗したとき**
  - 変更を取り消したうえでアラートで知らせ、画面は閉じずに入力内容を残す（メイクの保存・削除、コスメの追加・削除）
- **メイク一覧**
  - 保存済みメイクを2列のカードグリッドで表示
  - カードから詳細画面へ遷移
  - 「比較」「決定」「＋」などのボタンは iOS 26 以降で Liquid Glass 表示
- **メイク詳細**
  - 顔/目元のイラスト・撮影写真を横スワイプで切り替え、各部位に使ったコスメを商品画像つきで重ねて表示
  - 商品画像の下に商品名を省略せずに表示し、ラベルは半透明の白背景でイラストの外側寄りに配置
- **比較モード**
  - 一覧から最大2件を選択し、並べて比較表示（3件目を選ぼうとするとアラート）

## 技術スタック

- **言語**: Swift 5.0
- **UI フレームワーク**: SwiftUI。iOS 26 以降は Liquid Glass（`glassEffect`）に対応し、`#available(iOS 26, *)` で iOS 18 では従来の見た目にフォールバック
- **アーキテクチャ**: MVVM（`@MainActor final class ... : ObservableObject` の ViewModel）
- **データ永続化**: SwiftData（`@Model` / `@Relationship` / `@Query`）。`VersionedSchema` と `SchemaMigrationPlan` でスキーマをバージョン管理し、既存データを移行
- **ネットワーク / API**: 楽天市場 商品検索API を `URLSession` の async/await で呼び出し（バージョン 20260701。2026年新仕様: `openapi.rakuten.co.jp` ドメイン、`applicationId` + `accessKey` + `Origin` ヘッダー）。商品画像は `AsyncImage` で表示
- **カメラ連携**: UIKit の `UIImagePickerController` を `UIViewControllerRepresentable` で SwiftUI に統合
- **画像処理**: Core Image（`CIImage` / `CIContext`）による撮影画像の向き補正
- **テスト**: ユニットテストは swift-testing（`import Testing`）、UI テストは XCTest。SwiftData はメモリ上のコンテナで、楽天APIはプロトコル経由で差し替えた偽物でテスト
- **対象 OS**: iOS 18.5 以上
- **開発環境**: Xcode 26 以降（Liquid Glass の API を使うため iOS 26 SDK が必要）

## プロジェクト構成

SwiftData をベースに、Model / View / ViewModel を分離した MVVM 構成です。
ViewModel は SwiftData を直接クエリせず、View が `@Query` で取得した結果やメソッド引数として
`ModelContext` を受け取ります。外部API（楽天）との通信は Service 層に分け、ViewModel はプロトコル
（`CosmeticSearching`）経由で呼び出すため、テストでは通信を偽物に差し替えられます。

```
ReMake/
├── ReMakeApp.swift                  # アプリのエントリーポイント。最新スキーマと移行手順で ModelContainer を初期化
├── Model/
│   ├── ReMakeSchemaV1.swift         # 移行前のスキーマ（既存データの読み込み用。変更しない）
│   ├── ReMakeSchemaV2.swift         # 現在のスキーマ（使うモデルの一覧と typealias）
│   ├── ReMakeMigrationPlan.swift    # V1 → V2 の移行手順（旧形式の記録を MakeupItem に変換）
│   ├── CosmeticModel.swift          # Cosmetic（コスメ）の @Model 定義
│   ├── MakeupRecordModel.swift      # MakeupRecord（メイク記録）の @Model 定義
│   ├── MakeupItemModel.swift        # MakeupItem（記録とコスメをつなぐ中間モデル）の @Model 定義
│   ├── CosmeticCategory.swift       # コスメのカテゴリ（11種類）の enum
│   └── SelectionType.swift          # メイク記録の部位（リップ・ベースメイクなど）の enum
├── Extension/
│   └── ModelContext+SaveOrRollback.swift # 保存に失敗したら変更を取り消す共通処理
├── Service/
│   ├── APIConfig.swift              # 楽天APIの設定値（applicationId / accessKey 等）※ .gitignore 対象
│   ├── APIConfig.swift.example      # APIConfig.swift のテンプレート（クローン時にコピーして使う）
│   ├── CosmeticSearching.swift      # コスメ検索のプロトコル（テストで偽物に差し替えるため）
│   └── RakutenCosmeticAPI.swift     # 楽天市場 商品検索API のネットワーク層
├── View/
│   ├── MainTabView.swift            # 「メイク一覧」「コスメ一覧」のタブ切り替え
│   ├── InputCosmeView.swift         # コスメ管理画面（楽天検索つきの追加シートを含む）
│   ├── InputMakeupView.swift        # メイク記録の作成画面（中核）
│   ├── MakeupDetailView.swift       # 保存済みメイクの詳細表示画面（閲覧専用）
│   ├── CompareMakeupView.swift      # 2件のメイクを並べて比較する画面
│   ├── SavedMakeListView.swift      # メイク一覧（グリッド表示・比較モードの起点）
│   └── Components/
│       ├── ImagePaper.swift         # 横スワイプ画像ビューア（ImagePager）共通部品
│       ├── CosmeticOverlayLabel.swift # イラストに重ねる部位ラベル＋選択コスメ表示（画像/テキスト・白背景・商品名）の共通部品
│       ├── GlassButtonBackground.swift # ボタン背景の共通部品（iOS 26 以降は Liquid Glass、それ以前は単色）
│       └── Camera.swift             # カメラ機能（UIImagePickerController 連携・向き補正）
└── ViewModel/
    ├── InputCosmeViewModel.swift    # コスメの追加・削除・カテゴリ別整理
    ├── SearchCosmeticViewModel.swift # 楽天APIでのコスメ検索（検索・読み込み状態・エラー管理）
    ├── InputMakeupViewModel.swift   # メイク記録の作成・コスメ選択・保存
    ├── MakeupDetailViewModel.swift  # 保存済みメイクの表示用データ変換
    ├── SavedMakeListViewModel.swift # 一覧・比較モード・選択状態の管理
    └── CameraLaunchViewModel.swift  # カメラ起動状態と撮影画像の受け渡し
```

### データモデル

メイク記録とコスメは、中間モデル `MakeupItem` を通して `@Relationship` でつながっています。

```mermaid
erDiagram
    MakeupRecord ||--o{ MakeupItem : "使ったコスメ（記録を削除すると一緒に削除）"
    Cosmetic |o--o{ MakeupItem : "参照（コスメを削除すると参照だけ外れる）"
    MakeupRecord {
        UUID id
        String name
        String comment
        String url
        Data faceImageData
        Data eyeImageData
    }
    MakeupItem {
        UUID id
        String slot "部位（SelectionType）"
        Int order "部位の中で選んだ順"
        String name "保存した時点のコスメ名"
    }
    Cosmetic {
        UUID id
        String brand
        String product
        String color
        String category "CosmeticCategory"
        String imageURL
    }
```

- **`Cosmetic`** — 登録したコスメ。`category` は `CosmeticCategory` enum の値（"化粧下地" など）を文字列で保存しています。`imageURL` は楽天検索から登録した場合の商品画像URL（手入力時は `nil`）。表示名 `listProduct` は `brand product color` を空要素を除いて連結したものです。
- **`MakeupRecord`** — 1つのメイク記録（タイトル・コメント・参考URL・顔/目元の写真）。使ったコスメは `items`（`MakeupItem` の配列）で持ちます。
- **`MakeupItem`** — 「この記録の、この部位で、このコスメを使った」を表す中間モデル。
  - `slot`：部位（`SelectionType` の値。例: `lip`、`base`）
  - `order`：部位の中で選んだ順番。SwiftData の to-many の配列は順番が保証されないため、表示するときは `order` で並べ直す
  - `name`：保存した時点のコスメ名。コスメが削除されたあとも、記録にはこの名前で表示する

**削除ルール**

| 削除したもの | どうなるか |
|---|---|
| メイク記録 | その記録の `MakeupItem` も一緒に削除（`.cascade`） |
| コスメ | `MakeupItem` の参照だけが外れ（`.nullify`）、記録には保存時の名前で残る |

**スキーマのバージョン管理と移行**

以前（V1）は、メイク記録に使ったコスメの名前を `", "` 区切りの文字列で保存していました
（`selectedItems: [String: String]`）。これを、コスメを直接参照する今の形（V2）に変えるため、
`VersionedSchema` でスキーマをバージョン管理し、`SchemaMigrationPlan` で既存データを移行しています。

- 移行前に古い `selectedItems` を読み出しておき、移行後に名前が一致するコスメを探して `MakeupItem` を作り直す
- 一致するコスメが見つからない名前も、記録から消えないよう名前だけの `MakeupItem` として残す

## ビルド・実行・テスト

Xcode で `ReMake.xcodeproj` を開き、実機または iOS 18.5 以上のシミュレータを選択して Run（⌘R）で実行できます。
コマンドラインからは `xcodebuild`（スキーム: `ReMake`）を使います。

> **楽天APIの設定**: コスメ検索を使うには楽天ウェブサービス（https://webservice.rakuten.co.jp/ ）で
> `applicationId` と `accessKey` を発行し、設定ファイルに記入する必要があります。
> `APIConfig.swift` は秘密情報を含むため `.gitignore` 対象です。クローン後に
> `ReMake/Service/APIConfig.swift.example` を `APIConfig.swift` にコピーし、自分の値を設定してください。
> 未設定でもアプリ自体はビルド・起動でき、検索を実行したときにエラーメッセージが表示されます。
> ユニットテストは楽天APIを偽物に差し替えるので、未設定でも実行できます。

```bash
# ビルド
xcodebuild -project ReMake.xcodeproj -scheme ReMake \
  -destination 'platform=iOS Simulator,name=iPhone 16,OS=18.5' build

# テスト（ユニット + UI）
xcodebuild -project ReMake.xcodeproj -scheme ReMake \
  -destination 'platform=iOS Simulator,name=iPhone 16,OS=18.5' test

# ユニットテストだけ
xcodebuild -project ReMake.xcodeproj -scheme ReMake \
  -destination 'platform=iOS Simulator,name=iPhone 16,OS=18.5' test -only-testing:ReMakeTests
```

> シミュレータの OS が 18.5 未満だと、対象 OS（18.5 以上）に届かずビルドに失敗します。

> カメラ機能は実機でのみ動作します（シミュレータではカメラを利用できません）。
>
> Liquid Glass の見た目は iOS 26 以降のシミュレータ・実機で確認できます。iOS 18.5 では従来のデザインで表示されます。

## ポートフォリオ

<table>
  <tr>
    <td><img src="docs/portfolio/page-09.jpg" width="400" alt="ポートフォリオ 9ページ目"></td>
    <td><img src="docs/portfolio/page-11.jpg" width="400" alt="ポートフォリオ 11ページ目"></td>
  </tr>
  <tr>
    <td><img src="docs/portfolio/page-12.jpg" width="400" alt="ポートフォリオ 12ページ目"></td>
    <td><img src="docs/portfolio/page-13.jpg" width="400" alt="ポートフォリオ 13ページ目"></td>
  </tr>
  <tr>
    <td><img src="docs/portfolio/page-14.jpg" width="400" alt="ポートフォリオ 14ページ目"></td>
    <td><img src="docs/portfolio/page-15.jpg" width="400" alt="ポートフォリオ 15ページ目"></td>
  </tr>
  <tr>
    <td><img src="docs/portfolio/page-16.jpg" width="400" alt="ポートフォリオ 16ページ目"></td>
    <td><img src="docs/portfolio/page-18.jpg" width="400" alt="ポートフォリオ 18ページ目"></td>
  </tr>
</table>
