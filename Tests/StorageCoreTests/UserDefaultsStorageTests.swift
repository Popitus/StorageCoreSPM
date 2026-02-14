import Testing
import Foundation
@testable import StorageCore

@Suite("UserDefaultsStorage Tests")
struct UserDefaultsStorageTests {
    
    func createStorage() -> UserDefaultsStorage {
        let suiteName = "TestUserDefaults_\(UUID().uuidString)"
        let userDefaults = UserDefaults(suiteName: suiteName)!
        return UserDefaultsStorage(userDefaults: userDefaults)
    }
    
    // MARK: - Basic Save and Retrieve Tests
    
    @Test("Save and retrieve a string successfully")
    func saveAndRetrieveString() throws {
        let storage = createStorage()
        let testValue = "Hello, World!"
        let testKey = "testString"
        
        try storage.save(testValue, key: testKey)
        let retrieved = try storage.retrieve(String.self, key: testKey)
        
        #expect(retrieved == testValue)
    }
    
    @Test("Save and retrieve an integer")
    func saveAndRetrieveInt() throws {
        let storage = createStorage()
        let testValue = 42
        let testKey = "testInt"
        
        try storage.save(testValue, key: testKey)
        let retrieved = try storage.retrieve(Int.self, key: testKey)
        
        #expect(retrieved == testValue)
    }
    
    @Test("Save and retrieve a double")
    func saveAndRetrieveDouble() throws {
        let storage = createStorage()
        let testValue = 3.14159
        let testKey = "testDouble"
        
        try storage.save(testValue, key: testKey)
        let retrieved = try storage.retrieve(Double.self, key: testKey)
        
        #expect(retrieved == testValue)
    }
    
    @Test("Save and retrieve a boolean")
    func saveAndRetrieveBool() throws {
        let storage = createStorage()
        let testValue = true
        let testKey = "testBool"
        
        try storage.save(testValue, key: testKey)
        let retrieved = try storage.retrieve(Bool.self, key: testKey)
        
        #expect(retrieved == testValue)
    }
    
    @Test("Save and retrieve an array")
    func saveAndRetrieveArray() throws {
        let storage = createStorage()
        let testValue = ["apple", "banana", "cherry"]
        let testKey = "testArray"
        
        try storage.save(testValue, key: testKey)
        let retrieved = try storage.retrieve([String].self, key: testKey)
        
        #expect(retrieved == testValue)
    }
    
    @Test("Save and retrieve a dictionary")
    func saveAndRetrieveDictionary() throws {
        let storage = createStorage()
        let testValue = ["name": "John", "city": "New York"]
        let testKey = "testDict"
        
        try storage.save(testValue, key: testKey)
        let retrieved = try storage.retrieve([String: String].self, key: testKey)
        
        #expect(retrieved == testValue)
    }
    
    // MARK: - Custom Codable Type Tests
    
    struct TestUser: Codable, Equatable {
        let id: Int
        let name: String
        let email: String
    }
    
    @Test("Save and retrieve a custom Codable struct")
    func saveAndRetrieveCustomStruct() throws {
        let storage = createStorage()
        let testUser = TestUser(id: 1, name: "Alice", email: "alice@example.com")
        let testKey = "testUser"
        
        try storage.save(testUser, key: testKey)
        let retrieved = try storage.retrieve(TestUser.self, key: testKey)
        
        #expect(retrieved == testUser)
    }
    
    @Test("Save and retrieve an array of custom structs")
    func saveAndRetrieveArrayOfStructs() throws {
        let storage = createStorage()
        let testUsers = [
            TestUser(id: 1, name: "Alice", email: "alice@example.com"),
            TestUser(id: 2, name: "Bob", email: "bob@example.com")
        ]
        let testKey = "testUsers"
        
        try storage.save(testUsers, key: testKey)
        let retrieved = try storage.retrieve([TestUser].self, key: testKey)
        
        #expect(retrieved == testUsers)
    }
    
    // MARK: - Delete Tests
    
    @Test("Delete removes stored value")
    func deleteRemovesValue() throws {
        let storage = createStorage()
        let testValue = "Test Value"
        let testKey = "testKey"
        
        try storage.save(testValue, key: testKey)
        try storage.delete(key: testKey)
        let retrieved = try storage.retrieve(String.self, key: testKey)
        
        #expect(retrieved == nil)
    }
    
    @Test("Delete one key does not affect others")
    func deleteOneKeyDoesNotAffectOthers() throws {
        let storage = createStorage()
        
        try storage.save("Value1", key: "key1")
        try storage.save("Value2", key: "key2")
        try storage.delete(key: "key1")
        
        let retrieved1 = try storage.retrieve(String.self, key: "key1")
        let retrieved2 = try storage.retrieve(String.self, key: "key2")
        
        #expect(retrieved1 == nil)
        #expect(retrieved2 == "Value2")
    }
    
    @Test("Retrieve after delete returns nil")
    func retrieveAfterDelete() throws {
        let storage = createStorage()
        let testKey = "testKey"
        
        try storage.save("Initial Value", key: testKey)
        try storage.delete(key: testKey)
        let retrieved = try storage.retrieve(String.self, key: testKey)
        
        #expect(retrieved == nil)
    }
    
