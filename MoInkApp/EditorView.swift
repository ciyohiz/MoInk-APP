import SwiftUI
import PhotosUI

struct EditorView: View {
    @EnvironmentObject var store: AppStore
    @StateObject private var model = EditorModel()
    @State private var showPicker = false
    @State private var panStart: CGSize?
    @State private var pinchStart: CGFloat?

    private var canvasWidth: CGFloat {
        max(280, UIScreen.main.bounds.width - 28)
    }

    private var canvasHeight: CGFloat {
        canvasWidth * CGFloat(MoInkFrameGeometry.editorHeight) /
            CGFloat(MoInkFrameGeometry.editorWidth)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header
                canvasCard
                transformCard
                toneCard
                styleCard
                actionCard
                if !store.message.isEmpty || model.errorMessage != nil {
                    Text(model.errorMessage ?? store.message)
                        .font(.system(size: 12))
                        .foregroundColor(model.errorMessage != nil || store.lastError != nil
                                         ? .red : MoInkTheme.muted)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.horizontal, 4)
                }
            }
            .padding(14)
        }
        .background(MoInkTheme.paper.edgesIgnoringSafeArea(.all))
        .navigationTitle("编辑")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPicker) {
            PhotoPicker(
                onPick: { image in
                    showPicker = false
                    model.setImage(image)
                },
                onCancel: { showPicker = false }
            )
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 5) {
                Text("图片编辑器")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(MoInkTheme.ink)
                Text("选图、构图、影调、四色量化，直接上屏或存入图库")
                    .font(.system(size: 12))
                    .foregroundColor(MoInkTheme.muted)
            }
            Spacer()
            Text("P3")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.white)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(MoInkTheme.accent)
                .cornerRadius(6)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(MoInkTheme.line, lineWidth: 1))
    }

    private var canvasCard: some View {
        VStack(spacing: 10) {
            GeometryReader { geo in
                let scale = geo.size.width / CGFloat(MoInkFrameGeometry.editorWidth)
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(white: 0.97))

                    if let image = displayImage {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        VStack(spacing: 10) {
                            Image(systemName: "photo.on.rectangle.angled")
                                .font(.system(size: 40))
                                .foregroundColor(MoInkTheme.accent)
                            Text("选择一张照片")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(MoInkTheme.ink)
                            Text("照片会按 552×768 竖屏画布构图")
                                .font(.system(size: 11))
                                .foregroundColor(MoInkTheme.muted)
                            Button("打开相册") { showPicker = true }
                                .buttonStyle(PrimaryButtonStyle())
                                .padding(.top, 2)
                        }
                    }

                    if model.isProcessing {
                        VStack(spacing: 6) {
                            ProgressView()
                            Text("四色预览生成中")
                                .font(.system(size: 11))
                                .foregroundColor(MoInkTheme.muted)
                        }
                        .padding(10)
                        .background(Color.white.opacity(0.88))
                        .cornerRadius(10)
                    }
                }
                .contentShape(Rectangle())
                .clipped()
                .cornerRadius(12)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(MoInkTheme.line, lineWidth: 1))
                .gesture(
                    DragGesture(minimumDistance: 1)
                        .onChanged { value in
                            guard model.source != nil, model.fill else { return }
                            if panStart == nil { panStart = model.offset }
                            let base = panStart ?? .zero
                            model.setOffset(CGSize(
                                width: base.width + value.translation.width / max(scale, 0.001),
                                // CoreGraphics 画布翻转后，视觉上的上下与 UIKit 手势相反。
                                height: base.height - value.translation.height / max(scale, 0.001)
                            ))
                        }
                        .onEnded { _ in panStart = nil }
                )
                .simultaneousGesture(
                    MagnificationGesture()
                        .onChanged { value in
                            guard model.source != nil else { return }
                            if pinchStart == nil { pinchStart = model.zoom }
                            model.setZoom((pinchStart ?? 1) * value)
                        }
                        .onEnded { _ in pinchStart = nil }
                )
            }
            .frame(height: canvasHeight)

            HStack(spacing: 8) {
                Button {
                    showPicker = true
                } label: {
                    Label(model.source == nil ? "选择照片" : "换一张",
                          systemImage: "photo")
                }
                .buttonStyle(SecondaryButtonStyle())

                Button {
                    model.resetTransform()
                } label: {
                    Label("重置构图", systemImage: "arrow.counterclockwise")
                }
                .buttonStyle(SecondaryButtonStyle())
                .disabled(model.source == nil)

                Spacer()
            }

            Text(model.status)
                .font(.system(size: 11))
                .foregroundColor(MoInkTheme.muted)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .background(Color.white)
        .cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(MoInkTheme.line, lineWidth: 1))
    }

    private var displayImage: UIImage? {
        if model.isProcessing {
            return model.liveImage ?? model.previewImage
        }
        return model.previewImage ?? model.liveImage
    }

    private var transformCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("构图")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(MoInkTheme.muted)

            HStack(spacing: 8) {
                Button {
                    model.rotate(by: -1)
                } label: {
                    Label("左转 90°", systemImage: "rotate.left")
                }
                .buttonStyle(SecondaryButtonStyle())

                Button {
                    model.rotate(by: 1)
                } label: {
                    Label("右转 90°", systemImage: "rotate.right")
                }
                .buttonStyle(SecondaryButtonStyle())

                Button {
                    model.toggleFlip()
                } label: {
                    Label("翻转", systemImage: "arrow.left.and.right.righttriangle.left.righttriangle.right")
                }
                .buttonStyle(SecondaryButtonStyle())
            }
            .disabled(model.source == nil)

            HStack {
                Text("画面")
                    .font(.system(size: 12))
                    .foregroundColor(MoInkTheme.muted)
                Picker("画面", selection: Binding(
                    get: { model.fill ? 0 : 1 },
                    set: { model.setFill($0 == 0) }
                )) {
                    Text("填满").tag(0)
                    Text("留白").tag(1)
                }
                .pickerStyle(SegmentedPickerStyle())
                .disabled(model.source == nil)
            }

            HStack {
                Text("画幅")
                    .font(.system(size: 12))
                    .foregroundColor(MoInkTheme.muted)
                Picker("画幅", selection: Binding(
                    get: { model.crop },
                    set: { model.setCrop($0) }
                )) {
                    ForEach(MoInkCrop.allCases) { crop in
                        Text(crop.title).tag(crop)
                    }
                }
                .pickerStyle(MenuPickerStyle())
                .disabled(model.source == nil)
                Spacer()
                Text("矩形外留白，输出仍 552×768")
                    .font(.system(size: 10))
                    .foregroundColor(MoInkTheme.muted)
            }

            if model.crop == .free {
                HStack {
                    Text("宽高比")
                        .font(.system(size: 12))
                        .foregroundColor(MoInkTheme.muted)
                    Slider(value: Binding(
                        get: { model.cropRatio },
                        set: { model.setCropRatio($0) }
                    ), in: 0.5...1.5)
                    .disabled(model.source == nil)
                    Text(String(format: "%.2f", model.cropRatio))
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(MoInkTheme.muted)
                        .frame(width: 42, alignment: .trailing)
                }
            }

            HStack {
                Image(systemName: "minus.magnifyingglass")
                    .foregroundColor(MoInkTheme.muted)
                Slider(value: Binding(
                    get: { Double(model.zoom) },
                    set: { model.setZoom(CGFloat($0)) }
                ), in: 1...3)
                .disabled(model.source == nil || !model.fill)
                Image(systemName: "plus.magnifyingglass")
                    .foregroundColor(MoInkTheme.muted)
                Text(String(format: "%.1f×", model.zoom))
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(MoInkTheme.muted)
                    .frame(width: 42, alignment: .trailing)
            }
        }
        .padding(14)
        .background(Color.white)
        .cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(MoInkTheme.line, lineWidth: 1))
    }

    private var toneCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("影调")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(MoInkTheme.muted)
                Spacer()
                Button("重置") {
                    model.resetTone()
                }
                .font(.system(size: 11))
                .foregroundColor(MoInkTheme.accent)
                .disabled(model.source == nil)
            }

            HStack {
                Text("滤镜")
                    .font(.system(size: 12))
                    .foregroundColor(MoInkTheme.muted)
                Picker("滤镜", selection: Binding(
                    get: { model.filter },
                    set: { model.setFilter($0) }
                )) {
                    ForEach(MoInkFilter.allCases) { filter in
                        Text(filter.title).tag(filter)
                    }
                }
                .pickerStyle(MenuPickerStyle())
                .disabled(model.source == nil)
                Spacer()
                Text("先滤镜，再手动微调")
                    .font(.system(size: 10))
                    .foregroundColor(MoInkTheme.muted)
            }

            toneSlider("亮度", value: Binding(
                get: { model.brightness },
                set: { model.setBrightness($0) }
            ), range: -1...1, display: String(format: "%+.0f", model.brightness * 100))

            toneSlider("对比度", value: Binding(
                get: { model.contrast },
                set: { model.setContrast($0) }
            ), range: -1...1, display: String(format: "%+.0f", model.contrast * 100))

            toneSlider("饱和度", value: Binding(
                get: { model.saturation },
                set: { model.setSaturation($0) }
            ), range: -1...1, display: String(format: "%+.0f", model.saturation * 100))

            Text("影调在自动色阶之后应用，再进入四色量化和抖动；所有调整都会反映到上屏帧。")
                .font(.system(size: 11))
                .foregroundColor(MoInkTheme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .background(Color.white)
        .cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(MoInkTheme.line, lineWidth: 1))
    }

    private func toneSlider(_ title: String,
                            value: Binding<Double>,
                            range: ClosedRange<Double>,
                            display: String) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 12))
                .foregroundColor(MoInkTheme.muted)
                .frame(width: 42, alignment: .leading)
            Slider(value: value, in: range)
                .disabled(model.source == nil)
            Text(display)
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(MoInkTheme.muted)
                .frame(width: 42, alignment: .trailing)
        }
    }

    private var styleCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("四色风格")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(MoInkTheme.muted)

            Picker("风格", selection: Binding(
                get: { model.style },
                set: { model.setStyle($0) }
            )) {
                ForEach(MoInkQuantStyle.allCases) { style in
                    Text(style.title).tag(style)
                }
            }
            .pickerStyle(SegmentedPickerStyle())
            .disabled(model.source == nil)

            HStack {
                Text("抖动")
                    .font(.system(size: 12))
                    .foregroundColor(MoInkTheme.muted)
                Picker("抖动", selection: Binding(
                    get: { model.dither },
                    set: { model.setDither($0) }
                )) {
                    ForEach(MoInkDither.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(MenuPickerStyle())
                .disabled(model.source == nil)
                Spacer()
                if model.dither != .none {
                    Text("强度")
                        .font(.system(size: 11))
                        .foregroundColor(MoInkTheme.muted)
                    Slider(value: Binding(
                        get: { model.strength },
                        set: { model.setStrength($0) }
                    ), in: 0...1)
                    .frame(width: 100)
                    .disabled(model.source == nil)
                }
            }

            Text("自然暖调会先做与网页一致的分通道 γ=1.75、黄/红目标色和自动色阶；灰度只保留明暗。")
                .font(.system(size: 11))
                .foregroundColor(MoInkTheme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .background(Color.white)
        .cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(MoInkTheme.line, lineWidth: 1))
    }

    private var actionCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("发送到设备")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(MoInkTheme.muted)

            HStack(spacing: 10) {
                Button {
                    upload(save: false)
                } label: {
                    Label("上屏预览", systemImage: "display")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(!canUpload)

                Button {
                    upload(save: true)
                } label: {
                    Label("存入图库", systemImage: "square.and.arrow.down")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(SecondaryButtonStyle())
                .disabled(!canUpload || store.channel == .ble)
            }

            Text(store.channel == .ble
                 ? "当前是蓝牙通道：只支持上屏；存图库请切到 WiFi。整帧 106 KB。"
                 : "当前是 WiFi 通道：上屏不占图库；存入图库后到图库页点“显示”。")
                .font(.system(size: 11))
                .foregroundColor(MoInkTheme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .background(Color.white)
        .cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(MoInkTheme.line, lineWidth: 1))
    }

    private var canUpload: Bool {
        model.frameData != nil && !model.isProcessing && !store.busy
    }

    private func upload(save: Bool) {
        guard let data = model.frameData else { return }
        if save && store.channel == .ble {
            return
        }
        store.uploadFrame(data, save: save, show: !save)
    }
}

// MARK: - 系统相册（iOS 14+，不要求整库读取权限）

struct PhotoPicker: UIViewControllerRepresentable {
    var onPick: (UIImage) -> Void
    var onCancel: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration()
        config.filter = .images
        config.selectionLimit = 1
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        private let parent: PhotoPicker

        init(parent: PhotoPicker) {
            self.parent = parent
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            guard let result = results.first,
                  result.itemProvider.canLoadObject(ofClass: UIImage.self) else {
                parent.onCancel()
                return
            }
            result.itemProvider.loadObject(ofClass: UIImage.self) { [weak self] object, _ in
                DispatchQueue.main.async {
                    if let image = object as? UIImage {
                        self?.parent.onPick(image)
                    } else {
                        self?.parent.onCancel()
                    }
                }
            }
        }
    }
}
