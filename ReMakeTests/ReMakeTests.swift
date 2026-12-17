//
//  ReMakeTests.swift
//  ReMakeTests
//
//  Created by maho hayashi on 2025/06/04.
//

import Foundation
import SwiftData
import Testing
@testable import ReMake

// MARK: - ヘルパー

private func makeInMemoryContainer() throws -> ModelContainer {
    try ModelContainer(
        for: Schema(versionedSchema: ReMakeSchemaV2.self),
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
}

private func makeTemporaryStoreURL() -> URL {
    FileManager.default.temporaryDirectory
        .appendingPathComponent("ReMakeTests-\(UUID().uuidString)")
        .appendingPathExtension("store")
}

// MARK: - メイク記録とコスメのリレーション（Issue #40）

@MainActor
struct MakeupRelationshipTests {

    @Test func saveMakeupLinksItemsToCosmeticsInSelectedOrder() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        let tint = Cosmetic(brand: "ロムアンド", product: "ティント", color: "06", category: "リップ")
        let gloss = Cosmetic(brand: "キャンメイク", product: "グロス", color: "01", category: "リップ")
        let primer = Cosmetic(brand: "ラロッシュポゼ", product: "下地", color: "", category: "化粧下地")
        [tint, gloss, primer].forEach(context.insert)
        try context.save()

        let viewModel = InputMakeupViewModel()
        viewModel.makeName = "春メイク"
        viewModel.selectedItemLists = [.lip: [gloss, tint], .base: [primer]]
        viewModel.saveMakeup(to: context)

        let record = try #require(try context.fetch(FetchDescriptor<MakeupRecord>()).first)
        #expect(record.items(forSlot: "lip").map(\.cosmetic) == [gloss, tint])
        #expect(record.items(forSlot: "base").map(\.cosmetic) == [primer])
        #expect(tint.makeupItems.map(\.record) == [record])
    }

    @Test func cosmeticsWithSameNameAreKeptSeparate() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        let first = Cosmetic(brand: "ロムアンド", product: "ティント", color: "06", category: "リップ")
        let second = Cosmetic(brand: "ロムアンド", product: "ティント", color: "06", category: "リップ")
        [first, second].forEach(context.insert)
        try context.save()

        let viewModel = InputMakeupViewModel()
        viewModel.setPicker(selection: .lip, cosmetics: [first, second])
        viewModel.setSelectedValue(first, for: .lip)
        viewModel.addSelectedValue()
        viewModel.setSelectedValue(second, for: .lip)
        viewModel.addSelectedValue()

        #expect(viewModel.selectedItemLists[.lip] == [first, second])
    }

    @Test func deletingCosmeticKeepsItemWithSavedName() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        let tint = Cosmetic(brand: "ロムアンド", product: "ティント", color: "06", category: "リップ")
        let record = MakeupRecord(name: "春メイク", comment: "", url: "")
        context.insert(tint)
        context.insert(record)
        let item = MakeupItem(slot: "lip", order: 0, cosmetic: tint)
        context.insert(item)
        record.items.append(item)
        try context.save()

        context.delete(tint)
        try context.save()

        let saved = try #require(record.items(forSlot: "lip").first)
        #expect(saved.cosmetic == nil)
        #expect(saved.displayName == "ロムアンド ティント 06")
    }

    @Test func deletingRecordAlsoDeletesItemsButNotCosmetics() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        let tint = Cosmetic(brand: "ロムアンド", product: "ティント", color: "06", category: "リップ")
        let record = MakeupRecord(name: "春メイク", comment: "", url: "")
        context.insert(tint)
        context.insert(record)
        let item = MakeupItem(slot: "lip", order: 0, cosmetic: tint)
        context.insert(item)
        record.items.append(item)
        try context.save()

        context.delete(record)
        try context.save()

        #expect(try context.fetchCount(FetchDescriptor<MakeupItem>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<Cosmetic>()) == 1)
        #expect(tint.makeupItems.isEmpty)
    }

    @Test func displayNameFollowsCosmeticChanges() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        let tint = Cosmetic(brand: "ロムアンド", product: "ティント", color: "06", category: "リップ")
        context.insert(tint)
        let item = MakeupItem(slot: "lip", order: 0, cosmetic: tint)
        context.insert(item)

        tint.color = "07"

        #expect(item.displayName == "ロムアンド ティント 07")
    }
}

