import Testing
import Foundation
import Security
@testable import StorageCore

@Suite("KeychainStorage Tests")
struct KeychainStorageTests {
    
    // MARK: - Helper Methods
    
    /// Genera una key única para cada test para evitar colisiones
    static func uniqueKey(_ base: String) -> String {
        return "test_\(base)_\(UUID().uuidString)"
    }
    
    // MARK: - Save Tests
    
    @Test("Save and retrieve a string successfully")
    func saveAndRetrieveString() async throws {
        // Given
        let storage = KeychainStorage()
        let key = Self.uniqueKey("token")
        let value = "my-secret-token-12345"
        
        // When
        try await storage.save(value, key: key)
        let retrieved = try await storage.retrieve(key: key)
        
        // Then
        #expect(retrieved == value)
        
        // Cleanup
        try? await storage.delete(key: key)
    }
    
    @Test("Save overwrites existing value")
    func saveOverwritesExistingValue() async throws {
        // Given
        let storage = KeychainStorage()
        let key = Self.uniqueKey("overwrite")
        let value1 = "first-token"
        let value2 = "second-token"
        
        // When
        try await storage.save(value1, key: key)
        try await storage.save(value2, key: key)
        let retrieved = try await storage.retrieve(key: key)
        
        // Then
        #expect(retrieved == value2)
        #expect(retrieved != value1)
        
        // Cleanup
        try? await storage.delete(key: key)
    }
    
    @Test("Save multiple values with different keys")
    func saveMultipleValues() async throws {
        // Given
        let storage = KeychainStorage()
        let key1 = Self.uniqueKey("token")
        let key2 = Self.uniqueKey("apiKey")
        let token = "auth-token-123"
        let apiKey = "api-key-456"
        
        // When
        try await storage.save(token, key: key1)
        try await storage.save(apiKey, key: key2)
        
        let retrievedToken = try await storage.retrieve(key: key1)
        let retrievedApiKey = try await storage.retrieve(key: key2)
        
        // Then
        #expect(retrievedToken == token)
        #expect(retrievedApiKey == apiKey)
        
        // Cleanup
        try? await storage.delete(key: key1)
        try? await storage.delete(key: key2)
    }
    
    @Test("Save empty string")
    func saveEmptyString() async throws {
        // Given
        let storage = KeychainStorage()
        let key = Self.uniqueKey("empty")
        let value = ""
        
        // When
        try await storage.save(value, key: key)
        let retrieved = try await storage.retrieve(key: key)
        
        // Then
        #expect(retrieved == value)
        
        // Cleanup
        try? await storage.delete(key: key)
    }
    
    @Test("Save special characters")
    func saveSpecialCharacters() async throws {
        // Given
        let storage = KeychainStorage()
        let key = Self.uniqueKey("special")
        let value = "!@#$%^&*()_+-=[]{}|;:',.<>?/~`"
        
        // When
        try await storage.save(value, key: key)
        let retrieved = try await storage.retrieve(key: key)
        
        // Then
        #expect(retrieved == value)
        
        // Cleanup
        try? await storage.delete(key: key)
    }
    
    @Test("Save unicode characters")
    func saveUnicodeCharacters() async throws {
        // Given
        let storage = KeychainStorage()
        let key = Self.uniqueKey("unicode")
        let value = "Hello 你好 مرحبا Здравствуйте 🔐"
        
        // When
        try await storage.save(value, key: key)
        let retrieved = try await storage.retrieve(key: key)
        
        // Then
        #expect(retrieved == value)
        
        // Cleanup
        try? await storage.delete(key: key)
    }
    
    // MARK: - Retrieve Tests
    
    @Test("Retrieve returns nil for non-existent key")
    func retrieveNonExistentKey() async throws {
        // Given
        let storage = KeychainStorage()
        let key = Self.uniqueKey("nonExistent")
        
        // When
        let result = try await storage.retrieve(key: key)
        
        // Then
        #expect(result == nil)
    }
    
    @Test("Retrieve after delete returns nil")
    func retrieveAfterDelete() async throws {
        // Given
        let storage = KeychainStorage()
        let key = Self.uniqueKey("deleteTest")
        let value = "my-secret-token"
        
        try await storage.save(value, key: key)
        
        // When
        try await storage.delete(key: key)
        let retrieved = try await storage.retrieve(key: key)
        
        // Then
        #expect(retrieved == nil)
    }
    
    // MARK: - Delete Tests
    
    @Test("Delete removes stored value")
    func deleteRemovesValue() async throws {
        // Given
        let storage = KeychainStorage()
        let key = Self.uniqueKey("remove")
        let value = "my-secret-token"
        
        try await storage.save(value, key: key)
        
        // When
        try await storage.delete(key: key)
        let retrieved = try await storage.retrieve(key: key)
        
        // Then
        #expect(retrieved == nil)
    }
    
