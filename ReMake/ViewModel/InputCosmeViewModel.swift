//
//  InputCosmeViewModel.swift
//  ReMake
//
//  Created by maho hayashi on 2026/05/15.
//

import Foundation
import SwiftUI
import SwiftData

@MainActor
final class InputCosmeViewModel: ObservableObject {
    /// リスト1行分のコスメ表示データ（名前と楽天の画像URL）
    struct CosmeticItem: Identifiable, Hashable {
        let id: UUID
        let name: String
        let imageURL: URL?
    }

    struct CollapsibleSection: Identifiable {
        let id = UUID()
        let category: CosmeticCategory
        var items: [CosmeticItem]
        var isExpanded: Bool = true

        var title: String { category.title }
    }

    /// カテゴリごとのセクション。並び順は `CosmeticCategory` の宣言順。
    @Published var sections = CosmeticCategory.allCases.map {
        CollapsibleSection(category: $0, items: [])
    }
    @Published var showsheet = false

    func updateSections(from cosmetics: [Cosmetic]) {
        for index in sections.indices {
            let category = sections[index].category
            sections[index].items = cosmetics
                .filter { $0.categoryKind == category }
                .map { cosmetic in
                    CosmeticItem(
                        id: cosmetic.id,
                        name: cosmetic.listProduct,
                        imageURL: cosmetic.imageURL.flatMap { URL(string: $0) }
                    )
                }
        }
    }

    func addCosmetic(
        brand: String,
        product: String,
        color: String,
        category: CosmeticCategory,
        imageURL: String?,
        to context: ModelContext,
        existingCosmetics: [Cosmetic]
    ) {
        let cosmetic = Cosmetic(
            brand: brand,
            product: product,
            color: color,
            // 保存する値は今までどおり String（スキーマを変えないため）
            category: category.rawValue,
            imageURL: imageURL
        )
        context.insert(cosmetic)
        try? context.save()
        updateSections(from: existingCosmetics + [cosmetic])
    }

    func deleteCosmetics(
        at offsets: IndexSet,
        in section: CollapsibleSection,
        from context: ModelContext,
        cosmetics: [Cosmetic]
    ) {
        let idsToDelete = Set(offsets.map { section.items[$0].id })
        for cosmetic in cosmetics where idsToDelete.contains(cosmetic.id) {
            context.delete(cosmetic)
        }
        try? context.save()
        updateSections(from: cosmetics.filter { !idsToDelete.contains($0.id) })
    }
}
