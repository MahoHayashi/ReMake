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
    /// メイクの保存に失敗したときのアラート（カメラ用の showAlert とは別）
    @Published var showSaveErrorAlert = false

    /// 保存処理。テストでは失敗する処理に差し替える。
    var saveContext: ContextSaver = ModelContext.defaultSaver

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

    // MARK: - 選んだコスメを外す

    /// 外すかどうかの確認待ちのコスメ（確認ダイアログの表示に使う）
    struct PendingRemoval {
        let selection: SelectionType
        let cosmetic: Cosmetic
    }

    /// nil 以外のとき、確認ダイアログを表示する
    @Published var pendingRemoval: PendingRemoval?

    /// 選んだコスメがタップされたとき。すぐには外さず、確認待ちにする。
    func requestRemoval(of id: PersistentIdentifier, from selection: SelectionType) {
        guard let cosmetic = selectedItemLists[selection]?.first(where: { $0.persistentModelID == id }) else { return }
        pendingRemoval = PendingRemoval(selection: selection, cosmetic: cosmetic)
    }

    /// 確認ダイアログで「外す」が押されたとき。
    /// 外す対象は引数で受け取る（ダイアログが閉じて pendingRemoval が先に nil になっても外せるように）。
    func confirmRemoval(_ removal: PendingRemoval) {
        removeSelectedValue(removal.cosmetic.persistentModelID, from: removal.selection)
        pendingRemoval = nil
    }

    /// 確認ダイアログで「キャンセル」が押されたとき、または閉じられたとき
    func cancelRemoval() {
        pendingRemoval = nil
    }

    /// 指定した枠から、指定したコスメを外す。
    /// 同じ名前の別コスメを間違えて外さないよう、名前ではなく `persistentModelID` で比べる。
    /// 枠のコスメが0件になったら枠ごと消し、見出しのラベルも表示されないようにする。
    func removeSelectedValue(_ id: PersistentIdentifier, from selection: SelectionType) {
        guard var values = selectedItemLists[selection] else { return }
        values.removeAll { $0.persistentModelID == id }
        selectedItemLists[selection] = values.isEmpty ? nil : values
    }

    func setPicker(selection: SelectionType, cosmetics: [Cosmetic]) {
        currentSelection = selection
        sheetTitle = "\(selection.title)を選択"
        if selectedValues[selection] == nil {
            selectedValues[selection] = pickerOptions(from: cosmetics).first
        }
        showPickerSheet = true
    }

    /// メイクを保存する。成功したら入力内容をリセットして true を返す。
    /// 失敗したら追加しかけた記録を取り消し、入力内容はそのまま残してアラートを出し、false を返す。
    @discardableResult
    func saveMakeup(to context: ModelContext) -> Bool {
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
        let saved = context.saveOrRollback(using: saveContext, label: "メイク保存") {
            // 作りかけの項目を、保存済みのコスメ側（Cosmetic.makeupItems）から外してから取り消す
            for item in record.items {
                item.cosmetic = nil
            }
        }
        guard saved else {
            showSaveErrorAlert = true
            return false
        }
        resetAfterSave()
        return true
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
}
