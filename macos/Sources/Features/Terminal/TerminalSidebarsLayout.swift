import SwiftUI

enum TerminalSidebar {
    case tabs, files

    static let tabsWidthKey = "terminal.verticalTabWidth"

    var defaultWidth: Double { self == .tabs ? 192 : 280 }
    var minimumWidth: Double { self == .tabs ? 144 : 224 }
    var maximumWidth: Double { self == .tabs ? 280 : 480 }

    func normalizedWidth(_ value: Double) -> Double {
        guard value.isFinite, value > 0 else { return defaultWidth }
        return min(max(value, minimumWidth), maximumWidth)
    }
}

struct TerminalSidebarWidths: Equatable {
    var tabs: Double
    var files: Double

    static let divider = 1.0

    subscript(_ sidebar: TerminalSidebar) -> Double {
        get { sidebar == .tabs ? tabs : files }
        set {
            switch sidebar {
            case .tabs: tabs = newValue
            case .files: files = newValue
            }
        }
    }

    static func budget(in width: Double, tabsVisible: Bool, filesVisible: Bool) -> Double {
        guard width.isFinite, width > 0 else { return 0 }
        // Protect a usable terminal before assigning the sidebars any width.
        let terminalReserve = min(320, max(240, width * 0.45))
        let dividers = (tabsVisible ? divider : 0) + (filesVisible ? divider : 0)
        return max(0, width - terminalReserve - dividers)
    }

    static func fit(tabs: Double?, files: Double?, in width: Double) -> Self {
        let budget = budget(in: width, tabsVisible: tabs != nil, filesVisible: files != nil)
        let preferred = Self(
            tabs: tabs.map(TerminalSidebar.tabs.normalizedWidth) ?? 0,
            files: files.map(TerminalSidebar.files.normalizedWidth) ?? 0)
        let desired = preferred.tabs + preferred.files
        guard desired > budget else { return preferred }

        let minimum = Self(
            tabs: tabs == nil ? 0 : TerminalSidebar.tabs.minimumWidth,
            files: files == nil ? 0 : TerminalSidebar.files.minimumWidth)
        let totalMinimum = minimum.tabs + minimum.files
        if budget < totalMinimum {
            // Extremely narrow windows can render below the drag minimum without changing preferences.
            return Self(tabs: budget * minimum.tabs / totalMinimum, files: budget * minimum.files / totalMinimum)
        }

        let fraction = (budget - totalMinimum) / (desired - totalMinimum)
        return Self(tabs: minimum.tabs + (preferred.tabs - minimum.tabs) * fraction,
                    files: minimum.files + (preferred.files - minimum.files) * fraction)
    }
}

/// Keeps the terminal and file browser mounted while changing sidebar widths.
struct TerminalSidebarsLayout<Tabs: View, Files: View, Terminal: View>: View {
    @Environment(\.terminalSidebarAppearance) private var appearance
    var tabsVisible: Bool
    var filesVisible: Bool
    @Binding var tabsPreference: Double
    @Binding var filesPreference: Double
    let tabs: Tabs
    let files: Files
    let terminal: Terminal

    @State private var drag: ResizeDrag?

