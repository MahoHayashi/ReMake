//
//  MakeupDetailViewModel.swift
//  ReMake
//
//  Created by maho hayashi on 2026/05/15.
//

import Foundation
import SwiftUI
import SwiftData

@MainActor
final class MakeupDetailViewModel: ObservableObject {
    @Published var imageIndex = 0
    /// メイクの削除に失敗したときのアラート
    @Published var showDeleteErrorAlert = false

    /// 保存処理。テストでは失敗する処理に差し替える。
    var saveContext: ContextSaver = ModelContext.defaultSaver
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

    /// メイクの記録を削除する。成功したら true を返す（画面を閉じるのは呼び出し側）。
    /// 失敗したら削除を取り消してアラートを出し、false を返す。
    @discardableResult
    func deleteRecord(_ record: MakeupRecord, from context: ModelContext) -> Bool {
        context.delete(record)
        guard context.saveOrRollback(using: saveContext, label: "メイク削除") else {
            showDeleteErrorAlert = true
            return false
        }
        return true
    }
}
