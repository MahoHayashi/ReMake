//
//  MakeupRecordModel.swift
//  ReMake
//
//  Created by maho hayashi on 2026/05/15.
//

import Foundation
import SwiftData

extension ReMakeSchemaV2 {
    @Model
    final class MakeupRecord {
        var id = UUID()
        var name: String
        var comment: String
        var url: String
        var faceImageData: Data?
        var eyeImageData: Data?

        /// このメイクで使ったコスメ。記録を削除すると項目も一緒に削除される。
        @Relationship(deleteRule: .cascade, inverse: \MakeupItem.record)
        var items: [MakeupItem] = []

        init(name: String, comment: String, url: String, faceImageData: Data? = nil, eyeImageData: Data? = nil) {
            self.name = name
            self.comment = comment
            self.url = url
            self.faceImageData = faceImageData
            self.eyeImageData = eyeImageData
        }

        /// 指定した枠（`SelectionType.rawValue`）で使ったコスメを、選んだ順に返す。
        /// SwiftData の to-many 配列は順番が保証されないので、`order` で並べ直している。
        func items(forSlot slot: String) -> [MakeupItem] {
            items
                .filter { $0.slot == slot }
                .sorted { $0.order < $1.order }
        }
    }
}
