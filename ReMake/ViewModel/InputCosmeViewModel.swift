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
    /// コスメの削除に失敗したときのアラート
    @Published var showDeleteErrorAlert = false

    /// 保存処理。テストでは失敗する処理に差し替える。
    var saveContext: ContextSaver = ModelContext.defaultSaver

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

    /// コスメを追加する。成功したら一覧を更新して true を返す。
    /// 失敗したら追加しかけたコスメを取り消し、一覧はそのままで false を返す
    /// （追加シートを閉じずにアラートを出すのは呼び出し側）。
    @discardableResult
    func addCosmetic(
        brand: String,
        product: String,
        color: String,
        category: CosmeticCategory,
        imageURL: String?,
        to context: ModelContext,
        existingCosmetics: [Cosmetic]
    ) -> Bool {
        let cosmetic = Cosmetic(
            brand: brand,
            product: product,
            color: color,
            // 保存する値は今までどおり String（スキーマを変えないため）
            category: category.rawValue,
            imageURL: imageURL
        )
        context.insert(cosmetic)
        guard context.saveOrRollback(using: saveContext, label: "コスメ追加") else {
            return false
        }
        updateSections(from: existingCosmetics + [cosmetic])
        return true
    }

    /// コスメを削除する。失敗したら削除を取り消し、一覧はそのまま（実際のデータとずれない）でアラートを出す。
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
        guard context.saveOrRollback(using: saveContext, label: "コスメ削除") else {
            showDeleteErrorAlert = true
            return
        }
        updateSections(from: cosmetics.filter { !idsToDelete.contains($0.id) })
    }
}
