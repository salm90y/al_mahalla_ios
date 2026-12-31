import Foundation
import CryptoKit
import CommonCrypto

/// Cross-platform wire-compatible message codec matching Android's `ChatCryptoHelper.kt`
/// so messages sent from Android are readable on iOS and vice versa.
enum ChatCryptoHelper {
    private static let prefixLegacy = "ENC::"
    private static let prefixGCM = "ENC::GCM::"

    static func normalizeConvId(_ convId: String) -> String {
        convId
            .split(separator: "_")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
            .sorted()
            .joined(separator: "_")
    }

    private static func sha256(_ string: String) -> Data {
        let digest = SHA256.hash(data: Data(string.utf8))
        return Data(digest)
    }

    private static func deriveKey256(convId: String) -> SymmetricKey {
        let norm = normalizeConvId(convId)
        return SymmetricKey(data: sha256("almahalla_conv_salt_" + norm))
    }

    static func encrypt(_ plainText: String, convId: String) -> String {
        guard !plainText.isEmpty else { return "" }
        do {
            let key = deriveKey256(convId: convId)
            let sealed = try AES.GCM.seal(Data(plainText.utf8), using: key)
            let ivData = sealed.nonce.withUnsafeBytes { Data($0) }
            let combined = sealed.ciphertext + sealed.tag
            return "\(prefixGCM)\(ivData.base64EncodedString())::\(combined.base64EncodedString())"
        } catch {
            return plainText
        }
    }

    static func decrypt(_ cipherText: String, candidateConvIds: [String]) -> String {
        guard cipherText.hasPrefix(prefixLegacy) else { return cipherText }

        if cipherText.hasPrefix(prefixGCM) {
            let stripped = String(cipherText.dropFirst(prefixGCM.count))
            let parts = stripped.components(separatedBy: "::")
            if parts.count == 2,
               let ivData = Data(base64Encoded: parts[0], options: .ignoreUnknownCharacters),
               let payload = Data(base64Encoded: parts[1], options: .ignoreUnknownCharacters),
               payload.count > 16 {
                let ciphertext = payload.prefix(payload.count - 16)
                let tag = payload.suffix(16)
                for convId in candidateConvIds where !convId.isEmpty {
                    do {
                        let nonce = try AES.GCM.Nonce(data: ivData)
                        let sealedBox = try AES.GCM.SealedBox(nonce: nonce, ciphertext: ciphertext, tag: tag)
                        let opened = try AES.GCM.open(sealedBox, using: deriveKey256(convId: convId))
                        if let text = String(data: opened, encoding: .utf8) {
                            return text
                        }
                    } catch {
                        continue
                    }
                }
            }
        }

        // Legacy AES-128-CBC fallback for older Android history
        let cleanB64 = String(cipherText.dropFirst(prefixLegacy.count))
        guard let decoded = Data(base64Encoded: cleanB64, options: .ignoreUnknownCharacters) else {
            return cipherText
        }

        let universalHash = sha256("ps1_chat_universal_v1_salt")
        if let text = decryptCBC(data: decoded, key: universalHash.prefix(16), iv: universalHash.subdata(in: 16..<32)) {
            return text
        }

        for convId in candidateConvIds where !convId.isEmpty {
            let hash = sha256("ps1_chat_salt_" + normalizeConvId(convId))
            if let text = decryptCBC(data: decoded, key: hash.prefix(16), iv: hash.subdata(in: 16..<32)) {
                return text
            }
        }

        return cipherText
    }

    private static func decryptCBC(data: Data, key: Data, iv: Data) -> String? {
        var outLength: Int = 0
        var outBytes = Data(count: data.count + kCCBlockSizeAES128)
        let outCapacity = outBytes.count
        let status = outBytes.withUnsafeMutableBytes { outPtr in
            data.withUnsafeBytes { dataPtr in
                key.withUnsafeBytes { keyPtr in
                    iv.withUnsafeBytes { ivPtr in
                        CCCrypt(
                            CCOperation(kCCDecrypt),
                            CCAlgorithm(kCCAlgorithmAES),
                            CCOptions(kCCOptionPKCS7Padding),
                            keyPtr.baseAddress, key.count,
                            ivPtr.baseAddress,
                            dataPtr.baseAddress, data.count,
                            outPtr.baseAddress, outCapacity,
                            &outLength
                        )
                    }
                }
            }
        }
        guard status == kCCSuccess else { return nil }
        outBytes.count = outLength
        return String(data: outBytes, encoding: .utf8)
    }
}
