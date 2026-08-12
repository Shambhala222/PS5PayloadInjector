import Foundation

public enum StatusType: String, Equatable {
    case idle = "IDLE"
    case connecting = "CONNECTING"
    case sending = "SENDING"
    case success = "SUCCESS"
    case error = "ERROR"
    
    public var badgeColorName: String {
        switch self {
        case .idle: return "gray"
        case .connecting: return "orange"
        case .sending: return "blue"
        case .success: return "green"
        case .error: return "red"
        }
    }
}

public struct LogEntry: Identifiable, Hashable {
    public let id = UUID()
    public let timestamp: String
    public let message: String
    public let type: LogType
    
    public enum LogType {
        case info
        case success
        case warning
        case error
    }
    
    public init(message: String, type: LogType = .info) {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"
        self.timestamp = formatter.string(from: Date())
        self.message = message
        self.type = type
    }
}

public struct PayloadPreset: Identifiable, Hashable {
    public let id = UUID()
    public let name: String
    public let defaultPort: String
    public let description: String
    
    public static let standardPresets: [PayloadPreset] = [
        PayloadPreset(name: "ELF Loader", defaultPort: "9020", description: "Standard PS5 Payload Port"),
        PayloadPreset(name: "etaHEN / WebKit", defaultPort: "9019", description: "etaHEN Payload Listener"),
        PayloadPreset(name: "KStuff / Loader", defaultPort: "9021", description: "PS5 Kernel Payload Listener"),
        PayloadPreset(name: "Custom Port", defaultPort: "9020", description: "User-defined port")
    ]
}
