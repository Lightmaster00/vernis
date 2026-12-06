import AppKit
import CoreImage
import Vision

enum CutoutError: LocalizedError {
    case badImage, noSubject

    var errorDescription: String? {
        switch self {
        case .badImage: return S.errBadImage
        case .noSubject: return S.errNoSubject
        }
    }
}

/// Background removal with Apple's on-device Vision model (no network, no credits).
enum Cutout {
    static func removeBackground(_ data: Data) async throws -> Data {
        try await Task.detached(priority: .userInitiated) {
            guard let source = CIImage(data: data, options: [.applyOrientationProperty: true]) else { throw CutoutError.badImage }
            let context = CIContext()
            guard let cg = context.createCGImage(source, from: source.extent) else { throw CutoutError.badImage }
            let handler = VNImageRequestHandler(cgImage: cg)
            let request = VNGenerateForegroundInstanceMaskRequest()
            try handler.perform([request])
            guard let observation = request.results?.first, !observation.allInstances.isEmpty else {
                throw CutoutError.noSubject
            }
            let buffer = try observation.generateMaskedImage(ofInstances: observation.allInstances, from: handler,
                                                             croppedToInstancesExtent: false)
            let masked = CIImage(cvPixelBuffer: buffer)
            guard let out = context.createCGImage(masked, from: masked.extent),
                  let png = NSBitmapImageRep(cgImage: out).representation(using: .png, properties: [:]) else {
                throw CutoutError.badImage
            }
            return png
        }.value
    }
}
