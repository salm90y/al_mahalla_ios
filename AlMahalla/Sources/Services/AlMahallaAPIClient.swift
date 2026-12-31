import Foundation

enum APIError: LocalizedError {
    case invalidURL
    case serverError(String)
    case unauthorized
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "رابط السيرفر غير صالح"
        case .serverError(let msg): return msg
        case .unauthorized: return "انتهت الجلسة، يرجى تسجيل الدخول مجدداً"
        case .invalidResponse: return "استجابة غير متوقعة من السيرفر"
        }
    }
}

/// Connects directly to the existing Al-Mahalla Cloudflare Worker backend (zero server changes).
final class AlMahallaAPIClient {
    static let shared = AlMahallaAPIClient()
    static let baseURL = "https://ooki-game.ahmed1986y5.workers.dev"

    private let session: URLSession

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 20
        config.timeoutIntervalForResource = 30
        self.session = URLSession(configuration: config)
    }

    static func conversationId(for id1: String, and id2: String) -> String {
        let c1 = id1.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let c2 = id2.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let a = c1.isEmpty ? "user_me" : c1
        let b = c2.isEmpty ? "user_other" : c2
        return [a, b].sorted().joined(separator: "_")
    }

    private func makeRequest(
        path: String,
        method: String = "GET",
        body: [String: Any]? = nil,
        token: String? = nil,
        userId: String? = nil,
        username: String? = nil
    ) throws -> URLRequest {
        guard let url = URL(string: "\(Self.baseURL)\(path)") else {
            throw APIError.invalidURL
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let token, !token.isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if let userId, !userId.isEmpty {
            request.setValue(userId, forHTTPHeaderField: "X-User-Id")
        }
        if let username, !username.isEmpty {
            let asciiSafe = username.filter { $0.asciiValue.map { $0 >= 0x20 && $0 <= 0x7E } ?? false }
            request.setValue(asciiSafe.isEmpty ? "user" : asciiSafe, forHTTPHeaderField: "X-User-Name")
        }
        if let body {
            request.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        return request
    }

    private func parseUser(from dict: [String: Any]) -> UserProfile {
        let id = stringValue(dict["id"])
        let username = stringValue(dict["username"])
        let displayName = stringValue(dict["display_name"]).ifEmpty(stringValue(dict["displayName"]))
        let avatar = normalizeURL(stringValue(dict["avatar_url"]).ifEmpty(stringValue(dict["avatar"])))
        return UserProfile(
            id: id.isEmpty ? username : id,
            username: username,
            displayName: displayName.isEmpty ? username : displayName,
            email: stringValue(dict["email"]),
            phone: stringValue(dict["phone"]),
            bio: stringValue(dict["bio"]),
            avatarUrl: avatar,
            role: stringValue(dict["role"])
        )
    }

    private func normalizeURL(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }
        if trimmed.hasPrefix("http://") || trimmed.hasPrefix("https://") {
            return trimmed
        }
        if trimmed.hasPrefix("/") {
            return "\(Self.baseURL)\(trimmed)"
        }
        return "\(Self.baseURL)/\(trimmed)"
    }

    private func stringValue(_ value: Any?) -> String {
        if let s = value as? String { return s }
        if let n = value as? NSNumber { return n.stringValue }
        return ""
    }

    private func int64Value(_ value: Any?) -> Int64 {
        if let n = value as? NSNumber { return n.int64Value }
        if let s = value as? String, let parsed = Int64(s) { return parsed }
        return 0
    }

    private func intValue(_ value: Any?) -> Int {
        if let n = value as? NSNumber { return n.intValue }
        if let s = value as? String, let parsed = Int(s) { return parsed }
        return 0
    }

    private func extractJSON(from data: Data, response: URLResponse, defaultError: String) throws -> [String: Any] {
        guard let http = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
        if http.statusCode == 401 {
            let serverMsg = stringValue(json["error"])
            throw APIError.serverError(serverMsg.isEmpty ? "بيانات الدخول غير صحيحة" : serverMsg)
        }
        guard (200..<300).contains(http.statusCode) else {
            let serverMsg = stringValue(json["error"])
            throw APIError.serverError(serverMsg.isEmpty ? "\(defaultError) (\(http.statusCode))" : serverMsg)
        }
        return json
    }

    // MARK: - Auth

    func login(username: String, password: String) async throws -> (token: String, user: UserProfile) {
        let req = try makeRequest(
            path: "/auth/login",
            method: "POST",
            body: [
                "username": username.trimmingCharacters(in: .whitespacesAndNewlines),
                "password": password.trimmingCharacters(in: .whitespacesAndNewlines)
            ]
        )
        let (data, response) = try await session.data(for: req)
        let json = try extractJSON(from: data, response: response, defaultError: "فشل تسجيل الدخول")
        let token = stringValue(json["token"])
        guard !token.isEmpty, let userDict = json["user"] as? [String: Any] else {
            throw APIError.invalidResponse
        }
        return (token, parseUser(from: userDict))
    }

    func register(username: String, password: String, email: String? = nil, phone: String? = nil) async throws -> (token: String, user: UserProfile) {
        var payload: [String: Any] = [
            "username": username.trimmingCharacters(in: .whitespacesAndNewlines),
            "password": password.trimmingCharacters(in: .whitespacesAndNewlines)
        ]
        if let email = email?.trimmingCharacters(in: .whitespacesAndNewlines), !email.isEmpty {
            payload["email"] = email
        }
        if let phone = phone?.trimmingCharacters(in: .whitespacesAndNewlines), !phone.isEmpty {
            payload["phone"] = phone
        }
        let req = try makeRequest(path: "/auth/register", method: "POST", body: payload)
        let (data, response) = try await session.data(for: req)
        let json = try extractJSON(from: data, response: response, defaultError: "فشل إنشاء الحساب")
        let token = stringValue(json["token"])
        guard !token.isEmpty, let userDict = json["user"] as? [String: Any] else {
            throw APIError.invalidResponse
        }
        return (token, parseUser(from: userDict))
    }

    func fetchMe(token: String) async throws -> UserProfile {
        let ts = Int64(Date().timeIntervalSince1970 * 1000)
        let req = try makeRequest(path: "/auth/me?t=\(ts)", token: token)
        let (data, response) = try await session.data(for: req)
        let json = try extractJSON(from: data, response: response, defaultError: "تعذر تحديث بيانات الحساب")
        let dict = (json["user"] as? [String: Any]) ?? json
        return parseUser(from: dict)
    }

    // MARK: - Conversations

    func fetchConversations(token: String, user: UserProfile) async throws -> [ConversationItem] {
        let req = try makeRequest(
            path: "/conversations",
            token: token,
            userId: user.id,
            username: user.username
        )
        let (data, response) = try await session.data(for: req)
        let json = try extractJSON(from: data, response: response, defaultError: "تعذر تحميل المحادثات")
        let array = json["conversations"] as? [[String: Any]] ?? []

        return array.compactMap { obj in
            let otherId = stringValue(obj["other_user_id"]).ifEmpty(stringValue(obj["id"]))
            guard !otherId.isEmpty else { return nil }
            let rawDisplay = stringValue(obj["other_display_name"]).ifEmpty(stringValue(obj["display_name"]))
            let rawUsername = stringValue(obj["other_username"]).ifEmpty(stringValue(obj["name"]))
            let otherName = rawDisplay.isEmpty ? (rawUsername.isEmpty ? otherId : rawUsername) : rawDisplay
            let avatar = normalizeURL(
                stringValue(obj["other_avatar"])
                    .ifEmpty(stringValue(obj["avatar_url"]))
                    .ifEmpty(stringValue(obj["avatar"]))
            )
            let serverConvId = stringValue(obj["id"])
            let convId = Self.conversationId(for: user.id, and: otherId)
            let rawText = stringValue(obj["last_message_text"])
            let decrypted = ChatCryptoHelper.decrypt(rawText, candidateConvIds: [
                serverConvId,
                convId,
                Self.conversationId(for: user.id, and: rawUsername),
                Self.conversationId(for: user.username, and: otherId),
                Self.conversationId(for: user.username, and: rawUsername)
            ])
            return ConversationItem(
                id: otherId,
                otherUserId: otherId,
                otherName: otherName,
                otherUsername: rawUsername.isEmpty ? otherName : rawUsername,
                otherAvatar: avatar,
                lastMessageText: decrypted,
                lastMessageAt: int64Value(obj["last_message_at"]),
                unreadCount: intValue(obj["unread_count"]),
                otherStatus: stringValue(obj["other_status"]),
                otherLastSeen: int64Value(obj["other_last_seen"])
            )
        }
        .sorted { $0.lastMessageAt > $1.lastMessageAt }
    }

    // MARK: - Private Messages

    func fetchMessages(
        token: String,
        user: UserProfile,
        otherUserId: String,
        otherUsername: String = ""
    ) async throws -> [ChatMessageItem] {
        let convId = Self.conversationId(for: user.id, and: otherUserId)
        let encodedOther = otherUserId.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? otherUserId
        let req = try makeRequest(
            path: "/messages/\(convId)?other_user_id=\(encodedOther)&limit=200",
            token: token,
            userId: user.id,
            username: user.username
        )
        let (data, response) = try await session.data(for: req)
        let json = try extractJSON(from: data, response: response, defaultError: "تعذر تحميل الرسائل")
        let arr = json["messages"] as? [[String: Any]] ?? []

        let candidates = [
            convId,
            Self.conversationId(for: user.id, and: otherUsername),
            Self.conversationId(for: user.username, and: otherUserId),
            Self.conversationId(for: user.username, and: otherUsername)
        ]

        return arr.map { m in
            let senderId = stringValue(m["sender_id"])
            let receiverId = stringValue(m["receiver_id"])
            let msgConvId = stringValue(m["conversation_id"]).ifEmpty(convId)
            let rawContent = stringValue(m["content"])
            let decrypted = ChatCryptoHelper.decrypt(rawContent, candidateConvIds: [msgConvId] + candidates)
            let isOutgoing = senderId.caseInsensitiveCompare(user.id) == .orderedSame ||
                             senderId.caseInsensitiveCompare(user.username) == .orderedSame
            return ChatMessageItem(
                id: stringValue(m["id"]).ifEmpty(UUID().uuidString),
                conversationId: msgConvId,
                senderId: senderId,
                receiverId: receiverId,
                type: stringValue(m["type"]).ifEmpty("text"),
                content: decrypted,
                mediaUrl: normalizeURL(stringValue(m["media_url"])),
                fileName: stringValue(m["file_name"]),
                createdAt: int64Value(m["created_at"]),
                isOutgoing: isOutgoing,
                status: "sent"
            )
        }
        .sorted { $0.createdAt < $1.createdAt }
    }

    func sendMessage(
        token: String,
        user: UserProfile,
        otherUserId: String,
        text: String
    ) async throws -> ChatMessageItem {
        let convId = Self.conversationId(for: user.id, and: otherUserId)
        let msgId = "msg_\(Int64(Date().timeIntervalSince1970 * 1000))_\(UUID().uuidString.prefix(8).lowercased())"
        let now = Int64(Date().timeIntervalSince1970 * 1000)
        let encrypted = ChatCryptoHelper.encrypt(text, convId: convId)

        let body: [String: Any] = [
            "id": msgId,
            "sender_id": user.id,
            "sender_name": user.username,
            "conversation_id": convId,
            "receiver_id": otherUserId,
            "type": "text",
            "content": encrypted,
            "media_url": "",
            "file_name": "",
            "duration": 0,
            "created_at": now
        ]

        let req = try makeRequest(
            path: "/messages/send",
            method: "POST",
            body: body,
            token: token,
            userId: user.id,
            username: user.username
        )
        let (data, response) = try await session.data(for: req)
        let json = try extractJSON(from: data, response: response, defaultError: "فشل إرسال الرسالة")
        let srvMsg = json["message"] as? [String: Any]
        let finalId = stringValue(srvMsg?["id"]).ifEmpty(msgId)
        let finalCreatedAt = int64Value(srvMsg?["created_at"])

        return ChatMessageItem(
            id: finalId,
            conversationId: convId,
            senderId: user.id,
            receiverId: otherUserId,
            type: "text",
            content: text,
            mediaUrl: "",
            fileName: "",
            createdAt: finalCreatedAt > 0 ? finalCreatedAt : now,
            isOutgoing: true,
            status: "sent"
        )
    }

    // MARK: - Friends

    func fetchFriends(token: String, user: UserProfile) async throws -> [FriendItem] {
        let req = try makeRequest(
            path: "/friends/list",
            token: token,
            userId: user.id,
            username: user.username
        )
        let (data, response) = try await session.data(for: req)
        let json = try extractJSON(from: data, response: response, defaultError: "تعذر تحميل الأصدقاء")
        let arr = json["friends"] as? [[String: Any]] ?? []
        return arr.compactMap { obj in
            let id = stringValue(obj["id"])
            guard !id.isEmpty else { return nil }
            let username = stringValue(obj["username"])
            let displayName = stringValue(obj["display_name"]).ifEmpty(username)
            return FriendItem(
                id: id,
                username: username.isEmpty ? id : username,
                displayName: displayName,
                avatarUrl: normalizeURL(stringValue(obj["avatar_url"])),
                status: stringValue(obj["status"]),
                lastSeen: int64Value(obj["last_seen"])
            )
        }
    }
}

private extension String {
    func ifEmpty(_ fallback: String) -> String {
        trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? fallback : self
    }
}
