import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// Undo target (UndoManager needs an object).
final class UndoBox {
    static let shared = UndoBox()
}

@MainActor
final class EditorState: ObservableObject {
    @Published var selection: UUID?
    @Published var zoom: CGFloat = 1
    @Published var showTemplates = false
    @Published var busy: String?
    /// Magnetic guides shown while a layer moves, in canvas points.
    @Published var guides: (x: [CGFloat], y: [CGFloat]) = ([], [])
    var lastUndoKey: String?
    var lastUndoTime = Date.distantPast
}

@MainActor
struct EditorView: View {
    @Binding var document: VernisDocument
    let fileName: String
    @StateObject private var state = EditorState()
    @Environment(\.undoManager) private var undoManager

    var body: some View {
        HStack(spacing: 0) {
            LayersPanel(canvas: document.canvas, selection: $state.selection, edit: edit)
                .frame(width: 220)
            Divider()
            CanvasArea(document: $document, state: state, edit: edit, commit: commit)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            Divider()
            InspectorView(canvas: document.canvas, selection: state.selection, edit: edit,
                          removeBackground: removeBackground, replaceImage: replaceImage)
                .frame(width: 290)
        }
        .toolbar { toolbar }
        .sheet(isPresented: $state.showTemplates) {
            TemplatePicker { canvas in
                if let canvas { document.canvas = canvas }
                document.isNew = false
                state.selection = nil
                state.showTemplates = false
            }
        }
        .overlay {
            if let busy = state.busy {
                VStack(spacing: 12) {
                    ProgressView()
                    Text(busy).font(.callout)
                }
                .padding(24)
                .background(RoundedRectangle(cornerRadius: 14).fill(.regularMaterial))
            }
        }
        .onAppear { if document.isNew { state.showTemplates = true } }
        .frame(minWidth: 980, minHeight: 620)
    }

