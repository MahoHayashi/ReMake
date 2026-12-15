//
//  CompareMakeupView.swift
//  ReMake
//
//  Created by maho hayashi on 2025/06/15.
//
import Foundation
import SwiftUI
import SwiftData

struct CompareMakeupView: View {
    @State private var imageIndices: [UUID: Int] = [:]
    
    let records: [MakeupRecord]

    /// 記録のその枠で使ったコスメ。1件も無ければ nil（ラベルを出さない）
    private func labelItems(of record: MakeupRecord, slot: SelectionType) -> [CosmeticLabelItem]? {
        let items = record.items(forSlot: slot.rawValue)
        return items.isEmpty ? nil : items.map(CosmeticLabelItem.init(item:))
    }

    var body: some View {
        
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 8) {
                ForEach(records, id: \.id) { record in
                    let binding = Binding<Int>(
                        get: { imageIndices[record.id] ?? 0 },
                        set: { imageIndices[record.id] = $0 }
                    )
                    Text(record.name)
                        .bold()
                        .font(.headline)
                        .background(Color.white)
                        .overlay(
                            RoundedRectangle(cornerRadius: 5)
                                .stroke(Color.gray, lineWidth: 1)
                                .frame(width: 270, height: 25)
                        )
                    ZStack {
                        VStack {
                            ImagePager(images: [
                                .named("MakeupFace"),
                                .named("ImageEye"),
                                .uiImage(record.faceImageData != nil ? UIImage(data: record.faceImageData!) ?? UIImage() : UIImage()),
                                .uiImage(record.eyeImageData != nil ? UIImage(data: record.eyeImageData!) ?? UIImage() : UIImage())
                            ], index: binding)
                        
                        .frame(width: 270, height: 250)
                        VStack {
                            HStack(spacing: 8) {
                                ForEach(0..<4, id: \.self) { i in
                                    Circle()
                                        .fill(i == binding.wrappedValue ? Color.primary : Color.secondary.opacity(0.4))
                                        .frame(width: 8, height: 8)
                                }
                            }
                            .padding(.top, 15)
                        }
                    }
                        .padding(.top, 4)
                        // Overlays
                        if binding.wrappedValue == 0 {
                            // Face overlays
                            if let lip = labelItems(of: record, slot: .lip) {
                                CosmeticOverlayLabel(title: SelectionType.lip.title, items: lip, showsImages: false)
                                    .offset(x: 0, y: 90)
                            }
                            if let highlight = labelItems(of: record, slot: .highlight) {
                                CosmeticOverlayLabel(title: SelectionType.highlight.title, items: highlight, showsImages: false)
                                    .offset(x: 40, y: -50)
                            }
                            if let eyebrow = labelItems(of: record, slot: .eyebrow) {
                                CosmeticOverlayLabel(title: SelectionType.eyebrow.title, items: eyebrow, showsImages: false)
                                    .offset(x: 70, y: -80)
                            }
                            if let base = labelItems(of: record, slot: .base) {
                                CosmeticOverlayLabel(title: SelectionType.base.title, items: base, showsImages: false)
                                    .offset(x: -70, y: 20)
                            }
                            if let cheek = labelItems(of: record, slot: .cheek) {
                                CosmeticOverlayLabel(title: SelectionType.cheek.title, items: cheek, showsImages: false)
                                    .offset(x: 70, y: 20)
                            }
                        } else if binding.wrappedValue == 1 {
                            // Eye overlays
                            if let eyeshadow = labelItems(of: record, slot: .eyeshadow) {
                                CosmeticOverlayLabel(title: SelectionType.eyeshadow.title, items: eyeshadow, showsImages: false)
                                    .offset(x: 0, y: -70)
                            }
                            if let mascara = labelItems(of: record, slot: .mascara) {
                                CosmeticOverlayLabel(title: SelectionType.mascara.title, items: mascara, showsImages: false)
                                    .offset(x: -70, y: 0)
                            }
                            if let colorlense = labelItems(of: record, slot: .colorlense) {
                                CosmeticOverlayLabel(title: SelectionType.colorlense.title, items: colorlense, showsImages: false)
                                    .offset(x: 0, y: 70)
                            }
                            if let eyeliner = labelItems(of: record, slot: .eyeliner) {
                                CosmeticOverlayLabel(title: SelectionType.eyeliner.title, items: eyeliner, showsImages: false)
                                    .offset(x: 90, y: 0)
                            }
                        }
                    }
                    .frame(width: 280, height: 280)
                    
                    
                    Spacer().frame(height: 15)
                }
            }
        }
    }
}

#Preview {
    let dummyRecords = [
        MakeupRecord(name: "春メイク", comment: "ナチュラル仕上げ", url: "https://example.com", faceImageData: nil, eyeImageData: nil),
        MakeupRecord(name: "秋メイク", comment: "深みのあるカラー", url: "https://example.com", faceImageData: nil, eyeImageData: nil)
    ]
    return CompareMakeupView(records: dummyRecords)
}
