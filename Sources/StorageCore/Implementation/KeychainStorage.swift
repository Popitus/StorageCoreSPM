import Foundation
import Security

/// Actor que maneja el estado del fallback storage de forma thread-safe
private actor FallbackStorageManager {
    private var storage: [String: String] = [:]
    private var shouldUseFallback = false
    
    func setShouldUseFallback(_ value: Bool) {
        shouldUseFallback = value
    }
    
    func getShouldUseFallback() -> Bool {
        return shouldUseFallback
    }
    
    func save(_ value: String, forKey key: String) {
        storage[key] = value
    }
    
    func retrieve(forKey key: String) -> String? {
        return storage[key]
    }
    
    func delete(forKey key: String) {
        storage.removeValue(forKey: key)
    }
    
    func clear() {
        storage.removeAll()
    }
    
    func reset() {
        storage.removeAll()
        shouldUseFallback = false
    }
}

public final class KeychainStorage: SecureStorage {
    // MARK: - Properties
    
    /// Identificador del servicio en Keychain.
    private let service: String
    
    /// Grupo de acceso de Keychain (opcional).
    private let accessGroup: String?
    
    /// Actor thread-safe para el fallback storage.
    private static let fallbackManager = FallbackStorageManager()
    
    // MARK: - Initialization
    
    /// Inicializa el almacenamiento de Keychain.
    ///
    /// - Parameters:
    ///   - service: Identificador del servicio. Por defecto usa el bundle identifier.
    ///   - accessGroup: Grupo de acceso para compartir entre apps (opcional).
    public init(
        service: String = Bundle.main.bundleIdentifier ?? "com.app.default",
        accessGroup: String? = nil
    ) {
        self.service = service
        self.accessGroup = accessGroup
    }
    
    // MARK: - SecureStorage Protocol
    
    public func save(_ value: String, key: String) async throws {
        // Verificar si debemos usar fallback
        let shouldUseFallback = await Self.fallbackManager.getShouldUseFallback()
        
        if shouldUseFallback {
            await Self.fallbackManager.save(value, forKey: key)
            return
        }
        
        guard let data = value.data(using: .utf8) else {
            throw KeychainError.invalidData
        }
        
        // Query para eliminar item existente
        var deleteQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecAttrSynchronizable as String: false
        ]
        
        // Añadir access group si está disponible
        if let accessGroup = accessGroup {
            deleteQuery[kSecAttrAccessGroup as String] = accessGroup
        }
        
        // Intentar eliminar primero por si ya existe (ignorar el resultado)
        SecItemDelete(deleteQuery as CFDictionary)
        
        // Query para añadir el nuevo item
        var addQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock,
            kSecAttrSynchronizable as String: false
        ]
        
        // Añadir access group si está disponible
        if let accessGroup = accessGroup {
            addQuery[kSecAttrAccessGroup as String] = accessGroup
        }
        
        let status = SecItemAdd(addQuery as CFDictionary, nil)
        guard status == errSecSuccess else {
            // Si falla, intentar con fallback
            print("KeychainStorage: Keychain failed, switching to fallback storage")
            await Self.fallbackManager.setShouldUseFallback(true)
            await Self.fallbackManager.save(value, forKey: key)
            return
        }
    }
    
    public func retrieve(key: String) async throws -> String? {
        // Verificar si debemos usar fallback
        let shouldUseFallback = await Self.fallbackManager.getShouldUseFallback()
        
        if shouldUseFallback {
            return await Self.fallbackManager.retrieve(forKey: key)
        }
        
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
            kSecAttrSynchronizable as String: false
        ]
        
        // Añadir access group si está disponible
        if let accessGroup = accessGroup {
            query[kSecAttrAccessGroup as String] = accessGroup
        }
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        
        // Item no encontrado es un caso válido, retornar nil
        if status == errSecItemNotFound {
            return nil
        }
        
        // Si falla, intentar con fallback
        if status != errSecSuccess {
            print("KeychainStorage: Retrieve failed, switching to fallback storage")
            await Self.fallbackManager.setShouldUseFallback(true)
            return await Self.fallbackManager.retrieve(forKey: key)
        }
        
        guard let data = result as? Data,
              let string = String(data: data, encoding: .utf8)
        else {
            return nil
        }
        
        return string
    }
    
    public func delete(key: String) async throws {
        // Verificar si debemos usar fallback
        let shouldUseFallback = await Self.fallbackManager.getShouldUseFallback()
        
        if shouldUseFallback {
            await Self.fallbackManager.delete(forKey: key)
            return
        }
        
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecAttrSynchronizable as String: false
        ]
        
        // Añadir access group si está disponible
        if let accessGroup = accessGroup {
            query[kSecAttrAccessGroup as String] = accessGroup
        }
        
        let status = SecItemDelete(query as CFDictionary)
        // Permitir que no exista el item (errSecItemNotFound) sin lanzar error
        if status == errSecSuccess || status == errSecItemNotFound {
            return
        }
        
        // Si falla con otro error, usar fallback pero no fallar
        print("KeychainStorage: Delete failed, switching to fallback storage")
        await Self.fallbackManager.setShouldUseFallback(true)
        await Self.fallbackManager.delete(forKey: key)
    }
    
    // MARK: - Private Helper Methods
    
    private func isKeychainAvailable() async -> Bool {
        let testKey = "keychain_availability_test_\(UUID().uuidString)"
        let testData = "test".data(using: .utf8)!
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: testKey,
            kSecValueData as String: testData,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock,
            kSecAttrSynchronizable as String: false
        ]
        
        // Intentar añadir un item de prueba
        let addStatus = SecItemAdd(query as CFDictionary, nil)
        
        if addStatus == errSecSuccess {
            // Limpiar el item de prueba
            let deleteQuery: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: service,
                kSecAttrAccount as String: testKey,
                kSecAttrSynchronizable as String: false
            ]
            SecItemDelete(deleteQuery as CFDictionary)
            return true
        }
        
        return false
    }
    
    public func clear() async throws {
        // Verificar si debemos usar fallback
        let shouldUseFallback = await Self.fallbackManager.getShouldUseFallback()
        
        if shouldUseFallback {
            await Self.fallbackManager.clear()
            return
        }
        
        // Query para obtener todos los items del keychain de esta app
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecReturnAttributes as String: true,
            kSecMatchLimit as String: kSecMatchLimitAll,
            kSecAttrSynchronizable as String: false
        ]
        
        // Añadir access group si está disponible
        if let accessGroup = accessGroup {
            query[kSecAttrAccessGroup as String] = accessGroup
        }
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        
        // Si no hay items, no hay nada que eliminar
        if status == errSecItemNotFound {
            return
        }
        
        // Si falla, usar fallback
        if status != errSecSuccess {
            print("KeychainStorage: Clear failed, switching to fallback storage")
            await Self.fallbackManager.setShouldUseFallback(true)
            await Self.fallbackManager.clear()
            return
        }
        
        // Eliminar todos los items encontrados
        guard let items = result as? [[String: Any]] else {
            return
        }
        
        for item in items {
            guard let account = item[kSecAttrAccount as String] as? String else {
                continue
            }
            
            var deleteQuery: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrAccount as String: account,
                kSecAttrSynchronizable as String: false
            ]
            
            if let accessGroup = accessGroup {
                deleteQuery[kSecAttrAccessGroup as String] = accessGroup
            }
            
            SecItemDelete(deleteQuery as CFDictionary)
        }
    }
    
    // MARK: - Testing Helper Methods
    
    /// Método para limpiar el estado del fallback storage (solo para testing)
    static func resetFallbackState() async {
        await fallbackManager.reset()
    }
}
