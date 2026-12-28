import AppKit
import SwiftUI

// Own the native control explicitly; do not search SwiftUI's private view hierarchy.
struct VolumeSlider: NSViewRepresentable {
    @Binding var value: Double
    var onEditingChanged: (Bool) -> Void
    let label: String
    @Environment(\.isEnabled) private var enabled
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeNSView(context: Context) -> PageScrollSlider {
        let slider = PageScrollSlider()
        slider.minValue = 0; slider.maxValue = 1; slider.isContinuous = true
        slider.target = context.coordinator; slider.action = #selector(Coordinator.changed(_:))
        slider.setContentHuggingPriority(.defaultLow, for: .horizontal)
        return slider
    }
    func updateNSView(_ slider: PageScrollSlider, context: Context) {
        context.coordinator.parent = self
        slider.isEnabled = enabled
        slider.setAccessibilityLabel(label)
        slider.editingChanged = onEditingChanged
        if !slider.trackingDrag { slider.doubleValue = value }
    }
    static func dismantleNSView(_ slider: PageScrollSlider, coordinator: Coordinator) {
        slider.editingChanged = nil; slider.target = nil
    }
    @MainActor final class Coordinator: NSObject {
        var parent: VolumeSlider
        init(_ parent: VolumeSlider) { self.parent = parent }
        @objc func changed(_ sender: NSSlider) { parent.value = sender.doubleValue }
    }
}
@MainActor final class PageScrollSlider: NSSlider {
    var editingChanged: ((Bool) -> Void)?
    private(set) var trackingDrag = false
    override func scrollWheel(with event: NSEvent) {
        // Neither super nor sendAction: the enclosing native scroll view owns all wheel input.
        if let page = enclosingScrollView { page.scrollWheel(with: event) }
        else { nextResponder?.scrollWheel(with: event) }
    }
    override func mouseDown(with event: NSEvent) {
        guard isEnabled else { nextResponder?.mouseDown(with: event); return }
        trackingDrag = true; editingChanged?(true)
        defer { trackingDrag = false; editingChanged?(false) }
        super.mouseDown(with: event)
    }
}
