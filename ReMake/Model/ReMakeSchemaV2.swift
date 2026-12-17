//
//  ReMakeSchemaV2.swift
//  ReMake
//
//  現在のスキーマ（Issue #40）。
//  コスメ(Cosmetic)とメイク記録(MakeupRecord)を、中間モデル MakeupItem を通して
//  @Relationship でつなぐ。
//
//      MakeupRecord 1 ──< MakeupItem >── 0..1 Cosmetic
//
//  モデルの中身は CosmeticModel.swift / MakeupRecordModel.swift / MakeupItemModel.swift。
//

import Foundation
import SwiftData

enum ReMakeSchemaV2: VersionedSchema {
    static var versionIdentifier = Schema.Version(2, 0, 0)

    static var models: [any PersistentModel.Type] {
        [Cosmetic.self, MakeupRecord.self, MakeupItem.self]
    }
}

// アプリ内では常に最新スキーマのモデルを使う。
// 次にスキーマを変えるときは、ここの参照先を V3 に切り替える。
typealias Cosmetic = ReMakeSchemaV2.Cosmetic
typealias MakeupRecord = ReMakeSchemaV2.MakeupRecord
typealias MakeupItem = ReMakeSchemaV2.MakeupItem
