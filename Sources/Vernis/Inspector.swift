import AppKit
import SwiftUI

@MainActor
struct InspectorView: View {
    let canvas: Canvas
    let selection: UUID?
    let edit: (String?, (inout Canvas) -> Void) -> Void
    let removeBackground: () -> Void
    let replaceImage: () -> Void

    var body: some View {
        Form {
            if let index = canvas.index(of: selection) {
                layerSections(canvas.layers[index])
            } else {
                canvasSections
            }
        }
        .formStyle(.grouped)
    }

    // MARK: Canvas

    @ViewBuilder private var canvasSections: some View {
        Section(S.canvasHeader) {
            Picker(S.size, selection: Binding(
                get: { CanvasPreset.all.first { $0.size == canvas.size }?.id ?? "custom" },
                set: { id in
                    guard let preset = CanvasPreset.all.first(where: { $0.id == id }) else { return }
                    edit(nil) { $0.width = preset.size.width; $0.height = preset.size.height }
                })) {
                ForEach(CanvasPreset.all) { Text($0.name).tag($0.id) }
                Text(S.customSize).tag("custom")
            }
            HStack {
                number("W", Binding(get: { canvas.width }, set: { v in edit("w") { $0.width = max(16, min(8000, v)) } }))
                number("H", Binding(get: { canvas.height }, set: { v in edit("h") { $0.height = max(16, min(8000, v)) } }))
            }
        }
        Section(S.background) {
            FillEditor(fill: Binding(get: { canvas.background }, set: { v in edit("bg") { $0.background = v } }))
        }
        Section(S.palettes) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 8) {
                ForEach(Palette.all) { palette in
                    Button { edit(nil) { $0 = palette.apply(to: $0) } } label: {
                        VStack(spacing: 4) {
                            HStack(spacing: 0) {
                                ForEach(0..<4, id: \.self) { i in Rectangle().fill(palette.colors[i].color) }
                            }
                            .frame(height: 22)
                            .clipShape(RoundedRectangle(cornerRadius: 5))
                            .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(Color.primary.opacity(0.15)))
                            Text(palette.id).font(.caption)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        Section {
            Text(S.canvasTip).font(.callout).foregroundStyle(.secondary)
        }
    }

    // MARK: Layer

    @ViewBuilder private func layerSections(_ layer: Layer) -> some View {
        let id = layer.id
        Section(S.layerHeader) {
            TextField(S.name, text: bind(id, \.name, "name"))
            HStack {
                number("X", bind(id, \.frame.origin.x, "x"))
                number("Y", bind(id, \.frame.origin.y, "y"))
            }
            HStack {
                number("W", bind(id, \.frame.size.width, "w"))
                number("H", bind(id, \.frame.size.height, "h"))
            }
            HStack(spacing: 4) {
                ForEach(Snapping.Alignment.allCases) { alignment in
                    Button {
                        edit("align") { c in
                            if let i = c.index(of: id) { c.layers[i].frame = Snapping.align(c.layers[i].frame, alignment, canvas: c.size) }
                        }
                    } label: { Image(systemName: alignment.symbol).frame(maxWidth: .infinity) }
                    .help(alignment.title)
                    .accessibilityLabel(alignment.title)
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            slider(S.rotation, bind(id, \.rotation, "rotation"), -180...180, unit: "°")
            slider(S.opacity, bind(id, \.opacity, "opacity"), 0...1, percent: true)
            if !layer.isText {
                slider(S.cornerRadius, bind(id, \.cornerRadius, "radius"), 0...max(1, min(layer.frame.width, layer.frame.height) / 2))
            }
        }

        if layer.textProps != nil {
            textSection(id)
        }
        if layer.shapeProps != nil {
            shapeSection(id)
        }
        if layer.adjustments != nil {
            imageSection(id)
        }

        Section(S.shadow) {
            Toggle(S.shadow, isOn: Binding(
                get: { layer.shadow != nil },
                set: { on in edit(nil) { c in if let i = c.index(of: id) { c.layers[i].shadow = on ? LayerShadow() : nil } } }))
            if layer.shadow != nil {
                ColorPicker(S.color, selection: colorBind(Binding(
                    get: { layer.shadow?.color ?? .black },
                    set: { v in edit("shadowColor") { c in if let i = c.index(of: id) { c.layers[i].shadow?.color = v } } })),
                            supportsOpacity: true)
                slider(S.blurRadius, Binding(
                    get: { layer.shadow?.radius ?? 0 },
                    set: { v in edit("shadowRadius") { c in if let i = c.index(of: id) { c.layers[i].shadow?.radius = v } } }), 0...120)
                slider(S.offset, Binding(
                    get: { layer.shadow?.y ?? 0 },
                    set: { v in edit("shadowY") { c in if let i = c.index(of: id) { c.layers[i].shadow?.y = v } } }), -60...60)
            }
        }
    }

    private func textSection(_ id: UUID) -> some View {
        let props = Binding<TextProps>(
            get: { canvas.index(of: id).flatMap { canvas.layers[$0].textProps } ?? TextProps(text: "", design: .standard, size: 12, weight: 400, color: .black, align: .center) },
            set: { v in edit("text") { c in if let i = c.index(of: id) { c.layers[i].textProps = v } } })
        return Section(S.textHeader) {
            TextEditor(text: props.text)
                .font(.body)
                .frame(minHeight: 70)
            Picker(S.font, selection: props.design) {
                Text(S.fontStandard).tag(TextDesign.standard)
                Text(S.fontRounded).tag(TextDesign.rounded)
                Text(S.fontSerif).tag(TextDesign.serif)
                Text(S.fontMono).tag(TextDesign.mono)
            }
            Picker(S.weight, selection: props.weight) {
                Text(S.weightLight).tag(300)
                Text(S.weightRegular).tag(400)
                Text(S.weightMedium).tag(500)
                Text(S.weightSemibold).tag(600)
                Text(S.weightBold).tag(700)
                Text(S.weightHeavy).tag(800)
            }
            slider(S.textSize, props.size, 6...600)
            ColorPicker(S.color, selection: colorBind(props.color), supportsOpacity: true)
            Picker(S.alignment, selection: props.align) {
                Image(systemName: "text.alignleft").tag(TextAlign.leading)
                Image(systemName: "text.aligncenter").tag(TextAlign.center)
                Image(systemName: "text.alignright").tag(TextAlign.trailing)
            }
            .pickerStyle(.segmented)
        }
    }

    private func shapeSection(_ id: UUID) -> some View {
        let props = Binding<ShapeProps>(
            get: { canvas.index(of: id).flatMap { canvas.layers[$0].shapeProps } ?? ShapeProps(kind: .rectangle, fill: .solid(.black), stroke: .clear, strokeWidth: 0) },
            set: { v in edit("shape") { c in if let i = c.index(of: id) { c.layers[i].shapeProps = v } } })
        return Section(S.shapeHeader) {
            Picker(S.shapeKind, selection: props.kind) {
                ForEach(ShapeKind.allCases) { Text(S.shapeName($0)).tag($0) }
            }
            FillEditor(fill: props.fill)
            slider(S.strokeWidth, props.strokeWidth, 0...40)
            if props.wrappedValue.strokeWidth > 0 {
                ColorPicker(S.strokeColor, selection: colorBind(props.stroke), supportsOpacity: true)
            }
        }
    }

    private func imageSection(_ id: UUID) -> some View {
        let adjust = Binding<Adjustments>(
            get: { canvas.index(of: id).flatMap { canvas.layers[$0].adjustments } ?? Adjustments() },
            set: { v in edit("adjust") { c in if let i = c.index(of: id) { c.layers[i].adjustments = v } } })
        return Section(S.imageHeader) {
            slider(S.exposure, adjust.exposure, -2...2)
            slider(S.contrast, adjust.contrast, 0.5...1.5)
            slider(S.saturation, adjust.saturation, 0...2)
            slider(S.warmth, adjust.warmth, -1...1)
            slider(S.blur, adjust.blur, 0...30)
            HStack {
                Button(S.resetAdjustments) { adjust.wrappedValue = Adjustments() }
                    .disabled(adjust.wrappedValue.isIdentity)
                Spacer()
            }
            Button { removeBackground() } label: { Label(S.removeBackground, systemImage: "person.crop.rectangle.badge.plus") }
            Button { replaceImage() } label: { Label(S.replaceImage, systemImage: "photo.on.rectangle") }
            Button { fitToImage(id) } label: { Label(S.originalProportions, systemImage: "aspectratio") }
        }
    }

    private func fitToImage(_ id: UUID) {
        edit(nil) { c in
            guard let i = c.index(of: id), let data = c.layers[i].imageData, let image = NSImage(data: data),
                  image.size.height > 0 else { return }
            let f = c.layers[i].frame
            let aspect = image.size.width / image.size.height
            c.layers[i].frame = CGRect(x: f.minX, y: f.minY, width: f.width, height: f.width / aspect)
        }
    }

    // MARK: Helpers

    private func bind<T>(_ id: UUID, _ key: WritableKeyPath<Layer, T>, _ undoKey: String) -> Binding<T> where T: Equatable {
        Binding(
            get: { canvas.layers[canvas.index(of: id) ?? 0][keyPath: key] },
            set: { v in edit(undoKey) { c in if let i = c.index(of: id) { c.layers[i][keyPath: key] = v } } })
    }

    private func colorBind(_ b: Binding<RGBA>) -> Binding<Color> {
        Binding(get: { b.wrappedValue.color }, set: { b.wrappedValue = RGBA($0) })
    }

    private func number(_ label: String, _ value: Binding<Double>) -> some View {
        HStack(spacing: 4) {
            Text(label).foregroundStyle(.secondary).frame(width: 14)
            TextField(label, value: value, format: .number.precision(.fractionLength(0...1))).labelsHidden()
        }
    }

    private func number(_ label: String, _ value: Binding<CGFloat>) -> some View {
        number(label, Binding<Double>(get: { Double(value.wrappedValue) }, set: { value.wrappedValue = CGFloat($0) }))
    }

    private func slider(_ title: String, _ value: Binding<Double>, _ range: ClosedRange<Double>,
                        unit: String = "", percent: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(title)
                Spacer()
                Text(percent ? "\(Int((value.wrappedValue * 100).rounded())) %" : String(format: "%.1f", value.wrappedValue) + unit)
                    .monospacedDigit().foregroundStyle(.secondary)
            }
            Slider(value: value, in: range)
        }
    }
}

/// Solid color or gradient.
struct FillEditor: View {
    @Binding var fill: Fill

    var body: some View {
        Toggle(S.gradient, isOn: Binding(
            get: { fill.isGradient },
            set: { on in fill.second = on ? (fill.second ?? RGBA(hex: "#EC4899")) : nil }))
        ColorPicker(fill.isGradient ? S.colorStart : S.color, selection: Binding(
            get: { fill.first.color }, set: { fill.first = RGBA($0) }), supportsOpacity: true)
        if fill.isGradient {
            ColorPicker(S.colorEnd, selection: Binding(
                get: { (fill.second ?? .white).color }, set: { fill.second = RGBA($0) }), supportsOpacity: true)
            VStack(alignment: .leading, spacing: 2) {
                HStack { Text(S.angle); Spacer(); Text("\(Int(fill.angle))°").monospacedDigit().foregroundStyle(.secondary) }
                Slider(value: $fill.angle, in: 0...360)
            }
        }
    }
}
