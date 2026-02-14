import Foundation

public enum KeychainError: Error {
    case saveFailed
    case retrieveFailed
    case deleteFailed
    case keychainUnavailable
    case invalidData
}