// MARK: - V1（文字列）→ V2（リレーション）の移行

@MainActor
struct LegacyMigrationTests {

    @Test func converterLinksMatchingNamesAndKeepsUnknownNames() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        let tint = Cosmetic(brand: "ロムアンド", product: "ティント", color: "06", category: "リップ")
        let gloss = Cosmetic(brand: "キャンメイク", product: "グロス", color: "01", category: "リップ")
        [tint, gloss].forEach(context.insert)

        let items = LegacySelectedItemsConverter.makeItems(
            from: ["lip": "キャンメイク グロス 01, 削除済みのリップ, ロムアンド ティント 06"],
            cosmetics: [tint, gloss]
        )

        #expect(items.map(\.slot) == ["lip", "lip", "lip"])
        #expect(items.map(\.order) == [0, 1, 2])
        #expect(items.map(\.cosmetic) == [gloss, nil, tint])
        #expect(items.map(\.displayName) == ["キャンメイク グロス 01", "削除済みのリップ", "ロムアンド ティント 06"])
    }

    /// 実際のアプリと同じく「バージョン指定なしで作ったストア」から V2 へ移行できることを確かめる
    @Test func migratesUnversionedV1StoreOnDisk() throws {
        let url = makeTemporaryStoreURL()
        defer {
            for suffix in ["", "-shm", "-wal"] {
                try? FileManager.default.removeItem(at: URL(fileURLWithPath: url.path + suffix))
            }
        }

        let recordID: UUID
        do {
            // 移行前: 以前の ReMakeApp と同じく、モデルを直接並べてストアを作る
            let v1 = try ModelContainer(
                for: ReMakeSchemaV1.Cosmetic.self, ReMakeSchemaV1.MakeupRecord.self,
                configurations: ModelConfiguration(url: url)
            )
            let context = ModelContext(v1)
            context.insert(ReMakeSchemaV1.Cosmetic(brand: "ロムアンド", product: "ティント", color: "06", category: "リップ"))
            context.insert(ReMakeSchemaV1.Cosmetic(brand: "キャンメイク", product: "グロス", color: "01", category: "リップ"))
            context.insert(ReMakeSchemaV1.Cosmetic(brand: "ラロッシュポゼ", product: "下地", color: "", category: "化粧下地"))
            let record = ReMakeSchemaV1.MakeupRecord(name: "春メイク", comment: "ピンク", url: "")
            record.selectedItems = [
                "lip": "キャンメイク グロス 01, ロムアンド ティント 06",
                "base": "ラロッシュポゼ 下地",
                "cheek": "削除済みのチーク"
            ]
            context.insert(record)
            try context.save()
            recordID = record.id
        }

        // 移行後: アプリと同じ設定で開く
        let v2 = try ModelContainer(
            for: Schema(versionedSchema: ReMakeSchemaV2.self),
            migrationPlan: ReMakeMigrationPlan.self,
            configurations: ModelConfiguration(url: url)
        )
        let context = ModelContext(v2)
        let records = try context.fetch(FetchDescriptor<MakeupRecord>())
        let record = try #require(records.first)

        #expect(records.count == 1)
        #expect(record.id == recordID)
        #expect(record.name == "春メイク")
        #expect(try context.fetchCount(FetchDescriptor<Cosmetic>()) == 3)
        #expect(record.items(forSlot: "lip").map(\.displayName) == ["キャンメイク グロス 01", "ロムアンド ティント 06"])
        #expect(record.items(forSlot: "lip").allSatisfy { $0.cosmetic != nil })
        #expect(record.items(forSlot: "base").first?.cosmetic?.category == "化粧下地")
        #expect(record.items(forSlot: "cheek").first?.cosmetic == nil)
        #expect(record.items(forSlot: "cheek").first?.displayName == "削除済みのチーク")
    }
}

