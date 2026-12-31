// The addresses that take a person from the native app to the AI Connect workspace in the browser.
//
// AI Connect is a browser SDK: AI Wallet places window.aiwallet in pages opened in Safari (through the TensorPass
// app) or in the TensorPass app's own browser. A native app cannot reach the wallet itself, so Shiproom opens the
// workspace page in the browser. The question rides in the fragment as "#aiconnect-draft=", the form AI Connect
// uses when a page is handed over to Safari (packages/core/src/handOverDraft.ts): the fragment stays in the
// browser, a page that already has a fragment keeps it, and a question whose encoded form passes 4,096
// characters is left behind whole. The visitor sends the draft; the page never sends it on its own.

import Foundation

public enum HandoffLink {
    public static let draftKey = "aiconnect-draft"
    public static let draftMaxBytes = 4096

    /// The workspace, with the question as a draft when the rules above allow it.
    public static func workspace(_ page: URL, draft question: String?) -> URL {
        guard let question, let carried = carriedDraft(question) else { return page }
        guard let scheme = page.scheme?.lowercased(), scheme == "https" || scheme == "http" else { return page }
        guard page.fragment == nil, !page.absoluteString.contains("#") else { return page }
        guard let url = URL(string: page.absoluteString + "#" + draftKey + "=" + encodeURIComponent(carried)) else {
            return page
        }
        return url
    }

    /// The question trimmed, or nil when it is empty or its encoded form passes `draftMaxBytes`.
    public static func carriedDraft(_ question: String) -> String? {
        let text = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, encodeURIComponent(text).utf16.count <= draftMaxBytes else { return nil }
        return text
    }

    /// The draft a workspace address carries, or nil when it carries none.
    public static func draft(in url: URL) -> String? {
        guard let fragment = url.fragment(percentEncoded: true) else { return nil }
        let prefix = draftKey + "="
        guard fragment.hasPrefix(prefix) else { return nil }
        let encoded = String(fragment.dropFirst(prefix.count))
        guard !encoded.isEmpty, encoded.utf16.count <= draftMaxBytes else { return nil }
        guard let decoded = encoded.replacingOccurrences(of: "+", with: "%2B").removingPercentEncoding else { return nil }
        let text = decoded.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }

    /// Percent-encodes like JavaScript's encodeURIComponent: every UTF-8 byte outside A-Z a-z 0-9 - _ . ! ~ * ' ( ).
    public static func encodeURIComponent(_ text: String) -> String {
        let unreserved = Set("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.!~*'()".utf8)
        var out = ""
        for byte in text.utf8 {
            if unreserved.contains(byte) {
                out.append(Character(UnicodeScalar(byte)))
            } else {
                out.append("%" + String(format: "%02X", byte))
            }
        }
        return out
    }
}
