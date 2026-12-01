import AppKit
import SwiftUI

struct NativeSettingsToggleStyle: ToggleStyle {
    let appearance: NativeSettingsAppearance

    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            Capsule()
                .fill(configuration.isOn ? appearance.accent : appearance.control)
                .overlay(Capsule().strokeBorder(configuration.isOn ? Color.clear : appearance.rule))
                .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                    Circle()
                        .fill(configuration.isOn ? appearance.onAccent : Color.white)
                        .frame(width: 13, height: 13)
                        .padding(2)
                }
                .frame(width: 33, height: 17)
                .padding(.vertical, 4)
                .contentShape(Rectangle())
                .animation(.easeInOut(duration: 0.14), value: configuration.isOn)
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) { configuration.label }
                .toggleStyle(.switch)
        }
    }
}

struct NativeSettingsNumber: View {
    let setting: NativeSetting
    let adjustment: NativeSetting.NumericAdjustment
    @Binding var value: String
    let appearance: NativeSettingsAppearance

    var body: some View {
        HStack(spacing: 6) {
            HStack(spacing: 2) {
                NativeSettingsNumericControl(kind: .field, setting: setting, adjustment: adjustment, value: $value)
                    .frame(width: 61)
                NativeSettingsNumericControl(kind: .stepper, setting: setting, adjustment: adjustment, value: $value)
                    .fixedSize()
            }
            .padding(.horizontal, 5)
            .frame(height: 25)
            .background(appearance.control, in: RoundedRectangle(cornerRadius: 6))
            if !adjustment.unit.isEmpty {
                Text(adjustment.unit).foregroundStyle(appearance.secondary)
            }
        }
        .font(.system(size: 13))
    }
}

struct NativeSettingsSlider: View {
    let setting: NativeSetting
    let adjustment: NativeSetting.NumericAdjustment
    @Binding var value: String
    let appearance: NativeSettingsAppearance

    var body: some View {
        HStack(spacing: 7) {
            NativeSettingsNumericControl(kind: .slider(NSColor(appearance.accent)),
                                         setting: setting, adjustment: adjustment, value: $value)
                .frame(width: 127)
            NativeSettingsNumericControl(kind: .field, setting: setting, adjustment: adjustment, value: $value)
                .frame(width: 48)
        }
        .frame(height: 25)
    }
}

private struct NativeSettingsNumericControl: NSViewRepresentable {
    enum Kind {
        case field
        case slider(NSColor)
        case stepper
    }

    let kind: Kind
    let setting: NativeSetting
    let adjustment: NativeSetting.NumericAdjustment
    @Binding var value: String

    private var clampedValue: Double {
        let number = Double(value).flatMap { $0.isFinite ? $0 : nil }
            ?? Double(setting.defaultValue) ?? adjustment.range.lowerBound
        return min(max(number, adjustment.range.lowerBound), adjustment.range.upperBound)
    }

    func makeNSView(context: Context) -> NSControl {
        let coordinator = context.coordinator
        let control: NSControl
        switch kind {
        case .field:
            let field = NSTextField()
            field.isEditable = true
            field.isSelectable = true
            field.isBordered = false
            field.drawsBackground = false
            field.usesSingleLineMode = true
            field.alignment = .right
            field.font = .monospacedDigitSystemFont(ofSize: 13, weight: .regular)
            field.delegate = coordinator
            control = field
        case .slider:
            let slider = ArrowSlider()
            slider.isContinuous = true
            slider.controlSize = .small
            slider.minValue = adjustment.range.lowerBound
            slider.maxValue = adjustment.range.upperBound
            slider.target = coordinator
            slider.action = #selector(Coordinator.slide(_:))
            slider.adjust = coordinator.adjust
            control = slider
        case .stepper:
            let stepper = ArrowStepper()
            stepper.controlSize = .small
            stepper.minValue = adjustment.range.lowerBound
            stepper.maxValue = adjustment.range.upperBound
            stepper.increment = adjustment.step
            stepper.valueWraps = false
            stepper.target = coordinator
            stepper.action = #selector(Coordinator.step(_:))
            stepper.adjust = coordinator.adjust
            control = stepper
        }
        control.setAccessibilityLabel(setting.title)
        return control
    }