    // MARK: Toolbar

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .navigation) {
            Button { state.showTemplates = true } label: { Label(S.templates, systemImage: "square.grid.2x2") }
                .help(S.templates)
        }
        ToolbarItemGroup(placement: .principal) {
            Button { addText() } label: { Label(S.addText, systemImage: "textformat") }
                .help(S.addText).keyboardShortcut("t", modifiers: [.command, .shift])
            Menu {
                ForEach(ShapeKind.allCases) { kind in
                    Button(S.shapeName(kind)) { addShape(kind) }
                }
            } label: { Label(S.addShape, systemImage: "square.on.circle") }
                .help(S.addShape)
            Button { chooseImage() } label: { Label(S.addImage, systemImage: "photo.badge.plus") }
                .help(S.addImage).keyboardShortcut("i", modifiers: [.command, .shift])
            Button { removeBackground() } label: { Label(S.removeBackground, systemImage: "person.crop.rectangle.badge.plus") }
                .help(S.removeBackground)
                .disabled(selectedLayer?.isImage != true)
            Menu {
                ForEach(Palette.all) { palette in
                    Button(palette.id) { edit(nil) { $0 = palette.apply(to: $0) } }
                }
            } label: { Label(S.palettes, systemImage: "paintpalette") }
                .help(S.palettes)
        }
        ToolbarItemGroup(placement: .primaryAction) {
            Button { state.zoom = max(0.25, state.zoom / 1.25) } label: { Label(S.zoomOut, systemImage: "minus.magnifyingglass") }
                .keyboardShortcut("-", modifiers: .command)
            Button { state.zoom = 1 } label: { Text("\(Int(state.zoom * 100)) %").monospacedDigit().frame(minWidth: 48) }
                .keyboardShortcut("0", modifiers: .command)
            Button { state.zoom = min(8, state.zoom * 1.25) } label: { Label(S.zoomIn, systemImage: "plus.magnifyingglass") }
                .keyboardShortcut("+", modifiers: .command)
            Menu {
                Button(S.exportPNG) { Exporter.export(document.canvas, format: .png, suggestedName: fileName + ".png") }
                    .keyboardShortcut("e", modifiers: [.command, .shift])
                Button(S.exportJPEG) { Exporter.export(document.canvas, format: .jpeg, suggestedName: fileName + ".jpg") }
                Button(S.exportStoreSizes) { StoreSizes.exportAll(document.canvas, baseName: fileName) }
                    .help(S.exportStoreSizesHelp)
                Divider()
                Button(S.copyImage) { Exporter.copyToPasteboard(document.canvas) }
                    .keyboardShortcut("c", modifiers: [.command, .shift])
            } label: { Label(S.export, systemImage: "square.and.arrow.up") }
                .help(S.export)
        }
    }

    // MARK: Editing with undo

    private var selectedLayer: Layer? {
        document.canvas.index(of: state.selection).map { document.canvas.layers[$0] }
    }

    /// Changes the canvas and registers one undo step (consecutive edits with the same key are merged).
    func edit(_ key: String?, _ change: (inout Canvas) -> Void) {
        let old = document.canvas
        change(&document.canvas)
        guard old != document.canvas else { return }
        if let key, key == state.lastUndoKey, Date().timeIntervalSince(state.lastUndoTime) < 1.0 {
            state.lastUndoTime = Date()
            return
        }
        state.lastUndoKey = key
        state.lastUndoTime = Date()
        commit(from: old)
    }

    /// Registers undo back to `old` (for gestures that changed the canvas live).
    func commit(from old: Canvas) {
        guard let undoManager, old != document.canvas else { return }
        let binding = $document
        undoManager.registerUndo(withTarget: UndoBox.shared) { _ in
            Self.set(binding, to: old, undo: undoManager)
        }
    }

    private static func set(_ binding: Binding<VernisDocument>, to canvas: Canvas, undo: UndoManager) {
        let current = binding.wrappedValue.canvas
        binding.wrappedValue.canvas = canvas
        undo.registerUndo(withTarget: UndoBox.shared) { _ in
            set(binding, to: current, undo: undo)
        }
    }

    // MARK: Actions

    private func add(_ layer: Layer) {
        edit(nil) { $0.layers.append(layer) }
        state.selection = layer.id
    }

    private func addText() {
        let c = document.canvas
        let frame = CGRect(x: c.width * 0.1, y: c.height * 0.42, width: c.width * 0.8, height: max(80, c.height * 0.16))
        let size = (min(c.width, c.height) * 0.09).rounded()
        add(Layer(name: S.textLayerName, content: .text(S.textPlaceholder, design: .standard, size: size, weight: 700,
                                                        color: RGBA(hex: "#111111"), align: .center), frame: frame))
    }

    private func addShape(_ kind: ShapeKind) {
        let frame = document.canvas.centeredFrame(aspect: kind == .capsule ? 2.5 : 1, fraction: 0.4)
        add(Layer(name: S.shapeName(kind), content: .shape(kind, fill: .solid(RGBA(hex: "#6366F1")), stroke: .clear, strokeWidth: 0),
                  frame: frame, cornerRadius: kind == .rectangle ? 24 : 0))
    }

    private func chooseImage() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = true
        guard panel.runModal() == .OK else { return }
        for url in panel.urls {
            if let data = try? Data(contentsOf: url) { addImage(data, name: url.deletingPathExtension().lastPathComponent, at: nil) }
        }
    }

    /// Adds an image; dropped on the "Screen" placeholder of a template, it takes its place.
    func addImage(_ data: Data, name: String, at point: CGPoint?) {
        guard let image = NSImage(data: data), image.size.width > 0, image.size.height > 0 else { return }
        let aspect = image.size.width / image.size.height
        let canvas = document.canvas
        if let point, let target = canvas.layer(at: point), target.name == Template.screenName,
           let index = canvas.index(of: target.id) {
            let layer = Layer(name: name, content: .image(data: data, adjustments: Adjustments()), frame: target.frame,
                              cornerRadius: target.cornerRadius)
            edit(nil) { $0.layers[index] = layer }
            state.selection = layer.id
            return
        }
        var frame = canvas.centeredFrame(aspect: aspect, fraction: 0.7)
        if let point { frame.origin = CGPoint(x: point.x - frame.width / 2, y: point.y - frame.height / 2) }
        add(Layer(name: name, content: .image(data: data, adjustments: Adjustments()), frame: frame))
    }

    private func removeBackground() {
        guard let layer = selectedLayer, let data = layer.imageData else { return }
        let id = layer.id
        state.busy = S.removingBackground
        Task {
            do {
                let png = try await Cutout.removeBackground(data)
                edit(nil) { canvas in
                    if let i = canvas.index(of: id), let adjustments = canvas.layers[i].adjustments {
                        canvas.layers[i].content = .image(data: png, adjustments: adjustments)
                    }
                }
            } catch {
                let alert = NSAlert()
                alert.messageText = S.removeBackgroundFailed
                alert.informativeText = error.localizedDescription
                alert.runModal()
            }
            state.busy = nil
        }
    }

    private func replaceImage() {
        guard let id = state.selection else { return }
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        guard panel.runModal() == .OK, let url = panel.url, let data = try? Data(contentsOf: url) else { return }
        edit(nil) { canvas in
            if let i = canvas.index(of: id), let adjustments = canvas.layers[i].adjustments {
                canvas.layers[i].content = .image(data: data, adjustments: adjustments)
            }
        }
    }
}

