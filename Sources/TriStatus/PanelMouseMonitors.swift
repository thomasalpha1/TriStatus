import AppKit

@MainActor
struct MouseMonitorHooks {
    let addGlobal: (@escaping () -> Void) -> Any?
    let addLocal: (@escaping (NSEvent) -> Void) -> Any?
    let remove: (Any) -> Void

    static var system: Self {
        Self(addGlobal: { callback in
            NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { _ in
                MainActor.assumeIsolated { callback() }
            }
        }, addLocal: { callback in
            NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { event in
                MainActor.assumeIsolated { callback(event) }
                return event
            }
        }, remove: { NSEvent.removeMonitor($0) })
    }
}

@MainActor
final class PanelMouseMonitors {
    private let hooks: MouseMonitorHooks
    private var tokens: [Any] = []
    private var generation: UInt64 = 0
    var count: Int { tokens.count }

    init(hooks: MouseMonitorHooks = .system) { self.hooks = hooks }

    func start(onGlobal: @escaping () -> Void, onLocal: @escaping (NSEvent) -> Void) {
        guard tokens.isEmpty else { return }
        let session = generation
        if let token = hooks.addGlobal({ [weak self] in
            guard let self, self.generation == session else { return }
            onGlobal()
        }) { tokens.append(token) }
        if let token = hooks.addLocal({ [weak self] event in
            guard let self, self.generation == session else { return }
            onLocal(event)
        }) { tokens.append(token) }
    }

    func stop() {
        generation &+= 1
        let oldTokens = tokens
        tokens.removeAll()
        oldTokens.forEach(hooks.remove)
    }
}
