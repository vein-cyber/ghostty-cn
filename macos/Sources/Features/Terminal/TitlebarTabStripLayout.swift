import AppKit

/// Leave the native strip intact so AppKit handles scrolling, dragging and the close affordance.
@MainActor
final class TitlebarTabStripLayout {
    static let maximumWidth: CGFloat = 680
    static let dragSpace: CGFloat = 72
    static let controlsSpace: CGFloat = 74

    private weak var clip: NSView?
    private weak var accessory: NSView?
    private weak var container: NSView?
    private var constraints: [NSLayoutConstraint] = []
    private var preferred: NSLayoutConstraint?
    private var reserveControls: NSLayoutConstraint?
    private var reserveDragSpace: NSLayoutConstraint?
    private var start: NSLayoutConstraint?

    static func preferredWidth(titles: [String], font: NSFont) -> CGFloat {
        let chrome: CGFloat = 38 // New-tab button and ends of the strip.
        let tabs = titles.reduce(CGFloat.zero) { width, title in
            let textWidth = (title as NSString).size(withAttributes: [.font: font]).width
            return width + min(204, max(124, ceil(textWidth) + 72))
        }
        return min(maximumWidth, chrome + tabs)
    }

    func apply(to clip: NSView, accessory: NSView, in container: NSView, insets: NSEdgeInsets, width: CGFloat) {
        let leading = insets.left
        let trailing = insets.right
        if self.clip !== clip || self.accessory !== accessory || self.container !== container
            || constraints.contains(where: { !$0.isActive }) {
            reset()
            self.clip = clip
            self.accessory = accessory
            self.container = container
            clip.translatesAutoresizingMaskIntoConstraints = false
            accessory.translatesAutoresizingMaskIntoConstraints = false

            let preferred = clip.widthAnchor.constraint(equalToConstant: width)
            let reserveControls = clip.rightAnchor.constraint(lessThanOrEqualTo: container.rightAnchor, constant: -trailing)
            let reserveDragSpace = clip.rightAnchor.constraint(
                lessThanOrEqualTo: container.rightAnchor, constant: -trailing - Self.dragSpace)
            let start = clip.leftAnchor.constraint(equalTo: container.leftAnchor, constant: leading)
            preferred.priority = .defaultLow
            reserveControls.priority = NSLayoutConstraint.Priority(760)
            reserveDragSpace.priority = .defaultHigh
            self.preferred = preferred
            self.reserveControls = reserveControls
            self.reserveDragSpace = reserveDragSpace
            self.start = start
            constraints = [
                preferred, reserveControls, reserveDragSpace, start,
                clip.topAnchor.constraint(equalTo: container.topAnchor, constant: insets.top),
                clip.heightAnchor.constraint(equalTo: container.heightAnchor),
                accessory.leftAnchor.constraint(equalTo: clip.leftAnchor),
                accessory.rightAnchor.constraint(equalTo: clip.rightAnchor),
                accessory.topAnchor.constraint(equalTo: clip.topAnchor),
                accessory.heightAnchor.constraint(equalTo: clip.heightAnchor),
            ]
            NSLayoutConstraint.activate(constraints)
        }
        if preferred?.constant != width { preferred?.constant = width }
        if reserveControls?.constant != -trailing { reserveControls?.constant = -trailing }
        if reserveDragSpace?.constant != -trailing - Self.dragSpace {
            reserveDragSpace?.constant = -trailing - Self.dragSpace
        }
        if start?.constant != leading { start?.constant = leading }
    }

    func reset() {
        NSLayoutConstraint.deactivate(constraints)
        constraints.removeAll()
        preferred = nil
        reserveControls = nil
        reserveDragSpace = nil
        start = nil
        clip = nil
        accessory = nil
        container = nil
    }
}