// MARK: - 楽天検索のエラー表示（Issue #42）

struct RakutenErrorMessageTests {
    /// 画面に出す文言には、ステータスコードや楽天の英語のメッセージを含めない
    @Test func serverErrorMessageHidesStatusCodeAndRakutenMessage() {
        let error = RakutenCosmeticAPIError.serverError(statusCode: 400, message: "keyword is not valid")
        #expect(error.errorDescription == "検索に失敗しました。")
    }

    @Test func serverErrorMessageWithoutRakutenMessage() {
        let error = RakutenCosmeticAPIError.serverError(statusCode: 503, message: nil)
        #expect(error.errorDescription == "検索に失敗しました。")
    }

    /// 設定ミスなどの内部的な原因（ファイル名など）も画面には出さない
    @Test func configurationErrorsShowGenericMessage() {
        let errors: [RakutenCosmeticAPIError] = [.missingApplicationId, .missingAccessKey, .invalidURL]
        for error in errors {
            #expect(error.errorDescription == "検索に失敗しました。")
        }
    }
}

// MARK: - コスメのカテゴリ（Issue #44）

@MainActor
struct CosmeticCategoryTests {

    /// rawValue は保存済みの Cosmetic.category と一致させる必要があるので、うっかり変えたら気づけるようにする
    @Test func rawValuesMatchSavedCategoryStrings() {
        #expect(CosmeticCategory.allCases.map(\.rawValue) == [
            "化粧下地", "ファンデーション", "コンシーラー", "チーク", "ハイライト・シェーディング",
            "アイシャドウ", "アイライナー", "マスカラ", "カラコン", "アイブロウ", "リップ"
        ])
    }

    @Test func categoryKindConvertsSavedString() {
        let lip = Cosmetic(brand: "ロムアンド", product: "ティント", color: "06", category: "リップ")
        let unknown = Cosmetic(brand: "ブランド", product: "商品", color: "", category: "ネイル")
        #expect(lip.categoryKind == .lip)
        #expect(unknown.categoryKind == nil)
    }

    @Test func baseSlotOffersPrimerFoundationAndConcealer() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        let primer = Cosmetic(brand: "A", product: "下地", color: "", category: "化粧下地")
        let foundation = Cosmetic(brand: "B", product: "ファンデ", color: "", category: "ファンデーション")
        let concealer = Cosmetic(brand: "C", product: "コンシーラー", color: "", category: "コンシーラー")
        let lip = Cosmetic(brand: "D", product: "ティント", color: "", category: "リップ")
        let cosmetics = [primer, foundation, concealer, lip]
        cosmetics.forEach(context.insert)

        let viewModel = InputMakeupViewModel()
        viewModel.currentSelection = .base
        #expect(viewModel.pickerOptions(from: cosmetics) == [primer, foundation, concealer])

        viewModel.currentSelection = .lip
        #expect(viewModel.pickerOptions(from: cosmetics) == [lip])
    }

    @Test func pickerSkipsCosmeticsWithUnknownCategory() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        let unknown = Cosmetic(brand: "A", product: "B", color: "", category: "アイシャドー")
        context.insert(unknown)

        let viewModel = InputMakeupViewModel()
        viewModel.currentSelection = .eyeshadow
        #expect(viewModel.pickerOptions(from: [unknown]).isEmpty)
    }

    /// すべての枠に、選べるカテゴリが1つ以上ある
    @Test func everySlotHasCategories() {
        for selection in SelectionType.allCases {
            #expect(!selection.categories.isEmpty, "\(selection) に選べるカテゴリがありません")
        }
    }

    @Test func cosmeManagementSectionsFollowCategoryOrder() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        let cheek = Cosmetic(brand: "A", product: "チーク", color: "", category: "チーク")
        let unknown = Cosmetic(brand: "B", product: "ネイル", color: "", category: "ネイル")
        [cheek, unknown].forEach(context.insert)

        let viewModel = InputCosmeViewModel()
        #expect(viewModel.sections.map(\.category) == CosmeticCategory.allCases)

        viewModel.updateSections(from: [cheek, unknown])
        let cheekSection = try #require(viewModel.sections.first { $0.category == .cheek })
        #expect(cheekSection.items.map(\.id) == [cheek.id])
        #expect(viewModel.sections.flatMap(\.items).count == 1)
    }
}

