//
//  SelectionType.swift
//  ReMake
//
//  メイク記録の「枠」（リップ・ベースメイクなど）（Issue #47）。
//  メイク入力・詳細・比較の3画面で共通して使う。
//
//  ⚠️ rawValue は保存済みの `MakeupItem.slot` のキーなので変更しないこと。
//     変えると、保存済みの記録のその枠が表示されなくなる。
//

import Foundation

enum SelectionType: String, CaseIterable {
    case eye
    case lip
    case highlight
    case eyebrow
    case base
    case cheek
    case mascara
    case eyeshadow
    case eyeliner
    case colorlense

    /// 画面に表示する見出し（3画面共通）
    var title: String {
        switch self {
        case .eye:
            return "アイ"
        case .lip:
            return "リップ"
        case .highlight:
            return "ハイライト・シェーディング"
        case .eyebrow:
            return "アイブロウ"
        case .base:
            return "ベースメイク"
        case .cheek:
            return "チーク"
        case .mascara:
            return "マスカラ"
        case .eyeshadow:
            return "アイシャドウ"
        case .eyeliner:
            return "アイライン"
        case .colorlense:
            return "カラコン"
        }
    }

    /// この枠のピッカーで選べるコスメのカテゴリ。
    /// ベースだけは化粧下地・ファンデーション・コンシーラーの3カテゴリにまたがる。
    var categories: [CosmeticCategory] {
        switch self {
        case .eye:
            // 画面からは使っていない枠。対応するカテゴリが無いので何も選べない。
            return []
        case .lip:
            return [.lip]
        case .highlight:
            return [.highlight]
        case .eyebrow:
            return [.eyebrow]
        case .base:
            return [.primer, .foundation, .concealer]
        case .cheek:
            return [.cheek]
        case .mascara:
            return [.mascara]
        case .eyeshadow:
            return [.eyeshadow]
        case .eyeliner:
            return [.eyeliner]
        case .colorlense:
            return [.colorContact]
        }
    }
}
