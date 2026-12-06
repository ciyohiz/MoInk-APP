import SwiftUI

struct EditorView: View {
    @EnvironmentObject var store: AppStore

    private let items = [
        ("photo", "选择照片 / 裁剪 / 旋转"),
        ("circle.lefthalf.fill", "四色量化与抖动"),
        ("textformat", "文字、字体、描边、底色"),
        ("face.smiling", "贴纸与上传图片"),
        ("square.grid.2x2", "模板边框、日期控件"),
        ("note.text", "便签六版式 / 四主题")
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("原生编辑器")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(MoInkTheme.ink)
                    Text("第一版先打通设备连接、定位、日历/天气、设置与 OTA。图片编辑按阶段迁移，避免一次重写把现有可用链路弄坏。")
                        .font(.system(size: 13))
                        .foregroundColor(MoInkTheme.muted)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white)
                .cornerRadius(14)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(MoInkTheme.line, lineWidth: 1))

                VStack(alignment: .leading, spacing: 10) {
                    Text("下一阶段")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(MoInkTheme.muted)
                    ForEach(0..<items.count, id: \.self) { index in
                        HStack(spacing: 10) {
                            Image(systemName: items[index].0)
                                .frame(width: 22)
                                .foregroundColor(MoInkTheme.accent)
                            Text(items[index].1)
                                .font(.system(size: 14))
                                .foregroundColor(MoInkTheme.ink)
                            Spacer()
                        }
                    }
                }
                .padding(14)
                .background(Color.white)
                .cornerRadius(14)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(MoInkTheme.line, lineWidth: 1))

                Text("当前设备：\(store.host)")
                    .font(.system(size: 11))
                    .foregroundColor(MoInkTheme.muted)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
            .padding(14)
        }
        .background(MoInkTheme.paper.edgesIgnoringSafeArea(.all))
        .navigationTitle("编辑")
        .navigationBarTitleDisplayMode(.inline)
    }
}
