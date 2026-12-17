//
//  SavedMakeListViewModel.swift
//  ReMake
//
//  Created by maho hayashi on 2026/05/15.
//

import Foundation
import SwiftUI
import SwiftData

@MainActor
final class SavedMakeListViewModel: ObservableObject {
    @Published var cards: [MakeupRecord] = []
    @Published var isComparisonMode = false
    @Published var selectedCardIDs: Set<UUID> = []
    @Published var showAlert = false
    @Published var showComparisonView = false
    /// メイクの削除に失敗したときのアラート（比較の選択数の showAlert とは別）
    @Published var showDeleteErrorAlert = false

    /// 保存処理。テストでは失敗する処理に差し替える。
    var saveContext: ContextSaver = ModelContext.defaultSaver

    func updateCards(from records: [MakeupRecord]) {
        cards = records
    }

    func toggleComparisonMode() {
        isComparisonMode.toggle()
        if !isComparisonMode {
            selectedCardIDs.removeAll()
            showComparisonView = false
        }
    }

    func toggleSelection(for card: MakeupRecord) {
        if selectedCardIDs.contains(card.id) {
            selectedCardIDs.remove(card.id)
        } else if selectedCardIDs.count < 2 {
            selectedCardIDs.insert(card.id)
        } else {
            showAlert = true
        }
    }

    var selectedCards: [MakeupRecord] {
        cards.filter { selectedCardIDs.contains($0.id) }
    }

    /// メイクを削除する。保存に成功してから一覧（cards）から外すので、
    /// 失敗しても画面と実際のデータがずれない。失敗したら削除を取り消してアラートを出す。
    @discardableResult
    func deleteCard(_ card: MakeupRecord, from context: ModelContext) -> Bool {
        context.delete(card)
        guard context.saveOrRollback(using: saveContext, label: "メイク削除") else {
            showDeleteErrorAlert = true
            return false
        }
        cards.removeAll { $0.id == card.id }
        selectedCardIDs.remove(card.id)
        return true
    }
}