    // MARK: - Update Tests
    
    @Test("Save overwrites existing value")
    func saveOverwritesExistingValue() throws {
        let storage = createStorage()
        let testKey = "testKey"
        
        try storage.save("Original Value", key: testKey)
        try storage.save("Updated Value", key: testKey)
        let retrieved = try storage.retrieve(String.self, key: testKey)
        
        #expect(retrieved == "Updated Value")
    }
    
    @Test("Update with different type overwrites")
    func updateWithDifferentType() throws {
        let storage = createStorage()
        let testKey = "testKey"
        
        try storage.save("String Value", key: testKey)
        try storage.save(123, key: testKey)
        let retrieved = try storage.retrieve(Int.self, key: testKey)
        
        #expect(retrieved == 123)
    }
    
    // MARK: - Multiple Keys Tests
    
    @Test("Save multiple values with different keys")
    func saveMultipleValues() throws {
        let storage = createStorage()
        
        try storage.save("Value1", key: "key1")
        try storage.save("Value2", key: "key2")
        try storage.save("Value3", key: "key3")
        
        #expect(try storage.retrieve(String.self, key: "key1") == "Value1")
        #expect(try storage.retrieve(String.self, key: "key2") == "Value2")
        #expect(try storage.retrieve(String.self, key: "key3") == "Value3")
    }
    
    // MARK: - Edge Cases
    
    @Test("Save empty string")
    func saveEmptyString() throws {
        let storage = createStorage()
        let testKey = "emptyString"
        
        try storage.save("", key: testKey)
        let retrieved = try storage.retrieve(String.self, key: testKey)
        
        #expect(retrieved == "")
    }
    
    @Test("Save empty array")
    func saveEmptyArray() throws {
        let storage = createStorage()
        let testKey = "emptyArray"
        let emptyArray: [String] = []
        
        try storage.save(emptyArray, key: testKey)
        let retrieved = try storage.retrieve([String].self, key: testKey)
        
        #expect(retrieved == [])
    }
    
    @Test("Save unicode characters")
    func saveUnicodeCharacters() throws {
        let storage = createStorage()
        let testValue = "Hello 你好 مرحبا 🌍"
        let testKey = "unicode"
        
        try storage.save(testValue, key: testKey)
        let retrieved = try storage.retrieve(String.self, key: testKey)
        
        #expect(retrieved == testValue)
    }
    
    @Test("Save special characters")
    func saveSpecialCharacters() throws {
        let storage = createStorage()
        let testValue = "!@#$%^&*()_+-=[]{}|;':\",./<>?"
        let testKey = "special"
        
        try storage.save(testValue, key: testKey)
        let retrieved = try storage.retrieve(String.self, key: testKey)
        
        #expect(retrieved == testValue)
    }
    
    @Test("Retrieve non-existent key returns nil")
    func retrieveNonExistentKey() throws {
        let storage = createStorage()
        let retrieved = try storage.retrieve(String.self, key: "nonExistentKey")
        
        #expect(retrieved == nil)
    }
    
    // MARK: - Clear Tests
    
    @Test("Clear removes all stored values")
    func clearRemovesAllValues() throws {
        let storage = createStorage()
        
        try storage.save("Value1", key: "key1")
        try storage.save("Value2", key: "key2")
        try storage.save("Value3", key: "key3")
        
        try storage.clear()
        
        #expect(try storage.retrieve(String.self, key: "key1") == nil)
        #expect(try storage.retrieve(String.self, key: "key2") == nil)
        #expect(try storage.retrieve(String.self, key: "key3") == nil)
    }
    
    // MARK: - Persistence Tests
    
    @Test("Storage persists between instances")
    func storagePersistsBetweenInstances() throws {
        let suiteName = "TestUserDefaults_\(UUID().uuidString)"
        let userDefaults1 = UserDefaults(suiteName: suiteName)!
        let storage1 = UserDefaultsStorage(userDefaults: userDefaults1)
        let testValue = "Persistent Value"
        let testKey = "persistentKey"
        
        try storage1.save(testValue, key: testKey)
        
        let userDefaults2 = UserDefaults(suiteName: suiteName)!
        let storage2 = UserDefaultsStorage(userDefaults: userDefaults2)
        let retrieved = try storage2.retrieve(String.self, key: testKey)
        
        #expect(retrieved == testValue)
    }
    
    // MARK: - Workflow Tests
    
    @Test("Complete workflow: save, retrieve, update, delete")
    func completeWorkflow() throws {
        let storage = createStorage()
        let testKey = "workflowKey"
        
        // Save
        try storage.save("Initial", key: testKey)
        #expect(try storage.retrieve(String.self, key: testKey) == "Initial")
        
        // Update
        try storage.save("Updated", key: testKey)
        #expect(try storage.retrieve(String.self, key: testKey) == "Updated")
        
        // Delete
        try storage.delete(key: testKey)
        #expect(try storage.retrieve(String.self, key: testKey) == nil)
    }
}