// MARK: - メイク記録の枠（Issue #47）

@MainActor
struct SelectionTypeTests {

    /// rawValue は保存済みの MakeupItem.slot のキーなので、うっかり変えたら気づけるようにする
    @Test func rawValuesMatchSavedSlotKeys() {
        #expect(SelectionType.allCases.map(\.rawValue) == [
            "lip", "highlight", "eyebrow", "base",
            "cheek", "mascara", "eyeshadow", "eyeliner", "colorlense"
        ])
    }

    /// 3画面で共通の見出し
    @Test func titlesAreSharedAcrossScreens() {
        #expect(SelectionType.highlight.title == "ハイライト・シェーディング")
        #expect(SelectionType.base.title == "ベースメイク")
        #expect(SelectionType.eyeliner.title == "アイライン")
    }

    @Test func pickerSheetTitleComesFromSelectionTitle() throws {
        let viewModel = InputMakeupViewModel()
        viewModel.setPicker(selection: .base, cosmetics: [])
        #expect(viewModel.sheetTitle == "ベースメイクを選択")
    }

    /// メイク入力で保存した記録が、詳細画面で同じ枠に表示される
    @Test func detailShowsItemsSavedFromInput() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        let tint = Cosmetic(brand: "ロムアンド", product: "ティント", color: "06", category: "リップ")
        let liner = Cosmetic(brand: "ラブライナー", product: "リキッド", color: "", category: "アイライナー")
        [tint, liner].forEach(context.insert)

        let input = InputMakeupViewModel()
        input.makeName = "春メイク"
        input.selectedItemLists = [.lip: [tint], .eyeliner: [liner]]
        input.saveMakeup(to: context)

        let record = try #require(try context.fetch(FetchDescriptor<MakeupRecord>()).first)
        let detail = MakeupDetailViewModel(record: record)
        #expect(detail.values(for: .lip).map(\.name) == [tint.listProduct])
        #expect(detail.values(for: .eyeliner).map(\.name) == [liner.listProduct])
        #expect(detail.values(for: .base).isEmpty)
    }
}

// MARK: - 選んだコスメを外す（Issue #49）

@MainActor
struct RemoveSelectedCosmeticTests {

    /// 同じ名前の別コスメ2つと、別の枠のコスメ1つを選んだ状態を作る
    private func makeSelection(in context: ModelContext) -> (InputMakeupViewModel, first: Cosmetic, second: Cosmetic, primer: Cosmetic) {
        let first = Cosmetic(brand: "ロムアンド", product: "ティント", color: "06", category: "リップ")
        let second = Cosmetic(brand: "ロムアンド", product: "ティント", color: "06", category: "リップ")
        let primer = Cosmetic(brand: "ラロッシュポゼ", product: "下地", color: "", category: "化粧下地")
        [first, second, primer].forEach(context.insert)

        let viewModel = InputMakeupViewModel()
        viewModel.selectedItemLists = [.lip: [first, second], .base: [primer]]
        return (viewModel, first, second, primer)
    }

    @Test func removingKeepsOtherCosmeticWithSameName() throws {
        let container = try makeInMemoryContainer()
        let (viewModel, first, second, primer) = makeSelection(in: container.mainContext)

        viewModel.removeSelectedValue(first.persistentModelID, from: .lip)

        #expect(viewModel.selectedItemLists[.lip] == [second])
        #expect(viewModel.selectedItemLists[.base] == [primer])
    }

