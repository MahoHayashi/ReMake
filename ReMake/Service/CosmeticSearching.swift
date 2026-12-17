//
//  CosmeticSearching.swift
//  ReMake
//
//  コスメを検索する処理の約束（プロトコル）。Issue #51。
//

import Foundation

/// キーワードでコスメを検索する処理。
///
/// ViewModel はこのプロトコルにだけ頼るので、アプリでは本物の `RakutenCosmeticAPI` を、
/// テストでは決まった結果を返す偽物（スタブ）を渡せる。
/// 偽物を使えば、実際に楽天へ通信せずに「0件のとき」「通信に失敗したとき」の画面の状態を確かめられる。
protocol CosmeticSearching {
    /// キーワードで検索する。失敗したらエラーを投げる（`errorDescription` は画面にそのまま出る文言）。
    func search(keyword: String) async throws -> [CosmeticSearchResult]
}
