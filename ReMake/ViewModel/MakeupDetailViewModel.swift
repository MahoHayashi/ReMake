//
//  MakeupDetailViewModel.swift
//  ReMake
//
//  Created by maho hayashi on 2026/05/15.
//

import Foundation
import SwiftUI

@MainActor
final class MakeupDetailViewModel: ObservableObject {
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
    }

    @Published var imageIndex = 0
    @Published var selectedItems: [SelectionType: [CosmeticLabelItem]] = [:]

    init(record: MakeupRecord) {
        for selection in SelectionType.allCases {
            let items = record.items(forSlot: selection.rawValue)
            if !items.isEmpty {
                selectedItems[selection] = items.map(CosmeticLabelItem.init(item:))
            }
        }
    }

    func values(for selection: SelectionType) -> [CosmeticLabelItem] {
        selectedItems[selection] ?? []
    }

    func title(for selection: SelectionType) -> String {
        switch selection {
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
}