    @Test func removingLastCosmeticRemovesTheSlot() throws {
        let container = try makeInMemoryContainer()
        let (viewModel, _, _, primer) = makeSelection(in: container.mainContext)

        viewModel.removeSelectedValue(primer.persistentModelID, from: .base)

        #expect(viewModel.selectedItemLists[.base] == nil)
        #expect(viewModel.selectedItemLists[.lip]?.count == 2)
    }

    /// タップしただけでは外れず、確認で「外す」を押したときに外れる
    @Test func tapRequestsConfirmationBeforeRemoving() throws {
        let container = try makeInMemoryContainer()
        let (viewModel, first, second, _) = makeSelection(in: container.mainContext)

        viewModel.requestRemoval(of: first.persistentModelID, from: .lip)
        let removal = try #require(viewModel.pendingRemoval)
        #expect(removal.cosmetic == first)
        #expect(removal.selection == .lip)
        #expect(viewModel.selectedItemLists[.lip] == [first, second])

        viewModel.confirmRemoval(removal)
        #expect(viewModel.pendingRemoval == nil)
        #expect(viewModel.selectedItemLists[.lip] == [second])
    }

    @Test func cancelKeepsSelection() throws {
        let container = try makeInMemoryContainer()
        let (viewModel, first, second, _) = makeSelection(in: container.mainContext)

        viewModel.requestRemoval(of: first.persistentModelID, from: .lip)
        viewModel.cancelRemoval()

        #expect(viewModel.pendingRemoval == nil)
        #expect(viewModel.selectedItemLists[.lip] == [first, second])
    }

    /// その枠で選んでいないコスメは確認待ちにならない
    @Test func requestIgnoresCosmeticNotInSlot() throws {
        let container = try makeInMemoryContainer()
        let (viewModel, first, _, _) = makeSelection(in: container.mainContext)

        viewModel.requestRemoval(of: first.persistentModelID, from: .base)

        #expect(viewModel.pendingRemoval == nil)
    }
}

// MARK: - 保存・削除に失敗したとき（Issue #46）

private struct SaveFailure: Error {}

/// 必ず失敗する保存処理（失敗したときの動きを確かめるため）
private let failingSaver: ContextSaver = { _ in throw SaveFailure() }

@MainActor
struct SaveFailureTests {

    // MARK: メイクの保存

    @Test func failedMakeupSaveKeepsInputAndRollsBack() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        let tint = Cosmetic(brand: "ロムアンド", product: "ティント", color: "06", category: "リップ")
        context.insert(tint)
        try context.save()

        let viewModel = InputMakeupViewModel()
        viewModel.saveContext = failingSaver
        viewModel.makeName = "春メイク"
        viewModel.selectedItemLists = [.lip: [tint]]

