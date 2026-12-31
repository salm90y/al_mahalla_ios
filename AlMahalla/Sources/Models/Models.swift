import Foundation

struct UserProfile: Codable, Identifiable, Equatable {
    let id: String
    let username: String
    let displayName: String
    let email: String
    let phone: String
    let bio: String
    let avatarUrl: String
    let role: String

    var bestName: String {
        let trimmedDisplay = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmedDisplay.isEmpty ? username : trimmedDisplay
    }
}

struct ConversationItem: Identifiable, Equatable {
    let id: String
    let otherUserId: String
    let otherName: String
    let otherUsername: String
    let otherAvatar: String
    let lastMessageText: String
    let lastMessageAt: Int64
    let unreadCount: Int
    let otherStatus: String
    let otherLastSeen: Int64

    var isOnline: Bool {
        let status = otherStatus.lowercased()
        guard status == "online" || status == "active" else { return false }
        if otherLastSeen <= 0 { return true }
        let nowMs = Int64(Date().timeIntervalSince1970 * 1000)
        return abs(nowMs - otherLastSeen) < 120_000
    }
}

struct ChatMessageItem: Identifiable, Equatable {
    let id: String
    let conversationId: String
    let senderId: String
    let receiverId: String
    let type: String
    let content: String
    let mediaUrl: String
    let fileName: String
    let createdAt: Int64
    let isOutgoing: Bool
    var status: String
}

struct FriendItem: Identifiable, Equatable {
    let id: String
    let username: String
    let displayName: String
    let avatarUrl: String
    let status: String
    let lastSeen: Int64

    var bestName: String {
        let trimmed = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? username : trimmed
    }

    var isOnline: Bool {
        status.lowercased() == "online" || status.lowercased() == "active"
    }
}

enum TimestampFormatter {
    static func shortTime(fromMs ms: Int64) -> String {
        guard ms > 0 else { return "" }
        let date = Date(timeIntervalSince1970: TimeInterval(ms) / 1000.0)
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ar")
        if Calendar.current.isDateInToday(date) {
            formatter.dateFormat = "h:mm a"
        } else if Calendar.current.isDateInYesterday(date) {
            return "أمس"
        } else {
            formatter.dateFormat = "d/M"
        }
        return formatter.string(from: date)
    }
}
