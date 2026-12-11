//
//  ReMakeApp.swift
//  ReMake
//
//  Created by maho hayashi on 2025/06/04.
//

import SwiftUI
import SwiftData

@main
struct ReMakeApp: App {
    /// 最新スキーマ（V2）と移行手順を指定して ModelContainer を作る。
    /// 使うモデルは ReMakeSchemaV2.models に列挙しているので、新しい @Model を追加したらそこに足す。
    let modelContainer: ModelContainer = {
        do {
            return try ModelContainer(
                for: Schema(versionedSchema: ReMakeSchemaV2.self),
                migrationPlan: ReMakeMigrationPlan.self
            )
        } catch {
            fatalError("ModelContainer の作成に失敗しました: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            MainTabView()
        }
        .modelContainer(modelContainer)
    }
}
