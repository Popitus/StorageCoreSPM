import Foundation

public protocol LocalStorage {
    func save<T: Codable>(_ value: T, key: String) throws
    func retrieve<T: Codable>(_ type: T.Type, key: String) throws -> T?
    func delete(key: String) throws
    func clear() throws
}
