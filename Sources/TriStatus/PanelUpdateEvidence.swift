import Foundation

// Development-only counters, deliberately not ObservableObject: counting cannot invalidate UI.
@MainActor enum PanelUpdateEvidence {
    #if DEBUG
    static var sections: [String: Int] = [:]
    static var positions = 0
    static var iconAssignments = 0
    #endif
    static func section(_ name: String) {
        #if DEBUG
        sections[name, default: 0] += 1
        #endif
    }
    static func position() {
        #if DEBUG
        positions += 1
        #endif
    }
    static func iconAssignment() {
        #if DEBUG
        iconAssignments += 1
        #endif
    }
}
