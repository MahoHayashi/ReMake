//
//  ReMakeMigrationPlan.swift
//  ReMake
//
//  V1（文字列でつないでいた）→ V2（@Relationship でつなぐ）への移行。
//
//  V2 では `MakeupRecord.selectedItems` を削除するため、移行の前後で次のように分けている。
//    1. willMigrate（V1 のモデルが読める）: 各記録の selectedItems を取り出して退避する
//    2. SwiftData が軽量マイグレーションを行う（selectedItems 列の削除、MakeupItem の追加）
//    3. didMigrate（V2 のモデルが読める）: 退避した文字列から MakeupItem を作って記録につなぐ
//

import Foundation
import SwiftData

enum ReMakeMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [ReMakeSchemaV1.self, ReMakeSchemaV2.self]
    }

    static var stages: [MigrationStage] {
        [migrateV1toV2]
    }

    /// willMigrate で読んだ「記録の id → selectedItems」を didMigrate まで持ち越すための置き場
    nonisolated(unsafe) private static var legacySelectedItems: [UUID: [String: String]] = [:]

    static let migrateV1toV2 = MigrationStage.custom(
        fromVersion: ReMakeSchemaV1.self,
        toVersion: ReMakeSchemaV2.self,
        willMigrate: { context in
            let records = try context.fetch(FetchDescriptor<ReMakeSchemaV1.MakeupRecord>())
            legacySelectedItems = Dictionary(
                records.map { ($0.id, $0.selectedItems) },
                uniquingKeysWith: { first, _ in first }
            )
        },
        didMigrate: { context in
            defer { legacySelectedItems = [:] }
            try LegacySelectedItemsConverter.apply(legacySelectedItems, in: context)
        }
    )
}

/// V1 の `selectedItems`（文字列）を V2 の `MakeupItem`（リレーション）に変換する。
/// マイグレーション以外からもテストできるように、独立させている。
enum LegacySelectedItemsConverter {
    /// V1 で使っていた区切り文字
    static let separator = ", "

    /// `selectedItems` 1件分を MakeupItem の配列に変換する。
    /// 名前（listProduct）が一致するコスメがあればつなぎ、なければ名前だけ残す。
    /// 同じ名前のコスメが複数ある場合は、V1 の表示と同じく最初の1件を使う。
    static func makeItems(from selectedItems: [String: String], cosmetics: [Cosmetic]) -> [MakeupItem] {
        var cosmeticByName: [String: Cosmetic] = [:]
        for cosmetic in cosmetics where cosmeticByName[cosmetic.listProduct] == nil {
            cosmeticByName[cosmetic.listProduct] = cosmetic
        }

        return selectedItems
            .sorted { $0.key < $1.key }
            .flatMap { slot, joined -> [MakeupItem] in
                joined
                    .components(separatedBy: separator)
                    .filter { !$0.isEmpty }
                    .enumerated()
                    .map { order, name in
                        if let cosmetic = cosmeticByName[name] {
                            return MakeupItem(slot: slot, order: order, cosmetic: cosmetic)
                        } else {
                            return MakeupItem(slot: slot, order: order, name: name)
                        }
                    }
            }
    }

    /// 退避しておいた selectedItems を、V2 の各記録に MakeupItem としてつなぐ。
    static func apply(_ legacy: [UUID: [String: String]], in context: ModelContext) throws {
        guard !legacy.isEmpty else { return }

        let cosmetics = try context.fetch(FetchDescriptor<Cosmetic>())
        let records = try context.fetch(FetchDescriptor<MakeupRecord>())

        for record in records {
            guard let selectedItems = legacy[record.id], !selectedItems.isEmpty else { continue }
            let items = makeItems(from: selectedItems, cosmetics: cosmetics)
            for item in items {
                context.insert(item)
            }
            record.items.append(contentsOf: items)
        }
        try context.save()
    }
}