// MARK: - Canvas area

@MainActor
struct CanvasArea: View {
    @Binding var document: VernisDocument
    @ObservedObject var state: EditorState
    let edit: (String?, (inout Canvas) -> Void) -> Void
    let commit: (Canvas) -> Void

    @State private var dragStart: (canvas: Canvas, frame: CGRect, id: UUID)?
    @FocusState private var focused: Bool

    private var canvas: Canvas { document.canvas }

    var body: some View {
        GeometryReader { geo in
            let fit = min((geo.size.width - 80) / canvas.width, (geo.size.height - 80) / canvas.height)
            let scale = max(0.02, fit * state.zoom)
            let size = CGSize(width: canvas.width * scale, height: canvas.height * scale)
            ScrollView([.horizontal, .vertical]) {
                ZStack(alignment: .topLeading) {
                    Checkerboard()
                    CanvasContent(canvas: canvas)
                        .scaleEffect(scale, anchor: .topLeading)
                        .frame(width: size.width, height: size.height, alignment: .topLeading)
                    guides(size: size)
                    selectionOverlay(scale: scale)
                }
                .frame(width: size.width, height: size.height)
                .clipped()
                .shadow(color: .black.opacity(0.25), radius: 18, y: 6)
                .contentShape(Rectangle())
                .gesture(moveGesture(scale: scale))
                .dropDestination(for: URL.self) { urls, location in
                    var handled = false
                    for url in urls {
                        if let data = try? Data(contentsOf: url), NSImage(data: data) != nil {
                            addDropped(data, name: url.deletingPathExtension().lastPathComponent,
                                       at: CGPoint(x: location.x / scale, y: location.y / scale))
                            handled = true
                        }
                    }
                    return handled
                }
                .padding(40)
                .frame(minWidth: geo.size.width, minHeight: geo.size.height)
            }
        }
        .background(Color(nsColor: .underPageBackgroundColor))
        .focusable()
        .focused($focused)
        .focusEffectDisabled()
        .onDeleteCommand { deleteSelection() }
        .onMoveCommand { direction in nudge(direction) }
        .onPasteCommand(of: [.png, .tiff, .fileURL]) { _ in paste() }
    }

    // MARK: Overlays

    @ViewBuilder private func guides(size: CGSize) -> some View {
        if dragStart != nil {
            let scale = size.width / max(1, canvas.width)
            ForEach(state.guides.x, id: \.self) { x in
                Rectangle().fill(Color.pink).frame(width: 1, height: size.height).offset(x: x * scale)
                    .allowsHitTesting(false)
            }
            ForEach(state.guides.y, id: \.self) { y in
                Rectangle().fill(Color.pink).frame(width: size.width, height: 1).offset(y: y * scale)
                    .allowsHitTesting(false)
            }
        }
    }

