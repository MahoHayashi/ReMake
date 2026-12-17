//
//  ReMakeSchemaV1.swift
//  ReMake
//
//  リレーション導入前のスキーマ（Issue #40 以前）。
//  保存済みデータを V2 へ移行するためだけに残している。
//  ⚠️ 既存のストアと一致させる必要があるので、プロパティは当時のまま変更しないこと。
//

import Foundation
import SwiftData

enum ReMakeSchemaV1: VersionedSchema {
    static var versionIdentifier = Schema.Version(1, 0, 0)

    static var models: [any PersistentModel.Type] {
        [Cosmetic.self, MakeupRecord.self]
    }

    @Model
    final class Cosmetic {
        var id: UUID
        var brand: String
        var product: String
        var color: String
        var category: String
        var imageURL: String?

        init(brand: String, product: String, color: String, category: String, imageURL: String? = nil) {
            self.id = UUID()
            self.brand = brand
            self.product = product
            self.color = color
            self.category = category
            self.imageURL = imageURL
        }
    }

    @Model
    final class MakeupRecord {
        var id = UUID()
        var name: String
        var comment: String
        var url: String
        var faceImageData: Data?
        var eyeImageData: Data?
        /// 「SelectionType.rawValue → listProduct を ", " でつないだ文字列」
        var selectedItems: [String: String] = [:]

        init(name: String, comment: String, url: String, faceImageData: Data? = nil, eyeImageData: Data? = nil) {
            self.name = name
            self.comment = comment
            self.url = url
            self.faceImageData = faceImageData
            self.eyeImageData = eyeImageData
        }
    }
}
