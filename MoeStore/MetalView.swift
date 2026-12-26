import SwiftUI
import MetalKit

/// A fragment shader drawn into its own layer, at whatever resolution we ask for.
/// It only redraws when its inputs change; Core Animation scales and moves it for free.
struct MetalView: UIViewRepresentable {
    let fragment: String, pixels: CGSize, uniforms: [Float]
    var table: [Float] = []

    func makeUIView(context: Context) -> Surface { Surface(fragment: fragment, table: table) }
    func updateUIView(_ view: Surface, context: Context) { view.update(pixels: pixels, uniforms: uniforms) }

    final class Surface: UIView {
        override class var layerClass: AnyClass { CAMetalLayer.self }
        private static let device = MTLCreateSystemDefaultDevice()!
        private static let queue = device.makeCommandQueue()!
        private static let library = device.makeDefaultLibrary()!
        private let pipeline: MTLRenderPipelineState
        private let table: MTLBuffer?
        private var uniforms: [Float] = []
        private var dirty = false
        private var metal: CAMetalLayer { layer as! CAMetalLayer }

        init(fragment: String, table: [Float]) {
            let d = MTLRenderPipelineDescriptor()
            d.vertexFunction = Self.library.makeFunction(name: "fullScreen")
            d.fragmentFunction = Self.library.makeFunction(name: fragment)
            d.colorAttachments[0].pixelFormat = .bgra8Unorm
            pipeline = try! Self.device.makeRenderPipelineState(descriptor: d)
            self.table = table.isEmpty ? nil : Self.device.makeBuffer(bytes: table, length: table.count * 4)
            super.init(frame: .zero)
            isUserInteractionEnabled = false
            metal.device = Self.device
            metal.pixelFormat = .bgra8Unorm
        }
        required init?(coder: NSCoder) { fatalError() }

        func update(pixels: CGSize, uniforms: [Float]) {
            if pixels != metal.drawableSize || uniforms != self.uniforms {
                metal.drawableSize = pixels
                self.uniforms = uniforms
                dirty = true
            }
            render() // does nothing when clean; retries a draw that failed
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            render()
        }

        private func render() {
            guard dirty, window != nil, let drawable = metal.nextDrawable(),
                  let commands = Self.queue.makeCommandBuffer() else { return }
            let pass = MTLRenderPassDescriptor()
            pass.colorAttachments[0].texture = drawable.texture
            pass.colorAttachments[0].loadAction = .dontCare
            pass.colorAttachments[0].storeAction = .store
            guard let encoder = commands.makeRenderCommandEncoder(descriptor: pass) else { return }
            encoder.setRenderPipelineState(pipeline)
            encoder.setFragmentBytes(uniforms, length: uniforms.count * 4, index: 0)
            if let table { encoder.setFragmentBuffer(table, offset: 0, index: 1) }
            encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
            encoder.endEncoding()
            commands.present(drawable)
            commands.commit()
            dirty = false
        }
    }
}