    @ViewBuilder private func selectionOverlay(scale: CGFloat) -> some View {
        if let index = canvas.index(of: state.selection) {
            let layer = canvas.layers[index]
            let f = CGRect(x: layer.frame.minX * scale, y: layer.frame.minY * scale,
                           width: layer.frame.width * scale, height: layer.frame.height * scale)
            ZStack(alignment: .topLeading) {
                Rectangle()
                    .strokeBorder(Color.accentColor, lineWidth: 1.5)
                    .frame(width: f.width, height: f.height)
                    .rotationEffect(.degrees(layer.rotation))
                    .offset(x: f.minX, y: f.minY)
                    .allowsHitTesting(false)
                if layer.rotation == 0 && !layer.locked {
                    ForEach(0..<4, id: \.self) { corner in
                        handle(corner: corner, layer: layer, scale: scale)
                            .offset(x: (corner == 1 || corner == 2 ? f.maxX : f.minX) - 6,
                                    y: (corner >= 2 ? f.maxY : f.minY) - 6)
                    }
                }
            }
        }
    }

    private func handle(corner: Int, layer: Layer, scale: CGFloat) -> some View {
        Circle()
            .fill(Color.white)
            .overlay(Circle().strokeBorder(Color.accentColor, lineWidth: 2))
            .frame(width: 12, height: 12)
            .contentShape(Rectangle().inset(by: -6))
            .gesture(
                DragGesture(minimumDistance: 1)
                    .onChanged { value in
                        if dragStart == nil { dragStart = (canvas, layer.frame, layer.id) }
                        guard let start = dragStart, let i = canvas.index(of: start.id) else { return }
                        let shift = NSEvent.modifierFlags.contains(.shift)
                        let keepAspect = layer.isImage ? !shift : shift
                        let t = CGSize(width: value.translation.width / scale, height: value.translation.height / scale)
                        document.canvas.layers[i].frame = Geometry.resize(start.frame, corner: corner, by: t, keepAspect: keepAspect)
                    }
                    .onEnded { _ in
                        if let start = dragStart { commit(start.canvas) }
                        dragStart = nil
                    }
            )
    }

    // MARK: Gestures

