# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

ReMake is a SwiftUI iOS app (iOS 18.5+, Swift 5) for recording makeup looks ("メイク")
and the cosmetics ("コスメ") used in them. Users register cosmetics by category, build
makeup records that reference those cosmetics, attach camera photos (face/eye), and
compare two saved looks side by side. The codebase and commit history are in Japanese.

## Commands

Build, test, and run all go through `xcodebuild` (single scheme: `ReMake`). The camera
features require a physical device, but most logic and SwiftData tests run on a simulator.

```bash
# Build
xcodebuild -project ReMake.xcodeproj -scheme ReMake -destination 'platform=iOS Simulator,name=iPhone 16' build

# Run all tests (unit + UI)
xcodebuild -project ReMake.xcodeproj -scheme ReMake -destination 'platform=iOS Simulator,name=iPhone 16' test

# Run a single test (unit example shown; swap target/name for UI tests)
xcodebuild -project ReMake.xcodeproj -scheme ReMake -destination 'platform=iOS Simulator,name=iPhone 16' \
  test -only-testing:ReMakeTests/ReMakeTests/saveMakeupPersistsRecordOnDisk
```

Unit tests use the **swift-testing** framework (`import Testing`, `@Test`, `#expect`).
UI tests use **XCTest** (`import XCTest`, `XCUIApplication`).

## Architecture

MVVM over SwiftData. The migration to MVVM is recent (see commits #19/#20), so expect
some Views still holding logic.

- **Models** (`ReMake/Model/`) — SwiftData `@Model` classes `Cosmetic`, `MakeupRecord`,
  and the join model `MakeupItem`, defined inside `ReMakeSchemaV2` (a `VersionedSchema`)
  and exposed via top-level `typealias`es. `ReMakeApp.swift` builds the container from
  `Schema(versionedSchema: ReMakeSchemaV2.self)` with `ReMakeMigrationPlan`. A new
  `@Model` type must be added to `ReMakeSchemaV2.models`; a schema change needs a new
  `ReMakeSchemaV3` + migration stage (never edit `ReMakeSchemaV1` — it must match old stores).
- **ViewModels** (`ReMake/ViewModel/`) — `@MainActor final class ... : ObservableObject`
  with `@Published` state. ViewModels receive the `ModelContext` as a method parameter
  (e.g. `saveMakeup(to: context)`); they do **not** own/inject the context themselves.
- **Services** (`ReMake/Service/`) — network access. `RakutenCosmeticAPI` (Rakuten
  Ichiba item search) conforms to the `CosmeticSearching` protocol, and
  `SearchCosmeticViewModel` takes it via `init(api:)` (defaulting to the real API), so tests
  pass a stub instead of hitting the network. Keep new external services behind a protocol
  the same way. `APIConfig.swift` holds the Rakuten keys and is gitignored.
- **Views** (`ReMake/View/`) — own their ViewModel via `@StateObject`, read SwiftData
  with `@Query`, and get the context from `@Environment(\.modelContext)`. The View
  passes `@Query` results into the ViewModel (e.g. `pickerOptions(from: cosmetics)`,
  `updateSections(from:)`) — the ViewModel never queries SwiftData directly.

### Key data-flow conventions

- **Cosmetics and records are joined by `@Relationship` through `MakeupItem`**
  (`MakeupRecord 1 ──< MakeupItem >── 0..1 Cosmetic`). Each item stores `slot`
  (`SelectionType.rawValue`), `order` (SwiftData to-many arrays are unordered — always
  read via `record.items(forSlot:)`), and `name` (a snapshot of `listProduct` at save
  time). Deleting a record cascades its items; deleting a cosmetic nullifies
  `item.cosmetic`, and `displayName` falls back to the snapshot.
- **Categories are the `CosmeticCategory` enum** (`ReMake/Model/CosmeticCategory.swift`),
  the canonical list; its declaration order is the display order. `Cosmetic.category` is
  still persisted as a `String` (the enum's `rawValue`, e.g. "化粧下地") so no schema change
  was needed — read it via `cosmetic.categoryKind`, and never change a `rawValue` or saved
  cosmetics stop matching. Which categories each slot's picker offers is
  `SelectionType.categories`; `base` intentionally spans `[.primer, .foundation, .concealer]`.
- **`SelectionType`** (`ReMake/Model/SelectionType.swift`) is the single enum for makeup
  slots, shared by the input, detail and compare screens. Its `title` is the one display
  heading for all three screens (the picker sheet's "〜を選択" is built from it). Its
  `rawValue`s are persisted in `MakeupItem.slot`, so changing a case's raw value breaks
  saved records — use the enum, never slot string literals.
- **`Cosmetic.listProduct`** is display-only. Identity is the object itself
  (`persistentModelID`); cosmetics are deleted by `id`. Views render selections through
  `CosmeticLabelItem` (built from a `Cosmetic` or a `MakeupItem`) in `CosmeticOverlayLabel`.
- **Legacy V1 data** stored `selectedItems: [String: String]` (`", "`-joined
  `listProduct`s). `ReMakeMigrationPlan` stashes it in `willMigrate` and
  `LegacySelectedItemsConverter` rebuilds `MakeupItem`s in `didMigrate`, matching by name.

### Camera

`Camera.swift` wraps `UIImagePickerController` via `UIViewControllerRepresentable`,
fixes EXIF orientation, and emits JPEG `Data`. Captured images flow through
`CameraLaunchViewModel` (holds `imageData` and a `capturedType` of `"face"`/`"eye"`)
into the makeup record as `faceImageData` / `eyeImageData`.

## Gotchas

- `SavedMakeListViewModel` mirrors `@Query` results into its own `@Published cards`
  array (via `updateCards(from:)`). `deleteCard` removes from `cards` only after the save
  succeeds (it is currently unused — records are deleted from `MakeupDetailView`).
  Keep this mirror in sync when changing the list flow.
- New unit tests go in `ReMakeTests/ReMakeTests.swift`: the synced-folder exceptions in
  the pbxproj put any *other* file in that folder into the app target, not the test target.
- Comparison mode caps selection at **2** records (`toggleSelection` shows an alert past
  2); `CompareMakeupView` expects exactly the two selected cards.
- **Saves go through `context.saveOrRollback(using:label:beforeRollback:)`**
  (`ReMake/Extension/ModelContext+SaveOrRollback.swift`), never `try? context.save()`. On
  failure it logs, rolls back, and returns `false`; the ViewModel then sets a dedicated
  `@Published` error flag (`showSaveErrorAlert` / `showDeleteErrorAlert` — not the existing
  `showAlert`, which is used for camera / compare-limit alerts) and the View keeps the
  screen open. Update on-screen mirrors (`sections`, `cards`) only after a successful save.
  `rollback()` does not clear references from already-saved models to new ones (e.g.
  `Cosmetic.makeupItems` holding a pending `MakeupItem`), so unlink those in
  `beforeRollback` or the next save fails with "required value" errors.
- ViewModels expose `var saveContext: ContextSaver` so tests can swap in a throwing saver.
