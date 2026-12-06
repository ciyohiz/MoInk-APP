import SwiftUI
import UIKit
import Combine

final class EditorModel: ObservableObject {
    @Published var source: UIImage?
    @Published var rotationQuarterTurns: Int = 0
    @Published var flipHorizontal: Bool = false
    @Published var zoom: CGFloat = 1
    @Published var offset: CGSize = .zero
    @Published var fill: Bool = true
    @Published var style: MoInkQuantStyle = .warm
    @Published var dither: MoInkDither = .fs
    @Published var strength: Double = 0.85
    @Published var liveImage: UIImage?
    @Published var previewImage: UIImage?
    @Published var frameData: Data?
    @Published var isProcessing: Bool = false
    @Published var status: String = "选择一张照片开始"
    @Published var errorMessage: String?

    private var previewWork: DispatchWorkItem?
    private var generation: Int = 0

    func setImage(_ image: UIImage) {
        let normalized = ImageTools.normalized(image)
        source = normalized
        rotationQuarterTurns = 0
        flipHorizontal = false
        zoom = 1
        offset = .zero
        fill = true
        previewImage = nil
        frameData = nil
        errorMessage = nil
        refreshLive()
        schedule()
    }

    func rotate(by delta: Int) {
        guard source != nil else { return }
        rotationQuarterTurns = (rotationQuarterTurns + delta + 4) % 4
        clampOffset()
        refreshLive()
        schedule()
    }

    func toggleFlip() {
        guard source != nil else { return }
        flipHorizontal.toggle()
        refreshLive()
        schedule()
    }

    func setFill(_ value: Bool) {
        guard source != nil, fill != value else { return }
        fill = value
        if !value { zoom = 1 }
        offset = .zero
        clampOffset()
        refreshLive()
        schedule()
    }

    func setZoom(_ value: CGFloat) {
        guard source != nil else { return }
        let next = min(max(value, 1), 3)
        guard abs(next - zoom) > 0.0005 else { return }
        zoom = next
        clampOffset()
        refreshLive()
        schedule()
    }

    func setOffset(_ value: CGSize) {
        guard source != nil else { return }
        let next = CGSize(width: value.width, height: value.height)
        guard abs(next.width - offset.width) > 0.2 ||
              abs(next.height - offset.height) > 0.2 else { return }
        offset = next
        clampOffset()
        refreshLive()
        schedule()
    }

    func resetTransform() {
        guard source != nil else { return }
        rotationQuarterTurns = 0
        flipHorizontal = false
        zoom = 1
        offset = .zero
        fill = true
        refreshLive()
        schedule()
    }

    func setStyle(_ value: MoInkQuantStyle) {
        guard style != value else { return }
        style = value
        schedule()
    }

    func setDither(_ value: MoInkDither) {
        guard dither != value else { return }
        dither = value
        schedule()
    }

    func setStrength(_ value: Double) {
        let next = min(max(value, 0), 1)
        guard abs(next - strength) > 0.001 else { return }
        strength = next
        schedule()
    }

    func currentState() -> MoInkEditState? {
        guard let image = source else { return nil }
        return MoInkEditState(image: image,
                              rotationQuarterTurns: rotationQuarterTurns,
                              flipHorizontal: flipHorizontal,
                              zoom: zoom,
                              offset: offset,
                              fill: fill,
                              style: style,
                              dither: dither,
                              strength: strength)
    }

    private func refreshLive() {
        guard let state = currentState() else {
            liveImage = nil
            return
        }
        liveImage = MoInkImageEngine.renderCanvas(state)?.image
    }

    private func schedule() {
        previewWork?.cancel()
        generation += 1
        let token = generation
        frameData = nil
        guard let state = currentState() else {
            previewImage = nil
            isProcessing = false
            status = "选择一张照片开始"
            return
        }

        isProcessing = true
        errorMessage = nil
        status = "正在生成四色预览…"

        let work = DispatchWorkItem { [weak self] in
            guard let self = self else { return }
            let result = MoInkImageEngine.process(state)
            DispatchQueue.main.async {
                guard self.generation == token else { return }
                self.isProcessing = false
                if let result = result {
                    self.previewImage = result.preview
                    self.frameData = result.frame
                    self.status = "已生成 \(result.frame.count / 1024) KB · 552×768 四色"
                } else {
                    self.errorMessage = "画面生成失败，请重新选择照片"
                    self.status = "生成失败"
                }
            }
        }
        previewWork = work
        DispatchQueue.global(qos: .userInitiated).asyncAfter(deadline: .now() + 0.18, execute: work)
    }

    private func clampOffset() {
        guard let image = source?.cgImage else { return }
        let quarter = ((rotationQuarterTurns % 4) + 4) % 4
        let rotatedW = quarter % 2 == 0 ? CGFloat(image.width) : CGFloat(image.height)
        let rotatedH = quarter % 2 == 0 ? CGFloat(image.height) : CGFloat(image.width)
        guard rotatedW > 0, rotatedH > 0 else { return }
        let base = fill
            ? max(CGFloat(MoInkFrameGeometry.editorWidth) / rotatedW,
                  CGFloat(MoInkFrameGeometry.editorHeight) / rotatedH)
            : min(CGFloat(MoInkFrameGeometry.editorWidth) / rotatedW,
                  CGFloat(MoInkFrameGeometry.editorHeight) / rotatedH)
        let scale = base * max(1, zoom)
        let maxX = max(0, (rotatedW * scale - CGFloat(MoInkFrameGeometry.editorWidth)) / 2)
        let maxY = max(0, (rotatedH * scale - CGFloat(MoInkFrameGeometry.editorHeight)) / 2)
        if fill {
            offset.width = min(max(offset.width, -maxX), maxX)
            offset.height = min(max(offset.height, -maxY), maxY)
        } else {
            offset = .zero
        }
    }
}
