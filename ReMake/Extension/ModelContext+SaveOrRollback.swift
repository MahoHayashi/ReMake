//
//  ModelContext+SaveOrRollback.swift
//  ReMake
//
//  保存・削除に失敗したときの共通処理（Issue #46）。
//

import Foundation
import SwiftData

/// ModelContext を保存する処理。
/// ViewModel はこれを差し替えられるように持っておき、テストでは失敗する処理に差し替えて確かめる。
typealias ContextSaver = (ModelContext) throws -> Void

extension ModelContext {
    /// ふだん使う保存処理
    static let defaultSaver: ContextSaver = { try $0.save() }

    /// 保存する。失敗したら、まだ保存されていない変更（追加・削除）を取り消して false を返す。
    ///
    /// 取り消さないと、失敗した追加や削除がコンテキストに残ったままになり、
    /// あとで別の保存や自動保存のときに一緒に保存されたり、もう一度保存したときに二重に追加されたりする。
    /// エラーの詳しい内容はログにだけ出す（画面に出す文言は呼び出し側で決める）。
    ///
    /// - Parameter beforeRollback: 取り消す前にやること。
    ///   `rollback()` は、すでに保存されているモデル側に残った新しいモデルへの参照
    ///   （例: `Cosmetic.makeupItems` に入った、作りかけの `MakeupItem`）までは消してくれない。
    ///   残ったままだと次の保存で中身が空のモデルが保存されようとして失敗し続けるので、ここで参照を外す。
    @discardableResult
    func saveOrRollback(
        using saver: ContextSaver = ModelContext.defaultSaver,
        label: String,
        beforeRollback: () -> Void = {}
    ) -> Bool {
        do {
            try saver(self)
            return true
        } catch {
            print("\(label)エラー: \(error)")
            beforeRollback()
            rollback()
            return false
        }
    }
}
