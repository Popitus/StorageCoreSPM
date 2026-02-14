import Foundation

public final class UserDefaultsStorage: LocalStorage {
    private let userDefaults: UserDefaults
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    
    public init(
        userDefaults: UserDefaults = .standard,
        encoder: JSONEncoder = JSONEncoder(),
        decoder: JSONDecoder = JSONDecoder()
    ) {
        self.userDefaults = userDefaults
        self.encoder = encoder
        self.decoder = decoder
    }
    
    public func save<T: Codable>(_ value: T, key: String) throws {
        let data = try encoder.encode(value)
        userDefaults.set(data, forKey: key)
        userDefaults.synchronize()
    }
    
    public func retrieve<T: Codable>(_ type: T.Type, key: String) throws -> T? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        return try decoder.decode(T.self, from: data)
    }
    
    public func delete(key: String) throws {
        userDefaults.removeObject(forKey: key)
        userDefaults.synchronize()
    }
    
    public func clear() throws {
        // Get all keys from the UserDefaults dictionary representation
        let dictionary = userDefaults.dictionaryRepresentation()
        dictionary.keys.forEach { key in
            userDefaults.removeObject(forKey: key)
        }
        userDefaults.synchronize()
    }
}
