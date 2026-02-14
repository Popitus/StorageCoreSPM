import Foundation

public protocol SecureStorage: Sendable {
    func save(_ value: String, key: String) async throws
    func retrieve(key: String) async throws -> String?
    func delete(key: String) async throws
    func clear() async throws 
}