        #expect(viewModel.saveMakeup(to: context) == false)
        #expect(viewModel.showSaveErrorAlert)
        // 入力内容は残っている
        #expect(viewModel.makeName == "春メイク")
        #expect(viewModel.selectedItemLists[.lip] == [tint])
        // 追加しかけた記録と項目は取り消されている
        #expect(try context.fetch(FetchDescriptor<MakeupRecord>()).isEmpty)
        #expect(try context.fetch(FetchDescriptor<MakeupItem>()).isEmpty)
        // 保存済みのコスメ側にも、作りかけの項目が残っていない
        #expect(tint.makeupItems.isEmpty)
    }

    /// 失敗したあとにもう一度保存しても、記録が二重にならない（失敗し続けもしない）
    @Test func retryAfterFailedSaveDoesNotDuplicate() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        let tint = Cosmetic(brand: "ロムアンド", product: "ティント", color: "06", category: "リップ")
        context.insert(tint)
        try context.save()

        let viewModel = InputMakeupViewModel()
        viewModel.saveContext = failingSaver
        viewModel.makeName = "春メイク"
        viewModel.selectedItemLists = [.lip: [tint]]
        viewModel.saveMakeup(to: context)

        viewModel.saveContext = ModelContext.defaultSaver
        #expect(viewModel.saveMakeup(to: context))
        #expect(try context.fetch(FetchDescriptor<MakeupRecord>()).count == 1)
        #expect(try context.fetch(FetchDescriptor<MakeupItem>()).count == 1)
        // 成功したら入力内容はリセットされる
        #expect(viewModel.makeName.isEmpty)
    }

    // MARK: コスメの追加・削除

    @Test func failedCosmeticAddRollsBackAndKeepsSections() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext

        let viewModel = InputCosmeViewModel()
        viewModel.saveContext = failingSaver
        let added = viewModel.addCosmetic(
            brand: "ロムアンド", product: "ティント", color: "06",
            category: .lip, imageURL: nil, to: context, existingCosmetics: []
        )

        #expect(added == false)
        #expect(try context.fetch(FetchDescriptor<Cosmetic>()).isEmpty)
        #expect(viewModel.sections.allSatisfy { $0.items.isEmpty })
    }

    @Test func failedCosmeticDeleteRollsBackAndKeepsSections() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        let tint = Cosmetic(brand: "ロムアンド", product: "ティント", color: "06", category: "リップ")
        context.insert(tint)
        try context.save()

        let viewModel = InputCosmeViewModel()
        viewModel.updateSections(from: [tint])
        viewModel.saveContext = failingSaver
        let lipSection = try #require(viewModel.sections.first { $0.category == .lip })

        viewModel.deleteCosmetics(at: IndexSet(integer: 0), in: lipSection, from: context, cosmetics: [tint])

        #expect(viewModel.showDeleteErrorAlert)
        #expect(try context.fetch(FetchDescriptor<Cosmetic>()).count == 1)
        let lipSectionAfter = try #require(viewModel.sections.first { $0.category == .lip })
        #expect(lipSectionAfter.items.map(\.id) == [tint.id])
    }

    // MARK: メイクの削除

    @Test func failedRecordDeleteInDetailRollsBack() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        let record = MakeupRecord(name: "春メイク", comment: "", url: "")
        context.insert(record)
        try context.save()

        let viewModel = MakeupDetailViewModel(record: record)
        viewModel.saveContext = failingSaver

        #expect(viewModel.deleteRecord(record, from: context) == false)
        #expect(viewModel.showDeleteErrorAlert)
        #expect(try context.fetch(FetchDescriptor<MakeupRecord>()).count == 1)
    }

    @Test func failedDeleteCardKeepsCardsAndSelection() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        let record = MakeupRecord(name: "春メイク", comment: "", url: "")
        context.insert(record)
        try context.save()

        let viewModel = SavedMakeListViewModel()
        viewModel.updateCards(from: [record])
        viewModel.selectedCardIDs = [record.id]
        viewModel.saveContext = failingSaver

        #expect(viewModel.deleteCard(record, from: context) == false)
        #expect(viewModel.showDeleteErrorAlert)
        #expect(viewModel.cards.map(\.id) == [record.id])
        #expect(viewModel.selectedCardIDs == [record.id])
        #expect(try context.fetch(FetchDescriptor<MakeupRecord>()).count == 1)
    }

    @Test func successfulDeleteCardRemovesCard() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        let record = MakeupRecord(name: "春メイク", comment: "", url: "")
        context.insert(record)
        try context.save()

        let viewModel = SavedMakeListViewModel()
        viewModel.updateCards(from: [record])

        #expect(viewModel.deleteCard(record, from: context))
        #expect(viewModel.cards.isEmpty)
        #expect(try context.fetch(FetchDescriptor<MakeupRecord>()).isEmpty)
    }
}

// MARK: - コスメ検索の ViewModel（Issue #51）