    private func moveGesture(scale: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                focused = true
                if dragStart == nil {
                    let p = CGPoint(x: value.startLocation.x / scale, y: value.startLocation.y / scale)
                    // Keep the selection when the press lands inside it (lets you move a layer under another one).
                    let current = canvas.index(of: state.selection).map { canvas.layers[$0] }
                    let hit = (current.map { $0.frame.contains(p) && !$0.hidden } ?? false) ? current : canvas.layer(at: p)
                    state.selection = hit?.id
                    guard let hit, !hit.locked else { return }
                    dragStart = (canvas, hit.frame, hit.id)
                }
                guard let start = dragStart, let i = canvas.index(of: start.id) else { return }
                let moved = start.frame.offsetBy(dx: value.translation.width / scale, dy: value.translation.height / scale)
                // ⌘ while dragging: no magnet.
                if NSEvent.modifierFlags.contains(.command) {
                    state.guides = ([], [])
                    document.canvas.layers[i].frame = moved
                } else {
                    let others = canvas.layers.filter { $0.id != start.id && !$0.hidden }.map(\.frame)
                    let snapped = Snapping.snap(moved, canvas: canvas.size, others: others, tolerance: 6 / scale)
                    state.guides = (snapped.xGuides, snapped.yGuides)
                    document.canvas.layers[i].frame = snapped.frame
                }
            }
            .onEnded { _ in
                if let start = dragStart { commit(start.canvas) }
                dragStart = nil
                state.guides = ([], [])
            }
    }

    // MARK: Keyboard

    private func deleteSelection() {
        guard let id = state.selection else { return }
        edit(nil) { $0.layers.removeAll { $0.id == id } }
        state.selection = nil
    }

    private func nudge(_ direction: MoveCommandDirection) {
        guard let id = state.selection else { return }
        let step: CGFloat = NSEvent.modifierFlags.contains(.shift) ? 10 : 1
        var d = CGSize.zero
        switch direction {
        case .left: d.width = -step
        case .right: d.width = step
        case .up: d.height = -step
        case .down: d.height = step
        @unknown default: break
        }
        edit("nudge") { c in
            if let i = c.index(of: id) { c.layers[i].frame = c.layers[i].frame.offsetBy(dx: d.width, dy: d.height) }
        }
    }

    private func paste() {
        let pb = NSPasteboard.general
        if let urls = pb.readObjects(forClasses: [NSURL.self]) as? [URL], let url = urls.first,
           let data = try? Data(contentsOf: url), NSImage(data: data) != nil {
            addDropped(data, name: url.deletingPathExtension().lastPathComponent, at: nil)
        } else if let data = pb.data(forType: .png) ?? pb.data(forType: .tiff) {
            let png = NSBitmapImageRep(data: data)?.representation(using: .png, properties: [:]) ?? data
            addDropped(png, name: S.pastedImage, at: nil)
        }
    }

    private func addDropped(_ data: Data, name: String, at point: CGPoint?) {
        guard let image = NSImage(data: data), image.size.width > 0 else { return }
        if let point, let target = canvas.layer(at: point), target.name == Template.screenName {
            let replacement = Layer(name: name, content: .image(data: data, adjustments: Adjustments()),
                                    frame: target.frame, cornerRadius: target.cornerRadius)
            edit(nil) { c in if let i = c.index(of: target.id) { c.layers[i] = replacement } }
            state.selection = replacement.id
            return
        }
        var frame = canvas.centeredFrame(aspect: image.size.width / image.size.height, fraction: 0.7)
        if let point { frame.origin = CGPoint(x: point.x - frame.width / 2, y: point.y - frame.height / 2) }
        let layer = Layer(name: name, content: .image(data: data, adjustments: Adjustments()), frame: frame)
        edit(nil) { $0.layers.append(layer) }
        state.selection = layer.id
    }
}

struct Checkerboard: View {
    var body: some View {
        SwiftUI.Canvas { context, size in
            let s: CGFloat = 10
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.white))
            var y: CGFloat = 0
            var row = 0
            while y < size.height {
                var x: CGFloat = row % 2 == 0 ? 0 : s
                while x < size.width {
                    context.fill(Path(CGRect(x: x, y: y, width: s, height: s)), with: .color(Color(white: 0.88)))
                    x += s * 2
                }
                y += s
                row += 1
            }
        }
    }
}

// MARK: - Layers

