import SwiftUI
import Foundation
import SwiftData

struct  MakeupDetailView: View {
    let record: MakeupRecord
    @StateObject private var viewModel: MakeupDetailViewModel
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var showDeleteAlert = false

    init(record: MakeupRecord) {
        self.record = record
        _viewModel = StateObject(wrappedValue: MakeupDetailViewModel(record: record))
    }

    /// コスメ表示ラベルの基準位置を、画像の中心から外側へ広げた位置に変換する。
    /// `spreadScale` を大きくするほど中心から離れる。画面の端からはみ出さないよう x は範囲内に収める。
    private let labelCenter = CGPoint(x: 195, y: 185)
    private let spreadScale: CGFloat = 1.6

    private func spreadPosition(x: CGFloat, y: CGFloat) -> CGPoint {
        let spreadX = labelCenter.x + (x - labelCenter.x) * spreadScale
        let spreadY = labelCenter.y + (y - labelCenter.y) * spreadScale
        return CGPoint(x: min(max(spreadX, 50), 345), y: spreadY)
    }

    var body: some View {
        ZStack{
            Spacer()
            VStack {
                ZStack {
                    VStack{
                        ImagePager(images: [
                            .named("MakeupFace"),
                            .named("ImageEye"),
                            .uiImage(record.faceImageData != nil ? UIImage(data: record.faceImageData!) ?? UIImage() : UIImage()),
                            .uiImage(record.eyeImageData != nil ? UIImage(data: record.eyeImageData!) ?? UIImage() : UIImage())
                        ], index: $viewModel.imageIndex)
                        .frame(width: 370, height: 370)
                        
                        HStack(spacing: 8) {
                            ForEach(0..<4, id: \.self) { i in
                                Circle()
                                    .fill(i == viewModel.imageIndex ? Color.primary : Color.secondary.opacity(0.4))
                                    .frame(width: 8, height: 8)
                            }
                        }
                        .padding(.top, 16)
                    }
                    
                    if viewModel.imageIndex == 0 {
                        VStack(spacing: 0) {
                            let values = viewModel.values(for: .lip)
                            if !values.isEmpty {
                                CosmeticOverlayLabel(title: SelectionType.lip.title, items: values, showsBackground: true, backgroundOpacity: 0.75, showsNameUnderImage: true)
                                    .offset(y: -20)
                            }
                        }
                        .position(spreadPosition(x: 218, y: 285))
                        VStack(spacing: 0) {
                            let values = viewModel.values(for: .highlight)
                            if !values.isEmpty {
                                CosmeticOverlayLabel(title: SelectionType.highlight.title, items: values, showsBackground: true, backgroundOpacity: 0.75, showsNameUnderImage: true)
                                    .offset(y: -20)
                            }
                        }
                        .position(spreadPosition(x: 200, y: 208))
                        VStack(spacing: 0) {
                            let values = viewModel.values(for: .eyebrow)
                            if !values.isEmpty {
                                CosmeticOverlayLabel(title: SelectionType.eyebrow.title, items: values, showsBackground: true, backgroundOpacity: 0.75, showsNameUnderImage: true)
                                    .offset(y: -20)
                            }
                        }
                        .position(spreadPosition(x: 278, y: 152))
                        VStack(spacing: 0) {
                            let values = viewModel.values(for: .base)
                            if !values.isEmpty {
                                CosmeticOverlayLabel(title: SelectionType.base.title, items: values, showsBackground: true, backgroundOpacity: 0.75, showsNameUnderImage: true)
                                    .offset(y: -20)
                            }
                        }
                        .position(spreadPosition(x: 135, y: 247))
                        VStack(spacing: 0) {
                            let values = viewModel.values(for: .cheek)
                            if !values.isEmpty {
                                CosmeticOverlayLabel(title: SelectionType.cheek.title, items: values, showsBackground: true, backgroundOpacity: 0.75, showsNameUnderImage: true)
                                    .offset(y: -20)
                            }
                        }
                        .position(spreadPosition(x: 270, y: 230))
                    } else if viewModel.imageIndex == 1 {
                        ZStack {
                            VStack(spacing: 0) {
                                let values = viewModel.values(for: .eyeshadow)
                                if !values.isEmpty {
                                    CosmeticOverlayLabel(title: SelectionType.eyeshadow.title, items: values, showsBackground: true, backgroundOpacity: 0.75, showsNameUnderImage: true)
                                        .offset(y: -30)
                                }
                            }
                            .position(spreadPosition(x: 150, y: 90))
                            VStack(spacing: 0) {
                                let values = viewModel.values(for: .mascara)
                                if !values.isEmpty {
                                    CosmeticOverlayLabel(title: SelectionType.mascara.title, items: values, showsBackground: true, backgroundOpacity: 0.75, showsNameUnderImage: true)
                                        .offset(y: -30)
                                }
                            }
                            .position(spreadPosition(x: 270, y: 100))
                            VStack(spacing: 0) {
                                let values = viewModel.values(for: .colorlense)
                                if !values.isEmpty {
                                    CosmeticOverlayLabel(title: SelectionType.colorlense.title, items: values, showsBackground: true, backgroundOpacity: 0.75, showsNameUnderImage: true)
                                        .offset(y: -30)
                                }
                            }
                            .position(spreadPosition(x: 180, y: 205))
                            VStack(spacing: 0) {
                                let values = viewModel.values(for: .eyeliner)
                                if !values.isEmpty {
                                    CosmeticOverlayLabel(title: SelectionType.eyeliner.title, items: values, showsBackground: true, backgroundOpacity: 0.75, showsNameUnderImage: true)
                                        .offset(y: -30)
                                }
                            }
                            .position(spreadPosition(x: 328, y: 170))
                        }
                    }
                }
                Spacer()
                Spacer()
                
                Text("メイクのタイトル")
                    .bold()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, 50)
                    .padding()
                Text("\(record.name)")
                    .background(Color.white)
                        .overlay(
                            RoundedRectangle(cornerRadius: 5)
                                .stroke(Color.gray, lineWidth: 1)
                                .frame(width: 300, height: 45)
                        )
                Text("コメント")
                    .bold()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, 50)
                    .padding()
                Text("\(record.comment)")
                    .background(Color.white)
                        .overlay(
                            RoundedRectangle(cornerRadius: 5)
                                .stroke(Color.gray, lineWidth: 1)
                                .frame(width: 300, height: 45)
                        )
                Text("参考にした記事・動画のURL")
                    .bold()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, 50)
                    .padding()
                Text("\(record.url)")
                    .background(Color.white)
                        .overlay(
                            RoundedRectangle(cornerRadius: 5)
                                .stroke(Color.gray, lineWidth: 1)
                                .frame(width: 300, height: 45)
                        )
                
