import SwiftUI
import UniformTypeIdentifiers

extension UTType {
    static let vernisDocument = UTType(exportedAs: "com.lightmaster.vernis.document")
}

/// A .vernis file: the canvas as JSON (images embedded).
struct VernisDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.vernisDocument] }

    var canvas: Canvas
    /// A brand-new document shows the template picker.
    var isNew: Bool

    init() {
        canvas = Canvas(width: 1080, height: 1080, background: .solid(.white))
        isNew = true
    }

    init(canvas: Canvas) {
        self.canvas = canvas
        isNew = false
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        canvas = try Self.decode(data)
        isNew = false
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: try Self.encode(canvas))
    }

    static func encode(_ canvas: Canvas) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(canvas)
    }

    static func decode(_ data: Data) throws -> Canvas {
        try JSONDecoder().decode(Canvas.self, from: data)
    }
}
