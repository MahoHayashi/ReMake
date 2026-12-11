//
//  MakeupItemModel.swift
//  ReMake
//
//  メイク記録の1項目（「この記録の、この枠で、このコスメを使った」）。
//  MakeupRecord と Cosmetic をつなぐ中間モデル。
//

import Foundation
import SwiftData

extension ReMakeSchemaV2 {
    @Model
    final class MakeupItem {
        var id = UUID()
        /// どの枠で使ったか（`SelectionType.rawValue`。例: "lip", "base"）
        var slot: String
        /// 枠の中での並び順（選んだ順）
        var order: Int
        /// 保存した時点のコスメ名。コスメが削除されたあとも記録に名前を残すために持つ。
        var name: String

        var cosmetic: Cosmetic?
        var record: MakeupRecord?

        init(slot: String, order: Int, cosmetic: Cosmetic) {
            self.slot = slot
            self.order = order
            self.name = cosmetic.listProduct
            self.cosmetic = cosmetic
        }

        /// 登録済みのコスメと結びつけられない項目（移行時に名前が見つからなかった場合など）
        init(slot: String, order: Int, name: String) {
            self.slot = slot
            self.order = order
            self.name = name
            self.cosmetic = nil
        }

        /// 表示用の名前。コスメが残っていれば最新の名前、削除済みなら保存時の名前。
        var displayName: String {
            cosmetic?.listProduct ?? name
        }

        var imageURL: URL? {
            cosmetic?.imageURL.flatMap { URL(string: $0) }
        }
    }
}