/// テスト用の偽物の検索処理（スタブ）。楽天には通信せず、決まった結果を返すか、決まったエラーを投げる。
/// 呼ばれたキーワードを覚えておくので、「呼ばれたか」「何が渡されたか」も確かめられる。
private final class StubCosmeticSearch: CosmeticSearching {
    let result: Result<[CosmeticSearchResult], Error>
    private(set) var receivedKeywords: [String] = []

    init(result: Result<[CosmeticSearchResult], Error>) {
        self.result = result
    }

    func search(keyword: String) async throws -> [CosmeticSearchResult] {
        receivedKeywords.append(keyword)
        return try result.get()
    }
}

@MainActor
struct SearchCosmeticViewModelTests {

    private let sampleResults = [
        CosmeticSearchResult(name: "ロムアンド ジューシーラスティングティント", imageURL: nil, price: 1320),
        CosmeticSearchResult(name: "キャンメイク マシュマロフィニッシュパウダー", imageURL: nil, price: 1034),
    ]

    @Test func successfulSearchSetsResults() async {
        let stub = StubCosmeticSearch(result: .success(sampleResults))
        let viewModel = SearchCosmeticViewModel(api: stub)
        viewModel.keyword = "リップ"

        await viewModel.search()

        #expect(viewModel.results.map(\.name) == sampleResults.map(\.name))
        #expect(viewModel.errorMessage == nil)
    }

    @Test func emptyResultShowsNotFoundMessage() async {
        let stub = StubCosmeticSearch(result: .success([]))
        let viewModel = SearchCosmeticViewModel(api: stub)
        viewModel.keyword = "存在しないコスメ"

        await viewModel.search()

        #expect(viewModel.results.isEmpty)
        #expect(viewModel.errorMessage == "該当するコスメが見つかりませんでした。")
    }

    @Test func failedSearchClearsResultsAndShowsErrorMessage() async {
        let stub = StubCosmeticSearch(result: .failure(RakutenCosmeticAPIError.requestFailed))
        let viewModel = SearchCosmeticViewModel(api: stub)
        // 前の検索の結果が残っていても、エラーになったら消える
        viewModel.results = sampleResults
        viewModel.keyword = "リップ"

        await viewModel.search()

        #expect(viewModel.results.isEmpty)
        #expect(viewModel.errorMessage == "通信に失敗しました。電波状況を確認してください。")
    }

    @Test func errorWithoutDescriptionShowsGenericMessage() async {
        struct UnknownError: Error {}
        let stub = StubCosmeticSearch(result: .failure(UnknownError()))
        let viewModel = SearchCosmeticViewModel(api: stub)
        viewModel.keyword = "リップ"

        await viewModel.search()

        #expect(viewModel.errorMessage == "検索に失敗しました。")
    }

    @Test func whitespaceOnlyKeywordDoesNotSearch() async {
        let stub = StubCosmeticSearch(result: .success(sampleResults))
        let viewModel = SearchCosmeticViewModel(api: stub)
        viewModel.keyword = "  　\n"

        await viewModel.search()

        #expect(stub.receivedKeywords.isEmpty)
        #expect(viewModel.results.isEmpty)
        #expect(viewModel.isLoading == false)
    }

    @Test func keywordIsTrimmedBeforeSearching() async {
        let stub = StubCosmeticSearch(result: .success(sampleResults))
        let viewModel = SearchCosmeticViewModel(api: stub)
        viewModel.keyword = "  リップ　\n"

        await viewModel.search()

        #expect(stub.receivedKeywords == ["リップ"])
    }

    @Test(arguments: [true, false])
    func isLoadingReturnsToFalseAfterSearch(succeeds: Bool) async {
        let stub = StubCosmeticSearch(
            result: succeeds ? .success([]) : .failure(RakutenCosmeticAPIError.requestFailed)
        )
        let viewModel = SearchCosmeticViewModel(api: stub)
        viewModel.keyword = "リップ"

        await viewModel.search()

        #expect(viewModel.isLoading == false)
    }
}