    func updateNSView(_ control: NSControl, context: Context) {
        context.coordinator.input = self
        switch kind {
        case .field:
            if control.stringValue != value { control.stringValue = value }
        case .slider(let tint):
            (control as? NSSlider)?.trackFillColor = tint
            control.doubleValue = clampedValue
        case .stepper:
            control.doubleValue = clampedValue
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, NSTextFieldDelegate {
        var input: NativeSettingsNumericControl

        init(_ input: NativeSettingsNumericControl) { self.input = input }

        func controlTextDidChange(_ notification: Notification) {
            guard let field = notification.object as? NSTextField else { return }
            input.value = field.stringValue
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
            let increasing: Bool
            switch selector {
            case #selector(NSResponder.moveUp(_:)), #selector(NSResponder.moveRight(_:)): increasing = true
            case #selector(NSResponder.moveDown(_:)), #selector(NSResponder.moveLeft(_:)): increasing = false
            default: return false
            }
            adjust(increasing)
            if textView.string != input.value {
                textView.string = input.value
                textView.setSelectedRange(NSRange(location: input.value.utf16.count, length: 0))
            }
            return true
        }

        func adjust(_ increasing: Bool) {
            let next = input.adjustment.adjusted(input.value, fallback: input.setting.defaultValue, increasing: increasing)
            if next != input.value { input.value = next }
        }

        @objc func slide(_ slider: NSSlider) {
            let minimum = input.adjustment.range.lowerBound
            let steps = ((slider.doubleValue - minimum) / input.adjustment.step).rounded()
            input.value = String(format: "%.2f", min(minimum + steps * input.adjustment.step, slider.maxValue))
        }

        @objc func step(_ stepper: NSStepper) {
            guard stepper.doubleValue != input.clampedValue else { return }
            adjust(stepper.doubleValue > input.clampedValue)
        }
    }

    private static func arrowAdjustment(_ event: NSEvent) -> Bool? {
        guard event.modifierFlags.isDisjoint(with: [.shift, .option, .control, .command]) else { return nil }
        switch event.charactersIgnoringModifiers?.utf16.first {
        case UInt16(NSUpArrowFunctionKey), UInt16(NSRightArrowFunctionKey): return true
        case UInt16(NSDownArrowFunctionKey), UInt16(NSLeftArrowFunctionKey): return false
        default: return nil
        }
    }

    private final class ArrowSlider: NSSlider {
        var adjust: ((Bool) -> Void)?
        override var acceptsFirstResponder: Bool { isEnabled }

        override func mouseDown(with event: NSEvent) {
            if acceptsFirstResponder { window?.makeFirstResponder(self) }
            super.mouseDown(with: event)
        }

        override func keyDown(with event: NSEvent) {
            if let direction = NativeSettingsNumericControl.arrowAdjustment(event) { adjust?(direction) } else { super.keyDown(with: event) }
        }
    }

    private final class ArrowStepper: NSStepper {
        var adjust: ((Bool) -> Void)?
        override var acceptsFirstResponder: Bool { isEnabled }

        override func mouseDown(with event: NSEvent) {
            if acceptsFirstResponder { window?.makeFirstResponder(self) }
            super.mouseDown(with: event)
        }

        override func keyDown(with event: NSEvent) {
            if let direction = NativeSettingsNumericControl.arrowAdjustment(event) { adjust?(direction) } else { super.keyDown(with: event) }
        }
    }
}

struct NativeSettingsChoiceControl: View {
    static let maximumWidth: CGFloat = 232

    let setting: NativeSetting
    @Binding var value: String
    let appearance: NativeSettingsAppearance

    static func segmentedWidth(for titles: [String], font: NSFont = .systemFont(ofSize: 13)) -> CGFloat? {
        guard (2...4).contains(titles.count) else { return nil }
        let widest = titles.map { Self.titleWidth($0, font: font) }.max() ?? 0
        let width = max(132, max(50, ceil(widest + 25)) * CGFloat(titles.count))
        return width <= maximumWidth ? width : nil
    }

    private static func titleWidth(_ title: String, font: NSFont = .systemFont(ofSize: 13)) -> CGFloat {
        ceil((title as NSString).size(withAttributes: [.font: font]).width)
    }

    private var selectedTitle: String {
        setting.choices.first(where: { $0.id == value })?.title ?? value
    }

    var body: some View {
        if setting.choices.contains(where: { $0.id == value }),
           let width = Self.segmentedWidth(for: setting.choices.map(\.title)) {
            Picker(setting.title, selection: $value) {
                ForEach(setting.choices) { choice in
                    Text(choice.title).tag(choice.id)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .font(.system(size: 13))
            .frame(width: width)
            .clipped()
        } else {
            Menu {
                ForEach(setting.choices) { choice in
                    Button {
                        value = choice.id
                    } label: {
                        if choice.id == value {
                            Label(choice.title, systemImage: "checkmark")
                        } else {
                            Text(choice.title)
                        }
                    }
                }
            } label: {
                HStack(spacing: 7) {
                    Text(selectedTitle)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .frame(width: min(Self.titleWidth(selectedTitle) + 2, Self.maximumWidth - 44), alignment: .trailing)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(appearance.secondary)
                }
                .font(.system(size: 13))
                .padding(.horizontal, 8)
                .frame(minHeight: 25)
                .background(appearance.control, in: RoundedRectangle(cornerRadius: 6))
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .frame(maxWidth: Self.maximumWidth, alignment: .trailing)
            .clipped()
            .accessibilityLabel(setting.title)
            .accessibilityValue(selectedTitle)
            .help(selectedTitle)
        }
    }
}