                Spacer()
                Spacer()
                Spacer()
                Spacer()
               
            }
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    showDeleteAlert = true
                } label: {
                    Image(systemName: "trash")
                        .foregroundColor(.red)
                }
            }
        }
        .alert("このメイクを削除しますか？", isPresented: $showDeleteAlert) {
            Button("キャンセル", role: .cancel) {}
            Button("削除", role: .destructive) {
                // 失敗したら画面を閉じず、アラートで知らせる
                if viewModel.deleteRecord(record, from: modelContext) {
                    dismiss()
                }
            }
        }
        .alert("メイクを削除できませんでした", isPresented: $viewModel.showDeleteErrorAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("もう一度お試しください。")
        }
    }
}

#Preview {
    let dummyData = MakeupRecord(
            name: "春のナチュラルメイク",
            comment: "ピンクを基調にしてナチュラルに仕上げました。",
            url: "https://example.com/spring-makeup",
            faceImageData: nil,
            eyeImageData: nil
        )
    
    dummyData.items = [
        MakeupItem(slot: SelectionType.lip.rawValue, order: 0, name: "キャンメイク"),
        MakeupItem(slot: SelectionType.eyeshadow.rawValue, order: 0, name: "エチュード")
    ]

        return MakeupDetailView(record: dummyData)
}
