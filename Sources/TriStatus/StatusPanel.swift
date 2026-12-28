import AppKit

@MainActor
final class StatusPanel {
    let window = StatusPanelWindow(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: false)
    let contentViewController: NSViewController
    var contentSize: NSSize = .zero
    private(set) var positioningRect: NSRect = .zero
    var onShow: (() -> Void)?
    var onClose: (() -> Void)?
    var isShown: Bool { window.isVisible }
    var mouseMonitorCount: Int { monitors.count }
    var scopedObserverCount: Int { (screenObserver == nil ? 0 : 1) + (sizeObservation == nil ? 0 : 1) }
    private let monitors = PanelMouseMonitors()
    private weak var anchorView: NSView?
    private var closing = false
    private var presentationID: UInt64 = 0
    private var screenObserver: NSObjectProtocol?
    private var sizeObservation: NSKeyValueObservation?

    init(content: NSViewController) {
        contentViewController = content
        window.title = "TriStatus"
        window.isReleasedWhenClosed = false
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.hidesOnDeactivate = false
        window.becomesKeyOnlyIfNeeded = false
        window.level = .floating
        window.animationBehavior = .none
        window.isMovable = false
        let background = NSVisualEffectView()
        background.material = .popover
        background.blendingMode = .behindWindow
        background.state = .active
        background.wantsLayer = true
        background.layer?.cornerRadius = 12
        background.layer?.masksToBounds = true
        let wrapper = NSViewController()
        wrapper.view = background
        wrapper.addChild(content)
        let hostedView = content.view
        hostedView.translatesAutoresizingMaskIntoConstraints = false
        background.addSubview(hostedView)
        NSLayoutConstraint.activate([
            hostedView.leadingAnchor.constraint(equalTo: background.leadingAnchor),
            hostedView.trailingAnchor.constraint(equalTo: background.trailingAnchor),
            hostedView.topAnchor.constraint(equalTo: background.topAnchor),
            hostedView.bottomAnchor.constraint(equalTo: background.bottomAnchor)
        ])
        window.contentViewController = wrapper
        window.cancel = { [weak self] in self?.dismiss() }
    }

    private var anchorFrame: CGRect? {
        guard let view = anchorView, let anchorWindow = view.window else { return nil }
        return anchorWindow.convertToScreen(view.convert(positioningRect, to: nil))
    }

    private func position() -> Bool {
        guard let anchorFrame, let screen = anchorView?.window?.screen,
              let frame = PopoverAnchor.frame(contentSize: contentSize, buttonFrame: anchorFrame,
                                              visibleFrame: screen.visibleFrame) else { return false }
        PanelUpdateEvidence.position()
        window.setFrame(frame, display: false)
        window.invalidateShadow()
        return true
    }

    func show(relativeTo rect: NSRect, of view: NSView) {
        guard !isShown, view.window?.isVisible == true else { return }
        presentationID &+= 1
        let session = presentationID
        anchorView = view
        positioningRect = rect
        guard position() else { anchorView = nil; return }
        window.makeKeyAndOrderFront(nil)
        monitors.start(onGlobal: { [weak self] in self?.dismissIfOutside(NSEvent.mouseLocation) }, onLocal: { [weak self] event in
            let point = event.window.map { $0.convertPoint(toScreen: event.locationInWindow) } ?? NSEvent.mouseLocation
            self?.dismissIfOutside(point)
            // The monitor passes the original event through, including the status button toggle.
        })
        screenObserver = NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification,
            object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self, self.presentationID == session else { return }
                    self.dismiss()
                }
            }
        sizeObservation = contentViewController.observe(\.preferredContentSize, options: [.new]) { [weak self] controller, _ in
            MainActor.assumeIsolated {
                guard let self, self.presentationID == session, self.isShown,
                      controller.preferredContentSize != self.contentSize else { return }
                self.contentSize = controller.preferredContentSize
                if !self.position() { self.dismiss() }
            }
        }
        onShow?()
    }

    private func dismissIfOutside(_ point: NSPoint) {
        guard isShown, let anchorFrame,
              PanelDismissal.shouldDismiss(point: point, panelFrame: window.frame, anchorFrame: anchorFrame) else { return }
        dismiss()
    }

    func dismiss() {
        guard !closing else { return }
        closing = true
        presentationID &+= 1
        defer { closing = false }
        monitors.stop()
        if let screenObserver { NotificationCenter.default.removeObserver(screenObserver) }
        screenObserver = nil
        sizeObservation = nil
        let wasShown = isShown
        window.orderOut(nil)
        anchorView = nil
        if wasShown { onClose?() }
    }

    func stop() {
        dismiss()
        onShow = nil
        onClose = nil
        window.cancel = nil
        window.close()
    }
}

@MainActor
final class StatusPanelWindow: NSPanel {
    var cancel: (() -> Void)?
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
    override func cancelOperation(_ sender: Any?) { cancel?() }
}
