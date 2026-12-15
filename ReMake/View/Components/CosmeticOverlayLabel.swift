//
//  CosmeticOverlayLabel.swift
//  ReMake
//
//  顔・目元イラストに重ねる「部位ラベル＋選択コスメ一覧」の共通ビュー部品。
//  InputMakeupView / MakeupDetailView / CompareMakeupView の3画面で重複していた
//  表示ブロックをここに切り出している。
//

import SwiftUI
import SwiftData

extension View {
    /// 選択コスメ1件分のピル装飾（3画面共通）
    func cosmeticPillStyle() -> some View {
        self
            .font(.caption)
            .foregroundColor(.gray)
            .padding(4)
            .background(Color.white.opacity(0.6))
            .cornerRadius(6)
    }
}

/// 部位名のラベルと、その部位で選択されたコスメ一覧をまとめて表示する。
/// 表示位置（`.position` / `.offset`）は呼び出し側で指定する。
///
/// 表示する1件分のコスメ。
/// 画面ごとに元データ（選択中の Cosmetic / 保存済みの MakeupItem）が違うので、表示に必要な値だけに揃える。
struct CosmeticLabelItem: Identifiable {
    let id: PersistentIdentifier
    let name: String
    let imageURL: URL?

    init(cosmetic: Cosmetic) {
        id = cosmetic.persistentModelID
        name = cosmetic.listProduct
        imageURL = cosmetic.imageURL.flatMap { URL(string: $0) }
    }

    init(item: MakeupItem) {
        id = item.persistentModelID
        name = item.displayName
        imageURL = item.imageURL
    }
}

/// `showsImages` が true のとき、画像URLを持つコスメは楽天画像のサムネイルで表示する
/// （画像が無いコスメは従来どおりテキスト）。
/// `showsBackground` を true にすると、イラストの上でも読みやすいよう全体の後ろに白背景を敷く。
struct CosmeticOverlayLabel: View {
    let title: String
    let items: [CosmeticLabelItem]
    var showsImages = true
    var showsBackground = false
    /// 白背景の不透明度（1 で真っ白、小さくするほど後ろのイラストが透ける）
    var backgroundOpacity: Double = 1
    /// true にすると、画像で表示するコスメの下に商品名も表示する
    var showsNameUnderImage = false
    /// コスメ1件がタップされたときの処理。nil（渡さない）なら表示だけで、タップしても何も起きない。
    var onItemTap: ((CosmeticLabelItem) -> Void)? = nil

    var body: some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.caption)
                .bold()
                .foregroundColor(.black)
            ForEach(items) { item in
                if let onItemTap {
                    itemView(item)
                        .contentShape(Rectangle())
                        .onTapGesture { onItemTap(item) }
                        .accessibilityAddTraits(.isButton)
                } else {
                    itemView(item)
                }
            }
        }
        .padding(showsBackground ? 6 : 0)
        .background(showsBackground ? Color.white.opacity(backgroundOpacity) : Color.clear, in: RoundedRectangle(cornerRadius: 10))
    }

    /// コスメ1件分の表示（画像があれば画像、無ければ名前のピル）
    @ViewBuilder
    private func itemView(_ item: CosmeticLabelItem) -> some View {
        if showsImages, let url = item.imageURL {
            VStack(spacing: 2) {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    Color(white: 0.92)
                }
                .frame(width: 56, height: 56)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                if showsNameUnderImage {
                    Text(item.name)
                        .font(.caption2)
                        .foregroundColor(Color(white: 0.3))
                        .multilineTextAlignment(.center)
                        .frame(width: 80)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        } else {
            Text(item.name)
                .cosmeticPillStyle()
        }
    }
}

#Preview {
    CosmeticOverlayLabel(title: "リップ", items: [
        CosmeticLabelItem(cosmetic: Cosmetic(brand: "キャンメイク", product: "", color: "01", category: CosmeticCategory.lip.rawValue)),
        CosmeticLabelItem(cosmetic: Cosmetic(brand: "ロムアンド", product: "", color: "12", category: CosmeticCategory.lip.rawValue))
    ])
}
