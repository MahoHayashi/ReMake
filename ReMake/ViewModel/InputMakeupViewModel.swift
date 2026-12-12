//
//  InputMakeupViewModel.swift
//  ReMake
//
//  Created by maho hayashi on 2026/05/15.
//

import Foundation
import SwiftUI
import SwiftData

@MainActor
final class InputMakeupViewModel: ObservableObject {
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

    @Published var makeName = ""
    @Published var comment = ""
    @Published var urlComment = ""
    @Published var imageIndex = 0
    @Published var showAlert = false
    @Published var showPickerSheet = false
    @Published var sheetTitle = ""
    @Published var currentSelection: SelectionType?
    /// 枠ごとに選んだコスメ（選んだ順）。名前の文字列ではなく Cosmetic そのものを持つ。
    @Published var selectedItemLists: [SelectionType: [Cosmetic]] = [:]
    @Published var tempFaceImageData: Data?
    @Published var tempEyeImageData: Data?

    /// ピッカーで今選ばれているコスメ（「完了」を押すまでは selectedItemLists に入らない）
    private var selectedValues: [SelectionType: Cosmetic] = [:]

    /// 今開いている枠で選べるコスメ。登録が無ければ空配列。
    func pickerOptions(from cosmetics: [Cosmetic]) -> [Cosmetic] {
        guard let currentSelection else { return [] }

        let categories = currentSelection.categories
        return cosmetics.filter { cosmetic in
            guard let category = cosmetic.categoryKind else { return false }
            return categories.contains(category)
        }
    }

    func selectedValue(for selection: SelectionType) -> Cosmetic? {
        selectedValues[selection]
    }

    func setSelectedValue(_ value: Cosmetic?, for selection: SelectionType) {
        selectedValues[selection] = value
    }

    func selectedValueBinding(for selection: SelectionType) -> Binding<Cosmetic?> {
        Binding(
            get: { self.selectedValue(for: selection) },
            set: { self.setSelectedValue($0, for: selection) }
        )
    }

    func currentSelectionBinding() -> Binding<Cosmetic?> {
        guard let currentSelection else {
            return .constant(nil)
        }
        return selectedValueBinding(for: currentSelection)
    }

    func addSelectedValue() {
        guard let currentSelection else { return }
        guard let newValue = selectedValue(for: currentSelection) else { return }

        var values = selectedItemLists[currentSelection] ?? []
        // 同じ名前の別コスメも区別できるよう、名前ではなくオブジェクトの同一性で比べる
        if !values.contains(where: { $0.persistentModelID == newValue.persistentModelID }) {
            values.append(newValue)
            selectedItemLists[currentSelection] = values
        }
    }

    func setPicker(selection: SelectionType, title: String, cosmetics: [Cosmetic]) {
        currentSelection = selection
        sheetTitle = title
        if selectedValues[selection] == nil {
            selectedValues[selection] = pickerOptions(from: cosmetics).first
        }
        showPickerSheet = true
    }

    func saveMakeup(to context: ModelContext) {
        let record = MakeupRecord(
            name: makeName,
            comment: comment,
            url: urlComment,
            faceImageData: tempFaceImageData,
            eyeImageData: tempEyeImageData
        )
        context.insert(record)
        // 枠ごとに、選んだ順番で MakeupItem を作って記録とコスメの両方につなぐ
        for (selection, cosmetics) in selectedItemLists {
            for (order, cosmetic) in cosmetics.enumerated() {
                let item = MakeupItem(slot: selection.rawValue, order: order, cosmetic: cosmetic)
                context.insert(item)
                record.items.append(item)
            }
        }
        do {
            try context.save()
        } catch {
            print("保存エラー: \(error)")
            return
        }
        resetAfterSave()
    }

    func updateCapturedImage(_ imageData: Data, type: String?) {
        switch type {
        case "face":
            tempFaceImageData = imageData
        case "eye":
            tempEyeImageData = imageData
        default:
            break
        }
    }

    func resetAfterSave() {
        makeName = ""
        comment = ""
        urlComment = ""
        imageIndex = 0
        currentSelection = nil
        selectedValues.removeAll()
        selectedItemLists.removeAll()
        tempFaceImageData = nil
        tempEyeImageData = nil
    }

    func sectionTitle(for selection: SelectionType) -> String {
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
