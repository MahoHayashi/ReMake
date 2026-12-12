//
//  CosmeticCategory.swift
//  ReMake
//
//  コスメのカテゴリ（Issue #44）。
//  カテゴリはアプリ側で固定なので、@Model ではなく enum で持つ。
//
//  ⚠️ rawValue は保存済みの `Cosmetic.category`（String）と一致させる必要があるので変更しないこと。
//     変えると、保存済みのコスメがどのカテゴリにも入らなくなる。
//

import Foundation

enum CosmeticCategory: String, CaseIterable, Identifiable {
    // 宣言順がコスメ管理画面・カテゴリ選択での並び順になる
    case primer = "化粧下地"
    case foundation = "ファンデーション"
    case concealer = "コンシーラー"
    case cheek = "チーク"
    case highlight = "ハイライト・シェーディング"
    case eyeshadow = "アイシャドウ"
    case eyeliner = "アイライナー"
    case mascara = "マスカラ"
    case colorContact = "カラコン"
    case eyebrow = "アイブロウ"
    case lip = "リップ"

    var id: String { rawValue }

    /// 画面に表示する名前
    var title: String { rawValue }
}

extension Cosmetic {
    /// `category`（String）を `CosmeticCategory` に変換したもの。
    /// 一覧にない文字列が保存されていた場合は nil。
    /// スキーマは変えずに済むよう、保存する値は今までどおり `category` の String のまま。
    var categoryKind: CosmeticCategory? {
        CosmeticCategory(rawValue: category)
    }
}