    @Test("Delete non-existent key does not throw")
    func deleteNonExistentKey() async throws {
        // Given
        let storage = KeychainStorage()
        let key = Self.uniqueKey("nonExistentDelete")
        
        // When/Then
        await #expect(throws: Never.self) {
            try await storage.delete(key: key)
        }
    }
    
    @Test("Delete one key does not affect others")
    func deleteOneKeyDoesNotAffectOthers() async throws {
        // Given
        let storage = KeychainStorage()
        let key1 = Self.uniqueKey("multi1")
        let key2 = Self.uniqueKey("multi2")
        let key3 = Self.uniqueKey("multi3")
        
        try await storage.save("token1", key: key1)
        try await storage.save("token2", key: key2)
        try await storage.save("token3", key: key3)
        
        // When
        try await storage.delete(key: key2)
        
        let retrieved1 = try await storage.retrieve(key: key1)
        let retrieved2 = try await storage.retrieve(key: key2)
        let retrieved3 = try await storage.retrieve(key: key3)
        
        // Then
        #expect(retrieved1 == "token1")
        #expect(retrieved2 == nil)
        #expect(retrieved3 == "token3")
        
        // Cleanup
        try? await storage.delete(key: key1)
        try? await storage.delete(key: key3)
    }
    
    // MARK: - Clear Tests
    
    @Test("Clear removes all stored values")
    func clearRemovesAllValues() async throws {
        // Given
        let storage = KeychainStorage()
        let key1 = Self.uniqueKey("clear1")
        let key2 = Self.uniqueKey("clear2")
        let key3 = Self.uniqueKey("clear3")
        
        try await storage.save("value1", key: key1)
        try await storage.save("value2", key: key2)
        try await storage.save("value3", key: key3)
        
        // When
        try await storage.clear()
        
        // Then
        let retrieved1 = try await storage.retrieve(key: key1)
        let retrieved2 = try await storage.retrieve(key: key2)
        let retrieved3 = try await storage.retrieve(key: key3)
        
        #expect(retrieved1 == nil)
        #expect(retrieved2 == nil)
        #expect(retrieved3 == nil)
    }
    
    // MARK: - KeychainError Tests
    
    @Test("KeychainError has expected cases")
    func keychainErrorCases() {
        // Given/When
        let saveFailed = KeychainError.saveFailed
        let retrieveFailed = KeychainError.retrieveFailed
        let deleteFailed = KeychainError.deleteFailed
        let invalidData = KeychainError.invalidData
        
        // Then
        #expect(saveFailed == KeychainError.saveFailed)
        #expect(retrieveFailed == KeychainError.retrieveFailed)
        #expect(deleteFailed == KeychainError.deleteFailed)
        #expect(invalidData == KeychainError.invalidData)
    }
    
    // MARK: - Integration Tests
    
    @Test("Complete workflow: save, retrieve, update, delete")
    func completeWorkflow() async throws {
        // Given
        let storage = KeychainStorage()
        let key = Self.uniqueKey("workflow")
        
        // 1. Save initial value
        let initialToken = "initial-token-123"
        try await storage.save(initialToken, key: key)
        let retrieved1 = try await storage.retrieve(key: key)
        #expect(retrieved1 == initialToken)
        
        // 2. Update value
        let updatedToken = "updated-token-456"
        try await storage.save(updatedToken, key: key)
        let retrieved2 = try await storage.retrieve(key: key)
        #expect(retrieved2 == updatedToken)
        
        // 3. Delete value
        try await storage.delete(key: key)
        let retrieved3 = try await storage.retrieve(key: key)
        #expect(retrieved3 == nil)
        
        // 4. Save again after delete
        let newToken = "new-token-789"
        try await storage.save(newToken, key: key)
        let retrieved4 = try await storage.retrieve(key: key)
        #expect(retrieved4 == newToken)
        
        // Cleanup
        try? await storage.delete(key: key)
    }
    
    @Test("Storage persists between instances")
    func storagePersistsBetweenInstances() async throws {
        // Given
        let storage1 = KeychainStorage()
        let key = Self.uniqueKey("persistent")
        let value = "persistent-value"
        
        // When
        try await storage1.save(value, key: key)
        
        // Create new instance
        let storage2 = KeychainStorage()
        let retrieved = try await storage2.retrieve(key: key)
        
        // Then
        #expect(retrieved == value)
        
        // Cleanup
        try? await storage2.delete(key: key)
    }
    
    // MARK: - Access Group Tests
    
    @Test("KeychainStorage supports access groups")
    func accessGroupSupport() async throws {
        // Given
        let accessGroup = "group.com.example.app"
        let storage = KeychainStorage(accessGroup: accessGroup)
        let key = Self.uniqueKey("accessGroup")
        let value = "shared-value"
        
        // When
        try await storage.save(value, key: key)
        let retrieved = try await storage.retrieve(key: key)
        
        // Then
        #expect(retrieved == value)
        
        // Cleanup
        try? await storage.delete(key: key)
    }
}