@MainActor
struct LayersPanel: View {
    let canvas: Canvas
    @Binding var selection: UUID?
    let edit: (String?, (inout Canvas) -> Void) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(S.layers).font(.headline).padding(.horizontal, 12).padding(.top, 12).padding(.bottom, 6)
            List(selection: $selection) {
                ForEach(canvas.layers.reversed()) { layer in
                    row(layer).tag(layer.id)
                        .contextMenu { menu(layer) }
                }
                .onMove { from, to in
                    edit(nil) { c in
                        // The list shows the top layer first: convert to array order.
                        var reversed = Array(c.layers.reversed())
                        reversed.move(fromOffsets: from, toOffset: to)
                        c.layers = reversed.reversed()
                    }
                }
            }
            .listStyle(.sidebar)
            if canvas.layers.isEmpty {
                Text(S.noLayers).font(.callout).foregroundStyle(.secondary).padding(12)
            }
        }
    }

    private func row(_ layer: Layer) -> some View {
        HStack(spacing: 8) {
            Image(systemName: layer.symbol).frame(width: 18).foregroundStyle(.secondary)
            Text(layer.name).lineLimit(1).opacity(layer.hidden ? 0.45 : 1)
            Spacer()
            Button { toggle(layer.id, \.locked) } label: {
                Image(systemName: layer.locked ? "lock.fill" : "lock.open").font(.caption)
            }
            .buttonStyle(.borderless).opacity(layer.locked ? 1 : 0.35)
            Button { toggle(layer.id, \.hidden) } label: {
                Image(systemName: layer.hidden ? "eye.slash" : "eye").font(.caption)
            }
            .buttonStyle(.borderless).opacity(layer.hidden ? 1 : 0.5)
        }
    }

    @ViewBuilder private func menu(_ layer: Layer) -> some View {
        Button(S.duplicate) {
            var copy = layer
            copy.id = UUID()
            copy.name += " 2"
            copy.frame = copy.frame.offsetBy(dx: 20, dy: 20)
            edit(nil) { c in
                if let i = c.index(of: layer.id) { c.layers.insert(copy, at: i + 1) }
            }
            selection = copy.id
        }
        Button(S.bringToFront) { reorder(layer.id) { c, i in let l = c.layers.remove(at: i); c.layers.append(l) } }
        Button(S.sendToBack) { reorder(layer.id) { c, i in let l = c.layers.remove(at: i); c.layers.insert(l, at: 0) } }
        Divider()
        Button(S.delete, role: .destructive) {
            edit(nil) { $0.layers.removeAll { $0.id == layer.id } }
            if selection == layer.id { selection = nil }
        }
    }

    private func toggle(_ id: UUID, _ key: WritableKeyPath<Layer, Bool>) {
        edit(nil) { c in if let i = c.index(of: id) { c.layers[i][keyPath: key].toggle() } }
    }

    private func reorder(_ id: UUID, _ change: @escaping (inout Canvas, Int) -> Void) {
        edit(nil) { c in if let i = c.index(of: id) { change(&c, i) } }
    }
}

// MARK: - Templates

@MainActor
struct TemplatePicker: View {
    let done: (Canvas?) -> Void
    @State private var customWidth = 1080.0
    @State private var customHeight = 1080.0

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(S.newDesign).font(.title2.weight(.bold))
            Text(S.templates).font(.headline)
            ScrollView(.horizontal) {
                HStack(spacing: 14) {
                    ForEach(Template.all) { template in
                        let canvas = template.make()
                        Button { done(canvas) } label: {
                            VStack(spacing: 6) {
                                thumbnail(canvas)
                                Text(template.name).font(.callout)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.bottom, 6)
            }
            Text(S.blankCanvas).font(.headline)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
                ForEach(CanvasPreset.all) { preset in
                    Button {
                        done(Canvas(width: preset.size.width, height: preset.size.height, background: .solid(.white)))
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: preset.symbol).font(.title2)
                            Text(preset.name).font(.callout).lineLimit(1)
                            Text("\(Int(preset.size.width)) × \(Int(preset.size.height))").font(.caption).foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.primary.opacity(0.06)))
                    }
                    .buttonStyle(.plain)
                }
            }
            HStack {
                Text(S.customSize)
                TextField("W", value: $customWidth, format: .number).frame(width: 70)
                Text("×")
                TextField("H", value: $customHeight, format: .number).frame(width: 70)
                Button(S.create) {
                    done(Canvas(width: max(16, min(8000, customWidth)), height: max(16, min(8000, customHeight)), background: .solid(.white)))
                }
                Spacer()
                Button(S.cancel) { done(nil) }.keyboardShortcut(.cancelAction)
            }
        }
        .padding(24)
        .frame(width: 760)
    }

    private func thumbnail(_ canvas: Canvas) -> some View {
        let box: CGFloat = 150
        let scale = min(box / canvas.width, box / canvas.height)
        return CanvasContent(canvas: canvas)
            .scaleEffect(scale, anchor: .topLeading)
            .frame(width: canvas.width * scale, height: canvas.height * scale, alignment: .topLeading)
            .background(Checkerboard())
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .frame(width: box, height: box)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.primary.opacity(0.05)))
    }
}