    private struct ResizeDrag {
        let sidebar: TerminalSidebar
        let start: Double
        let maximum: Double
        var width: Double
    }

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height
            let fitted = TerminalSidebarWidths.fit(
                tabs: tabsVisible ? tabsPreference : nil,
                files: filesVisible ? filesPreference : nil, in: width)
            let widths = displayedWidths(fitted)
            let terminalStart = widths.tabs > 0 ? widths.tabs + TerminalSidebarWidths.divider : 0
            let filesStart = widths.files > 0 ? width - widths.files - TerminalSidebarWidths.divider : width
            ZStack(alignment: .topLeading) {
                terminal.frame(width: max(0, filesStart - terminalStart), height: height).offset(x: terminalStart)
                if tabsVisible {
                    tabs.frame(width: widths.tabs, height: height).clipped().accessibilityHidden(widths.tabs == 0)
                }
                if filesVisible {
                    files.frame(width: widths.files, height: height).clipped()
                        .accessibilityHidden(widths.files == 0).offset(x: width - widths.files)
                }
                if widths.tabs > 0 {
                    resizeHandle(.tabs, widths: fitted, available: width)
                        .position(x: terminalStart - 0.5, y: height / 2)
                }
                if widths.files > 0 {
                    resizeHandle(.files, widths: fitted, available: width)
                        .position(x: filesStart + 0.5, y: height / 2)
                }
            }
            .frame(width: width, height: height)
            .coordinateSpace(name: "terminalSidebars")
            .onChange(of: width) { _ in drag = nil }
        }
        .onChange(of: tabsVisible) { _ in drag = nil }
        .onChange(of: filesVisible) { _ in drag = nil }
    }

    private func displayedWidths(_ fitted: TerminalSidebarWidths) -> TerminalSidebarWidths {
        guard let drag else { return fitted }
        var widths = fitted
        widths[drag.sidebar] = drag.width
        return widths
    }

    private func resizeHandle(_ sidebar: TerminalSidebar, widths: TerminalSidebarWidths, available: Double) -> some View {
        let start = widths[sidebar]
        let other = widths[sidebar == .tabs ? .files : .tabs]
        let budget = TerminalSidebarWidths.budget(in: available, tabsVisible: tabsVisible, filesVisible: filesVisible)
        let maximum = max(start, min(sidebar.maximumWidth, budget - other))
        let width = drag?.sidebar == sidebar ? (drag?.width ?? start) : start
        return ZStack {
            Color.clear.contentShape(Rectangle())
            Rectangle().fill(appearance?.border ?? Color.primary.opacity(0.12)).frame(width: 1)
        }
        .frame(width: 9)
        .backport.pointerStyle(.resizeLeftRight)
        .onHover { hovered in
            if #available(macOS 15, *) { return }
            if hovered { NSCursor.resizeLeftRight.push() } else { NSCursor.pop() }
        }
        .gesture(DragGesture(minimumDistance: 1, coordinateSpace: .named("terminalSidebars"))
            .onChanged { gesture in
                guard start >= sidebar.minimumWidth else { return }
                var resize = drag ?? ResizeDrag(sidebar: sidebar, start: start, maximum: maximum, width: start)
                let change = sidebar == .tabs ? gesture.translation.width : -gesture.translation.width
                resize.width = min(resize.maximum, sidebar.normalizedWidth(resize.start + change))
                drag = resize
            }
            .onEnded { _ in
                if let drag, abs(drag.width - drag.start) >= 1 { save(drag.width, for: sidebar) }
                drag = nil
            })
        .onTapGesture(count: 2) { save(sidebar.defaultWidth, for: sidebar) }
        .accessibilityElement(children: .ignore)
        .accessibilityIdentifier(sidebar == .tabs ? "verticalTabsWidth" : "fileBrowserWidth")
        .accessibilityLabel(sidebar == .tabs ? Text("Vertical tab bar width") : Text("File browser width"))
        .accessibilityValue(Text(verbatim: String(Int(width))))
        .accessibilityHint(sidebar == .tabs
            ? Text("Drag to resize the tab bar. Double-click to reset its width.")
            : Text("Drag to resize the file browser. Double-click to reset its width."))
        .accessibilityAdjustableAction { direction in
            guard start >= sidebar.minimumWidth else { return }
            switch direction {
            case .increment:
                if maximum > start { save(min(start + 10, maximum), for: sidebar) }
            case .decrement:
                if start > sidebar.minimumWidth { save(max(start - 10, sidebar.minimumWidth), for: sidebar) }
            @unknown default: break
            }
        }
    }

    private func save(_ width: Double, for sidebar: TerminalSidebar) {
        switch sidebar {
        case .tabs: tabsPreference = width
        case .files: filesPreference = width
        }
    }
}
