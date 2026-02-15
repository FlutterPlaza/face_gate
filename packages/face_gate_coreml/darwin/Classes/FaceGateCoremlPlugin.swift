import Foundation
import CoreML
import CoreGraphics
import Accelerate

#if os(iOS)
import Flutter
import UIKit
#elseif os(macOS)
import FlutterMacOS
import AppKit
#endif

public class FaceGateCoremlPlugin: NSObject, FlutterPlugin {
    private var model: MLModel?
    private let processingQueue = DispatchQueue(label: "dev.facegate.coreml", qos: .userInitiated)

    private static let modelWidth = 200
    private static let modelHeight = 200

    public static func register(with registrar: FlutterPluginRegistrar) {
        #if os(iOS)
        let messenger = registrar.messenger()
        #elseif os(macOS)
        let messenger = registrar.messenger
        #endif

        let channel = FlutterMethodChannel(name: "face_gate_coreml", binaryMessenger: messenger)
        let instance = FaceGateCoremlPlugin()
        registrar.addMethodCallDelegate(instance, channel: channel)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "initialize":
            initialize(result: result)
        case "estimateAge":
            guard let args = call.arguments as? [String: Any],
                  let imageBytes = args["imageBytes"] as? FlutterStandardTypedData else {
                result(FlutterError(code: "INVALID_ARGS", message: "Missing imageBytes", details: nil))
                return
            }
            estimateAge(imageData: imageBytes.data, result: result)
        case "dispose":
            disposeModel(result: result)
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private func initialize(result: @escaping FlutterResult) {
        processingQueue.async { [weak self] in
            guard let self = self else { return }

            guard let modelURL = Bundle(for: type(of: self)).url(
                forResource: "AgeEstimation",
                withExtension: "mlmodelc"
            ) else {
                DispatchQueue.main.async {
                    result(FlutterError(
                        code: "MODEL_NOT_FOUND",
                        message: "AgeEstimation.mlmodelc not found in plugin bundle",
                        details: nil
                    ))
                }
                return
            }

            do {
                self.model = try MLModel(contentsOf: modelURL)
                DispatchQueue.main.async {
                    result(nil)
                }
            } catch {
                DispatchQueue.main.async {
                    result(FlutterError(
                        code: "MODEL_LOAD_ERROR",
                        message: "Failed to load CoreML model: \(error.localizedDescription)",
                        details: nil
                    ))
                }
            }
        }
    }

    private func estimateAge(imageData: Data, result: @escaping FlutterResult) {
        guard let model = self.model else {
            result(FlutterError(code: "NOT_INITIALIZED", message: "Call initialize() first", details: nil))
            return
        }

        processingQueue.async {
            guard let cgImage = self.cgImage(from: imageData) else {
                DispatchQueue.main.async {
                    result(FlutterError(code: "IMAGE_DECODE_ERROR", message: "Failed to decode image bytes", details: nil))
                }
                return
            }

            do {
                let multiArray = try self.preprocessImage(cgImage)

                let input = try MLDictionaryFeatureProvider(dictionary: ["x": MLFeatureValue(multiArray: multiArray)])
                let output = try model.prediction(from: input)

                guard let outputArray = output.featureValue(for: "fully_connected_25_relu")?.multiArrayValue else {
                    DispatchQueue.main.async {
                        result(FlutterError(code: "NO_RESULT", message: "No inference result", details: nil))
                    }
                    return
                }

                // Model output is age / 116, multiply back
                let rawAge = outputArray[0].doubleValue * 116.0
                let clampedAge = min(max(rawAge, 0.0), 120.0)

                DispatchQueue.main.async {
                    result(clampedAge)
                }
            } catch {
                DispatchQueue.main.async {
                    result(FlutterError(
                        code: "INFERENCE_ERROR",
                        message: "CoreML inference failed: \(error.localizedDescription)",
                        details: nil
                    ))
                }
            }
        }
    }

    /// Resize CGImage to 200x200, normalize to [-1, 1], and produce NCHW MLMultiArray.
    private func preprocessImage(_ cgImage: CGImage) throws -> MLMultiArray {
        let w = FaceGateCoremlPlugin.modelWidth
        let h = FaceGateCoremlPlugin.modelHeight

        // Draw into 200x200 RGBA bitmap
        guard let context = CGContext(
            data: nil,
            width: w,
            height: h,
            bitsPerComponent: 8,
            bytesPerRow: w * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else {
            throw NSError(domain: "FaceGateCoreml", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to create bitmap context"])
        }

        context.interpolationQuality = .high
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: w, height: h))

        guard let pixelData = context.data else {
            throw NSError(domain: "FaceGateCoreml", code: 2, userInfo: [NSLocalizedDescriptionKey: "Failed to get pixel data"])
        }

        let pixels = pixelData.bindMemory(to: UInt8.self, capacity: w * h * 4)

        // Create MLMultiArray with shape [1, 3, 200, 200] (NCHW)
        let shape: [NSNumber] = [1, 3, NSNumber(value: h), NSNumber(value: w)]
        let multiArray = try MLMultiArray(shape: shape, dataType: .float32)
        let ptr = multiArray.dataPointer.bindMemory(to: Float32.self, capacity: 1 * 3 * h * w)

        let channelStride = h * w

        for y in 0..<h {
            for x in 0..<w {
                let pixelIndex = (y * w + x) * 4 // RGBX layout
                let spatialIndex = y * w + x

                let r = Float32(pixels[pixelIndex])
                let g = Float32(pixels[pixelIndex + 1])
                let b = Float32(pixels[pixelIndex + 2])

                // Normalize to [-1, 1]
                ptr[0 * channelStride + spatialIndex] = (r - 127.5) / 127.5
                ptr[1 * channelStride + spatialIndex] = (g - 127.5) / 127.5
                ptr[2 * channelStride + spatialIndex] = (b - 127.5) / 127.5
            }
        }

        return multiArray
    }

    private func disposeModel(result: @escaping FlutterResult) {
        model = nil
        result(nil)
    }

    private func cgImage(from data: Data) -> CGImage? {
        #if os(iOS)
        guard let uiImage = UIImage(data: data) else { return nil }
        return uiImage.cgImage
        #elseif os(macOS)
        guard let nsImage = NSImage(data: data) else { return nil }
        var rect = CGRect(x: 0, y: 0, width: nsImage.size.width, height: nsImage.size.height)
        return nsImage.cgImage(forProposedRect: &rect, context: nil, hints: nil)
        #endif
    }
}
