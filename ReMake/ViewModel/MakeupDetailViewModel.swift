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
}
