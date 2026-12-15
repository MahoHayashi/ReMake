//
//  InputMakeupView.swift
//  ReMake
//
//  Created by maho hayashi on 2025/06/06.
//

import SwiftUI
import Foundation
import _SwiftData_SwiftUI


struct InputMakeupView: View {
    @StateObject private var viewModel = InputMakeupViewModel()
    @StateObject private var cameraViewModel = CameraLaunchViewModel()

    @Environment(\.modelContext) private var modelContext
    @Binding var path: NavigationPath
    @Query private var cosmetics: [Cosmetic]

    var pickerOptions: [Cosmetic] {
        viewModel.pickerOptions(from: cosmetics)
    }
    
    var body: some View {
        ZStack{
            Spacer()
            VStack {
                    //イニシャライザに渡す
                    ZStack {
                        VStack{
                            ImagePager(images: [
                                .named("MakeupFace"),
                                .named("ImageEye"),
                                .named("pinkPaper"),
                                .named("morepinkPaper")
                            ], index: $viewModel.imageIndex)
                            .frame(width: 370, height: 370)
                            
                            HStack(spacing: 8) {
                                ForEach(0..<4, id: \.self) { i in
                                    Circle()
                                        .fill(i == viewModel.imageIndex ? Color.primary : Color.secondary.opacity(0.4))
                                        .frame(width: 8, height: 8)
                                }
                            }
                        }
                        .padding(.top, 8)
                        
                        if viewModel.imageIndex == 0 {
                            // Add six plus buttons over the image with selected value display
                            // Example for .lip
                            VStack(spacing: 0) {
                                if let values = viewModel.selectedItemLists[.lip] {
                                    CosmeticOverlayLabel(title: SelectionType.lip.title, items: values.map(CosmeticLabelItem.init(cosmetic:)), showsBackground: true, onItemTap: { viewModel.requestRemoval(of: $0.id, from: .lip) })
                                        .offset(y: -20)
                                }
                                Button(action: {
                                    viewModel.setPicker(selection: .lip, cosmetics: cosmetics)
                                }) {
                                    Image(systemName: "plus.circle")
                                        .resizable()
                                        .frame(width: 24, height: 24)
                                        .foregroundColor(.secondary)
                                }
                            }
                            .position(x: 218, y: 285) //リップ

                            VStack(spacing: 0) {
                                if let values = viewModel.selectedItemLists[.highlight] {
                                    CosmeticOverlayLabel(title: SelectionType.highlight.title, items: values.map(CosmeticLabelItem.init(cosmetic:)), showsBackground: true, onItemTap: { viewModel.requestRemoval(of: $0.id, from: .highlight) })
                                        .offset(y: -20)
                                }
                                Button(action: {
                                    viewModel.setPicker(selection: .highlight, cosmetics: cosmetics)
                                }) {
                                    Image(systemName: "plus.circle")
                                        .resizable()
                                        .frame(width: 24, height: 24)
                                        .foregroundColor(.secondary)
                                }
                            }
                            .position(x: 200, y: 208) //ハイライト・シェーディング

                            VStack(spacing: 0) {
                                if let values = viewModel.selectedItemLists[.eyebrow] {
                                    CosmeticOverlayLabel(title: SelectionType.eyebrow.title, items: values.map(CosmeticLabelItem.init(cosmetic:)), showsBackground: true, onItemTap: { viewModel.requestRemoval(of: $0.id, from: .eyebrow) })
                                        .offset(y: -20)
                                }
                                Button(action: {
                                    viewModel.setPicker(selection: .eyebrow, cosmetics: cosmetics)
                                }) {
                                    Image(systemName: "plus.circle")
                                        .resizable()
                                        .frame(width: 24, height: 24)
                                        .foregroundColor(.secondary)
                                }
                            }
                            .position(x: 278, y: 152) //アイブロウ
                            .sheet(isPresented: $viewModel.showPickerSheet) {
                                VStack {
                                    Text(viewModel.sheetTitle)
                                        .font(.headline)
                                        .padding()

                                    if !pickerOptions.isEmpty {
                                        Picker("選択", selection: viewModel.currentSelectionBinding()) {
                                            ForEach(pickerOptions) { cosmetic in
                                                Text(cosmetic.listProduct)
                                                    .tag(Optional(cosmetic))
                                            }
                                        }
                                        .pickerStyle(.wheel)
                                        .padding()

                                        HStack {
                                            Button("キャンセル") {
                                                viewModel.showPickerSheet = false
                                            }
                                            .padding(.leading, 16)
                                            Spacer()
                                            Button("完了") {
                                                viewModel.addSelectedValue()
                                                viewModel.showPickerSheet = false
                                            }
                                        }
                                        .padding(.leading, 16)
                                        .padding(.trailing, 40)
                                    } else {
                                        Text("登録されたコスメがありません")
                                            .foregroundColor(.gray)
                                            .padding()
                                        Button("閉じる") {
                                            viewModel.showPickerSheet = false
                                        }
                                    }
                                }
                                .presentationDetents([
                                    .medium,
                                    .large,
                                    .height(300),
                                    .fraction(0.8)
                                ])
                            }

                            VStack(spacing: 0) {
                                if let values = viewModel.selectedItemLists[.base] {
                                    CosmeticOverlayLabel(title: SelectionType.base.title, items: values.map(CosmeticLabelItem.init(cosmetic:)), showsBackground: true, onItemTap: { viewModel.requestRemoval(of: $0.id, from: .base) })
                                        .offset(y: -20)
                                }
                                Button(action: {
                                    viewModel.setPicker(selection: .base, cosmetics: cosmetics)
                                }) {
                                    Image(systemName: "plus.circle")
                                        .resizable()
                                        .frame(width: 24, height: 24)
                                        .foregroundColor(.secondary)
                                }
                            }
                            .position(x: 135, y: 247) //ベースメイク

                            VStack(spacing: 0) {
                                if let values = viewModel.selectedItemLists[.cheek] {
                                    CosmeticOverlayLabel(title: SelectionType.cheek.title, items: values.map(CosmeticLabelItem.init(cosmetic:)), showsBackground: true, onItemTap: { viewModel.requestRemoval(of: $0.id, from: .cheek) })
                                        .offset(y: -20)
                                }
                                Button(action: {
                                    viewModel.setPicker(selection: .cheek, cosmetics: cosmetics)
                                }) {
                                    Image(systemName: "plus.circle")
                                        .resizable()
                                        .frame(width: 24, height: 24)
                                        .foregroundColor(.secondary)
                                }
                            }
                            .position(x: 270, y: 230) //チーク
                        }else if viewModel.imageIndex == 1 {
                            ZStack {
                                VStack(spacing: 0) {
                                    if let values = viewModel.selectedItemLists[.eyeshadow] {
                                        CosmeticOverlayLabel(title: SelectionType.eyeshadow.title, items: values.map(CosmeticLabelItem.init(cosmetic:)), showsBackground: true, onItemTap: { viewModel.requestRemoval(of: $0.id, from: .eyeshadow) })
                                            .offset(y: -30)
                                    }
                                    Button(action: {
                                        viewModel.setPicker(selection: .eyeshadow, cosmetics: cosmetics)
                                    }) {
                                        Image(systemName: "plus.circle")
                                            .resizable()
                                            .frame(width: 30, height: 30)
                                            .foregroundColor(.secondary)
                                    }
                                }
                                .position(x: 140, y: 110)
                                .sheet(isPresented: $viewModel.showPickerSheet) {
                                    VStack {
                                        Text(viewModel.sheetTitle)
                                            .font(.headline)
                                            .padding()

                                        if !pickerOptions.isEmpty {
                                            Picker("選択", selection: viewModel.currentSelectionBinding()) {
                                                ForEach(pickerOptions) { cosmetic in
                                                    Text(cosmetic.listProduct)
                                                        .tag(Optional(cosmetic))
                                                }
                                            }
                                            .pickerStyle(.wheel)
                                            .padding()

                                            HStack {
                                                Button("キャンセル") {
                                                    viewModel.showPickerSheet = false
                                                }
                                                .padding(.leading, 16)
                                                Spacer()
                                                Button("完了") {
                                                    viewModel.addSelectedValue()
                                                    viewModel.showPickerSheet = false
                                                }
                                            }
                                            .padding(.leading, 16)
                                            .padding(.trailing, 40)
                                        } else {
                                            Text("登録されたコスメがありません")
                                                .foregroundColor(.gray)
                                                .padding()
                                            Button("閉じる") {
                                                viewModel.showPickerSheet = false
                                            }
                                        }
                                    }
                                    .presentationDetents([
                                        .medium,
                                        .large,
                                        .height(300),
                                        .fraction(0.8)
                                    ])
                                }//アイシャドウ

                                VStack(spacing: 0) {
                                    if let values = viewModel.selectedItemLists[.mascara] {
                                        CosmeticOverlayLabel(title: SelectionType.mascara.title, items: values.map(CosmeticLabelItem.init(cosmetic:)), showsBackground: true, onItemTap: { viewModel.requestRemoval(of: $0.id, from: .mascara) })
                                            .offset(y: -30)
                                    }
                                    Button(action: {
                                        viewModel.setPicker(selection: .mascara, cosmetics: cosmetics)
                                    }) {
                                        Image(systemName: "plus.circle")
                                            .resizable()
                                            .frame(width: 30, height: 30)
                                            .foregroundColor(.secondary)
                                    }
                                }
                                .position(x: 270, y: 100) // マスカラ

                                VStack(spacing: 0) {
                                    if let values = viewModel.selectedItemLists[.colorlense] {
                                        CosmeticOverlayLabel(title: SelectionType.colorlense.title, items: values.map(CosmeticLabelItem.init(cosmetic:)), showsBackground: true, onItemTap: { viewModel.requestRemoval(of: $0.id, from: .colorlense) })
                                            .offset(y: -30)
                                    }
                                    Button(action: {
                                        viewModel.setPicker(selection: .colorlense, cosmetics: cosmetics)
                                    }) {
                                        Image(systemName: "plus.circle")
                                            .resizable()
                                            .frame(width: 30, height: 30)
                                            .foregroundColor(.secondary)
                                    }
                                }
                                .position(x: 180, y: 205) // カラコン

                                VStack(spacing: 0) {
                                    if let values = viewModel.selectedItemLists[.eyeliner] {
                                        CosmeticOverlayLabel(title: SelectionType.eyeliner.title, items: values.map(CosmeticLabelItem.init(cosmetic:)), showsBackground: true, onItemTap: { viewModel.requestRemoval(of: $0.id, from: .eyeliner) })
                                            .offset(y: -30)
                                    }
                                    Button(action: {
                                        viewModel.setPicker(selection: .eyeliner, cosmetics: cosmetics)
                                    }) {
                                        Image(systemName: "plus.circle")
                                            .resizable()
                                            .frame(width: 30, height: 30)
                                            .foregroundColor(.secondary)
                                    }
                                }
                                .position(x: 328, y: 170) // アイライン
                                // 目
                            }
                        }else if viewModel.imageIndex == 2 {
                            // viewModel.tempFaceImageData の画像表示
                            if let data = viewModel.tempFaceImageData, let uiImage = UIImage(data: data) {
                                Button {
                                    viewModel.tempFaceImageData = nil
                                } label: {
                                    Image(uiImage: uiImage)
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 300, height: 300)
                                        .cornerRadius(10)
                                }
                            }
                            VStack {
                                Spacer()
                                Button("顔全体の写真") {
                                    viewModel.showAlert.toggle()
                                }
                                .bold()
                                .font(.system(size: 50))
                                .foregroundColor(.black)
                                .padding(.top, 20)
                                Spacer()
                                .alert("顔全体の写真を撮る",isPresented: $viewModel.showAlert) {
                                    Button("キャンセル") {}
                                    Button("はい") {
                                        viewModel.showAlert = false
                                        cameraViewModel.isLaunchedCamera = true
                                        cameraViewModel.capturedType = "face"
                                    }
                                } message: {
                                    Text("フラッシュをたこう！")
                                }
                            }
                            .fullScreenCover(isPresented: $cameraViewModel.isLaunchedCamera) {
                                Imagepicker(show: $cameraViewModel.isLaunchedCamera, image: $cameraViewModel.imageData)
                            }
                        }else if viewModel.imageIndex == 3 {
                            // viewModel.tempEyeImageData の画像表示
                            if let data = viewModel.tempEyeImageData, let uiImage = UIImage(data: data) {
                                Button {
                                    viewModel.tempEyeImageData = nil
                                } label: {
                                    Image(uiImage: uiImage)
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 400, height: 350)
                                        .cornerRadius(10)
                                }
                            }
                            VStack {
                                Spacer()
                                Button("目元の写真") {
                                    viewModel.showAlert.toggle()
                                }
                                .bold()
                                .font(.system(size: 50))
                                .foregroundColor(.black)
                                .padding(.top, 20)
                                Spacer()
                                .alert("目元の写真を撮る",isPresented: $viewModel.showAlert) {
                                    Button("キャンセル") {}
                                    Button("はい") {
                                        viewModel.showAlert = false
                                        cameraViewModel.isLaunchedCamera = true
                                        cameraViewModel.capturedType = "eye"
                                    }
                                } message: {
                                    Text("フラッシュをたこう！")
                                }
                            }
                            .fullScreenCover(isPresented: $cameraViewModel.isLaunchedCamera) {
                                Imagepicker(show: $cameraViewModel.isLaunchedCamera, image: $cameraViewModel.imageData)
                            }
                        }
                    }
                Spacer()
                Spacer()
                
                Text("メイクのタイトル")
                    .bold()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, 50)
                TextField("メイクのタイトルを入力してください", text: $viewModel.makeName)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .frame(width: 300, height: 45)
                Text("コメント")
                    .bold()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, 50)
                TextField("コメントを入力してください", text: $viewModel.comment)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .frame(width: 300, height: 45)
                Text("参考にした記事・動画のURL")
                    .bold()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, 50)
                TextField("URLを入力してください", text: $viewModel.urlComment)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .frame(width: 300, height: 45)
                
                Spacer()
                Spacer()
                Spacer()
                Spacer()
                Spacer()
            }
        }
        // .onChangeで撮影後のデータを一時保存
        .onChange(of: cameraViewModel.imageData) { newData in
            viewModel.updateCapturedImage(newData, type: cameraViewModel.capturedType)
        }
        // 選んだコスメがタップされたら、外す前に確認する
        // presenting で外す対象をボタンに直接渡すので、ダイアログが閉じる順番に関係なく正しいコスメを外せる
        .confirmationDialog(
            removalDialogTitle,
            isPresented: isShowingRemovalDialog,
            titleVisibility: .visible,
            presenting: viewModel.pendingRemoval
        ) { removal in
            Button("外す", role: .destructive) {
                viewModel.confirmRemoval(removal)
            }
            Button("キャンセル", role: .cancel) {
                viewModel.cancelRemoval()
            }
        }
        .alert("保存に失敗しました", isPresented: $viewModel.showSaveErrorAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("入力した内容はそのまま残っています。もう一度「完了」を押してください。")
        }
        // ナビゲーションバー右上の完了ボタン（キーボード表示中も画面外に押し出されない）
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("完了") {
                    save()
                }
            }
        }
    }

    /// 確認ダイアログの表示・非表示（閉じられたら確認待ちを取り消す）
    private var isShowingRemovalDialog: Binding<Bool> {
        Binding(
            get: { viewModel.pendingRemoval != nil },
            set: { isPresented in
                if !isPresented {
                    viewModel.cancelRemoval()
                }
            }
        )
    }

    private var removalDialogTitle: String {
        guard let pendingRemoval = viewModel.pendingRemoval else { return "" }
        return "「\(pendingRemoval.cosmetic.listProduct)」を外しますか？"
    }

    private func save() {
        // 失敗したら画面を閉じず、入力内容を残したままアラートを出す
        guard viewModel.saveMakeup(to: modelContext) else { return }
        cameraViewModel.imageData = Data()
        cameraViewModel.capturedType = nil
        path.removeLast()
    }
}

#Preview {
    InputMakeupView(path: .constant(NavigationPath()))
}
