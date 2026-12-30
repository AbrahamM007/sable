import AppKit
import Metal
import MetalKit
import SwiftUI

enum MetalFieldMode: Int32 {
    case ambientChassis = 0
    case launchAperture = 1
    case activeInference = 2
}

private struct FieldUniforms {
    var time: Float
    var intensity: Float
    var resolution: SIMD2<Float>
    var mode: Int32
    var pad0: Int32 = 0
    var pad1: Int32 = 0
    var pad2: Int32 = 0
}

private let sableMetalShaderSource = """
#include <metal_stdlib>
using namespace metal;

struct VertexOut {
    float4 position [[position]];
    float2 uv;
};

struct FieldUniforms {
    float time;
    float intensity;
    float2 resolution;
    int mode;
    int pad0;
    int pad1;
    int pad2;
};

vertex VertexOut sable_fullscreen_vertex(uint vid [[vertex_id]]) {
    float2 pos[3] = {
        float2(-1.0, -1.0),
        float2( 3.0, -1.0),
        float2(-1.0,  3.0)
    };
    VertexOut out;
    out.position = float4(pos[vid], 0.0, 1.0);
    out.uv = (pos[vid] + 1.0) * 0.5;
    return out;
}

float hash21(float2 p) {
    p = fract(p * float2(127.1, 311.7));
    p += dot(p, p + 34.53);
    return fract(p.x * p.y);
}

float valueNoise(float2 p) {
    float2 i = floor(p);
    float2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash21(i);
    float b = hash21(i + float2(1.0, 0.0));
    float c = hash21(i + float2(0.0, 1.0));
    float d = hash21(i + float2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float architecturalConcrete(float2 uv, float2 res) {
    // Tactile cast architectural white concrete: fine mineral pores + gentle poured trowel clouds
    float pores = hash21(floor(uv * res * 0.55));
    float clouds = valueNoise(uv * float2(3.6, 2.8));
    float trowel = valueNoise(uv * float2(11.0, 9.0));
    float microPore = smoothstep(0.92, 1.0, pores) * -0.45;
    return (clouds * 0.52 + trowel * 0.30 + pores * 0.18 - 0.5) + microPore * 0.14;
}

fragment float4 sable_atmosphere_fragment(VertexOut in [[stage_in]], constant FieldUniforms &u [[buffer(0)]]) {
    float2 uv = in.uv;
    float aspect = u.resolution.x / max(u.resolution.y, 1.0);
    float t = u.time;

    // Authentic architectural cast white concrete (#F0EEE9) — noticeably mineral & matte
    float3 concreteBase = float3(0.941, 0.933, 0.916);
    float tex = architecturalConcrete(uv, u.resolution);

    if (u.mode == 1) {
        // LAUNCH: Sunlit gallery wall with warm diagonal architectural light shaft
        float reveal = clamp(u.intensity, 0.0, 1.0);
        float diag = (uv.x * 0.68 + (1.0 - uv.y) * 0.48);
        float sunBand = exp(-pow((diag - mix(0.22, 0.52, reveal)) * 2.3, 2.0)) * reveal;
        float3 col = concreteBase - float3(0.025, 0.024, 0.022) * (1.0 - reveal);
        col += float3(0.042, 0.032, 0.018) * sunBand;
        col += tex * 0.045;
        return float4(clamp(col, 0.0, 1.0), 1.0);
    }

    if (u.mode == 2) {
        // ACTIVE: Subtle warm sunlit oak shimmer across upper edge
        float breath = sin(t * 1.1) * 0.5 + 0.5;
        float topEdge = exp(-(1.0 - uv.y) * 7.0);
        float3 col = concreteBase;
        col += float3(0.035, 0.020, 0.005) * topEdge * (0.4 + 0.6 * breath) * clamp(u.intensity, 0.3, 1.0);
        col += tex * 0.042;
        return float4(clamp(col, 0.0, 1.0), 1.0);
    }

    // AMBIENT: Cast concrete gallery wall with sculptural daylight gradient
    float drift = sin(t * 0.07) * 0.04;
    float topSun = exp(-length((uv - float2(0.20 + drift, 0.96)) * float2(aspect * 0.6, 1.0)) * 1.1);
    float bottomShade = exp(-length((uv - float2(0.88, 0.05)) * float2(aspect * 0.65, 1.0)) * 1.3);

    float3 col = concreteBase;
    col += float3(0.032, 0.027, 0.020) * topSun;
    col -= float3(0.034, 0.033, 0.032) * bottomShade;
    col += tex * 0.042;
    return float4(clamp(col, 0.0, 1.0), 1.0);
}
"""

struct MetalAtmosphereView: NSViewRepresentable {
    var mode: MetalFieldMode = .ambientChassis
    var intensity: Double = 1.0

    func makeCoordinator() -> Renderer {
        Renderer(mode: mode, intensity: Float(intensity))
    }

    func makeNSView(context: Context) -> MTKView {
        let view = MTKView()
        view.device = MTLCreateSystemDefaultDevice()
        view.colorPixelFormat = .bgra8Unorm
        view.clearColor = MTLClearColor(red: 0.941, green: 0.933, blue: 0.916, alpha: 1.0)
        view.preferredFramesPerSecond = mode == .launchAperture ? 60 : 20
        view.enableSetNeedsDisplay = false
        view.isPaused = false
        view.layer?.isOpaque = true
        context.coordinator.setup(view: view)
        view.delegate = context.coordinator
        return view
    }

    func updateNSView(_ nsView: MTKView, context: Context) {
        context.coordinator.mode = mode
        context.coordinator.intensity = Float(intensity)
        nsView.preferredFramesPerSecond = mode == .ambientChassis ? 18 : 60
    }

    final class Renderer: NSObject, MTKViewDelegate {
        var mode: MetalFieldMode
        var intensity: Float
        private var commandQueue: MTLCommandQueue?
        private var pipelineState: MTLRenderPipelineState?
        private let startTime = CACurrentMediaTime()

        init(mode: MetalFieldMode, intensity: Float) {
            self.mode = mode
            self.intensity = intensity
            super.init()
        }

        @MainActor
        func setup(view: MTKView) {
            guard let device = view.device else { return }
            commandQueue = device.makeCommandQueue()
            do {
                let library = try device.makeLibrary(source: sableMetalShaderSource, options: nil)
                let desc = MTLRenderPipelineDescriptor()
                desc.vertexFunction = library.makeFunction(name: "sable_fullscreen_vertex")
                desc.fragmentFunction = library.makeFunction(name: "sable_atmosphere_fragment")
                desc.colorAttachments[0].pixelFormat = view.colorPixelFormat
                pipelineState = try device.makeRenderPipelineState(descriptor: desc)
            } catch {
                pipelineState = nil
            }
        }

        func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

        func draw(in view: MTKView) {
            guard
                let pipelineState,
                let commandQueue,
                let descriptor = view.currentRenderPassDescriptor,
                let drawable = view.currentDrawable,
                let commandBuffer = commandQueue.makeCommandBuffer(),
                let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: descriptor)
            else { return }

            var uniforms = FieldUniforms(
                time: Float(CACurrentMediaTime() - startTime),
                intensity: intensity,
                resolution: SIMD2<Float>(Float(view.drawableSize.width), Float(view.drawableSize.height)),
                mode: mode.rawValue
            )

            encoder.setRenderPipelineState(pipelineState)
            encoder.setFragmentBytes(&uniforms, length: MemoryLayout<FieldUniforms>.stride, index: 0)
            encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
            encoder.endEncoding()

            commandBuffer.present(drawable)
            commandBuffer.commit()
        }
    }
}
