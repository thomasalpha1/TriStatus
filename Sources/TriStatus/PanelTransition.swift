// Stateless ordering rules shared by the AppKit controller and regression tests.
enum PanelTransition {
    enum Intent { case left, right, reopen, settings, about, quit }
    enum Command: Equatable { case show, close, menu, settings, about, quit }

    static func commands(_ intent: Intent, shown: Bool, hasVisibleWindows: Bool = false,
                         menuTracking: Bool = false, terminating: Bool = false) -> [Command] {
        guard !terminating else { return [] }
        switch intent {
        case .left:
            return menuTracking ? [] : [shown ? .close : .show]
        case .right:
            return menuTracking ? [] : [.close, .menu]
        case .reopen:
            return shown || hasVisibleWindows || menuTracking ? [] : [.show]
        case .settings: return [.close, .settings]
        case .about: return [.close, .about]
        case .quit: return [.close, .quit]
        }
    }
}
