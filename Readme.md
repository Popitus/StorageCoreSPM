# 📦 StorageCore

## 🎯 Características

- ✅ **Dos tipos de almacenamiento:** UserDefaults (local) y Keychain (seguro)
- ✅ **Thread-safe:** Sin data races, compatible con Swift 6 Concurrency
- ✅ **Protocolos simples:** Fácil de testear y mockear
- ✅ **Async/await:** API moderna para Keychain
- ✅ **Fallback automático:** Keychain usa memoria si falla
- ✅ **Access Groups:** Comparte datos entre apps
- ✅ **Bien testeado:** 27 tests con 100% cobertura

---

## 🚀 Instalación

### Swift Package Manager

1. En Xcode: **File → Add Package Dependencies**
2. Pega la URL del repositorio
3. Selecciona la versión
4. Añade `StorageCore` a tu target

---

## ⚡ Uso Rápido

### LocalStorage (para datos generales)

```swift
import StorageCore

// Crear instancia
let storage: LocalStorage = UserDefaultsStorage()

// Guardar
struct User: Codable {
    let id: Int
    let name: String
}

let user = User(id: 1, name: "John")
try storage.save(user, key: "currentUser")

// Recuperar
let savedUser = try storage.retrieve(User.self, key: "currentUser")
print(savedUser?.name) // "John"

// Eliminar
try storage.delete(key: "currentUser")

// Limpiar todo
try storage.clear()
```

### SecureStorage (para datos sensibles)

```swift
import StorageCore

// Crear instancia
let storage: SecureStorage = KeychainStorage()

// Guardar (async)
try await storage.save("my-auth-token-12345", key: "authToken")

// Recuperar (async)
let token = try await storage.retrieve(key: "authToken")
print(token) // "my-auth-token-12345"

// Eliminar (async)
try await storage.delete(key: "authToken")

// Limpiar todo (async)
try await storage.clear()
```

---

## 📁 LocalStorage (UserDefaults)

### ¿Cuándo usarlo?

- ✅ Preferencias del usuario
- ✅ Configuración de la app
- ✅ Cache de datos no sensibles
- ✅ Estado de UI
- ❌ NO para passwords o tokens

### API Completa

```swift
let storage: LocalStorage = UserDefaultsStorage()

// 1. Guardar cualquier tipo Codable
try storage.save(user, key: "user")
try storage.save(["red", "blue"], key: "colors")
try storage.save(42, key: "count")

// 2. Recuperar con tipo específico
let user: User? = try storage.retrieve(User.self, key: "user")
let colors: [String]? = try storage.retrieve([String].self, key: "colors")
let count: Int? = try storage.retrieve(Int.self, key: "count")

// 3. Eliminar una key
try storage.delete(key: "user")

// 4. Limpiar todo
try storage.clear()
```

### UserDefaults Custom

```swift
// Usar un suite específico
let customDefaults = UserDefaults(suiteName: "group.com.myapp")!
let storage = UserDefaultsStorage(userDefaults: customDefaults)

// Compartir entre app y extension
let groupDefaults = UserDefaults(suiteName: "group.com.myapp.shared")!
let sharedStorage = UserDefaultsStorage(userDefaults: groupDefaults)
```

### Características

| Característica | Valor |
|----------------|-------|
| **API** | Síncrona |
| **Thread-safe** | Nativo iOS |
| **Persistencia** | Hasta desinstalar app |
| **Seguridad** | Baja (plain text) |
| **Velocidad** | Muy rápida |
| **Límite tamaño** | ~1MB recomendado |

---

## 🔐 SecureStorage (Keychain)

### ¿Cuándo usarlo?

- ✅ Tokens de autenticación
- ✅ API keys
- ✅ Passwords
- ✅ Certificados
- ❌ NO para datos grandes (>1KB)

### API Completa

```swift
let storage: SecureStorage = KeychainStorage()

// 1. Guardar (async)
try await storage.save("secret-token", key: "authToken")

// 2. Recuperar (async)
let token = try await storage.retrieve(key: "authToken")

// 3. Actualizar (sobrescribe)
try await storage.save("new-token", key: "authToken")

// 4. Eliminar
try await storage.delete(key: "authToken")

// 5. Limpiar todo
try await storage.clear()
```

### Access Groups (compartir entre apps)

```swift
// App 1: Guardar
let storage1 = KeychainStorage(accessGroup: "group.com.mycompany.shared")
try await storage1.save("shared-token", key: "apiKey")

// App 2: Leer (mismo access group)
let storage2 = KeychainStorage(accessGroup: "group.com.mycompany.shared")
let token = try await storage2.retrieve(key: "apiKey")
// token == "shared-token" ✅
```

**Configurar Access Group en Xcode:**
1. Target → Signing & Capabilities
2. Añadir "Keychain Sharing"
3. Añadir tu grupo: `group.com.mycompany.shared`

### Fallback Automático

Si Keychain falla (ej: en simulador o tests), **automáticamente** usa storage en memoria:

```swift
let storage = KeychainStorage()

// Si Keychain falla, usa memoria automáticamente
try await storage.save("token", key: "auth") // ✅ Siempre funciona
```

### Características

| Característica | Valor |
|----------------|-------|
| **API** | Asíncrona (async/await) |
| **Thread-safe** | Actor + Keychain nativo |
| **Persistencia** | Sobrevive desinstalación |
| **Seguridad** | Alta (encriptado) |
| **Velocidad** | Rápida |
| **Límite tamaño** | ~1KB recomendado |

---

## 💡 Casos de Uso

### 1. Autenticación de Usuario

```swift
@MainActor
final class AuthManager {
    private let secureStorage: SecureStorage
    
    init(secureStorage: SecureStorage = KeychainStorage()) {
        self.secureStorage = secureStorage
    }
    
    func login(token: String) async throws {
        try await secureStorage.save(token, key: "authToken")
    }
    
    func getToken() async throws -> String? {
        return try await secureStorage.retrieve(key: "authToken")
    }
    
    func logout() async throws {
        try await secureStorage.delete(key: "authToken")
    }
    
    func isLoggedIn() async -> Bool {
        do {
            let token = try await secureStorage.retrieve(key: "authToken")
            return token != nil
        } catch {
            return false
        }
    }
}
```

### 2. Preferencias de Usuario

```swift
struct UserPreferences: Codable {
    var theme: String
    var notificationsEnabled: Bool
    var language: String
}

final class PreferencesManager {
    private let storage: LocalStorage
    
    init(storage: LocalStorage = UserDefaultsStorage()) {
        self.storage = storage
    }
    
    func save(preferences: UserPreferences) throws {
        try storage.save(preferences, key: "userPreferences")
    }
    
    func load() throws -> UserPreferences? {
        return try storage.retrieve(UserPreferences.self, key: "userPreferences")
    }
    
    func reset() throws {
        let defaults = UserPreferences(
            theme: "light",
            notificationsEnabled: true,
            language: "es"
        )
        try save(preferences: defaults)
    }
}
```

### 3. Cache de Datos

```swift
final class CacheManager<T: Codable> {
    private let storage: LocalStorage
    
    init(storage: LocalStorage = UserDefaultsStorage()) {
        self.storage = storage
    }
    
    func cache(_ value: T, forKey key: String) throws {
        try storage.save(value, key: key)
    }
    
    func retrieve(forKey key: String) throws -> T? {
        return try storage.retrieve(T.self, key: key)
    }
    
    func clearCache() throws {
        try storage.clear()
    }
}

// Uso
let cache = CacheManager<[Article]>()
try cache.cache(articles, forKey: "articles")
let cached = try cache.retrieve(forKey: "articles")
```

### 4. Onboarding Completado

```swift
final class OnboardingManager {
    private let storage: LocalStorage
    
    init(storage: LocalStorage = UserDefaultsStorage()) {
        self.storage = storage
    }
    
    func markOnboardingCompleted() throws {
        try storage.save(true, key: "onboardingCompleted")
    }
    
    func hasCompletedOnboarding() -> Bool {
        do {
            let completed: Bool? = try storage.retrieve(Bool.self, key: "onboardingCompleted")
            return completed ?? false
        } catch {
            return false
        }
    }
}
```

---

## 🏗️ Integración con MVVM

### ViewModel con @Observable

```swift
import SwiftUI
import StorageCore

@MainActor
@Observable
final class LoginViewModel {
    private let secureStorage: SecureStorage
    private let localStorage: LocalStorage
    
    var isLoggedIn = false
    var username = ""
    var rememberMe = false
    
    init(
        secureStorage: SecureStorage = KeychainStorage(),
        localStorage: LocalStorage = UserDefaultsStorage()
    ) {
        self.secureStorage = secureStorage
        self.localStorage = localStorage
        
        Task {
            await checkLoginStatus()
            loadPreferences()
        }
    }
    
    func login(token: String, username: String) async {
        do {
            try await secureStorage.save(token, key: "authToken")
            try localStorage.save(username, key: "lastUsername")
            self.username = username
            self.isLoggedIn = true
        } catch {
            print("Error logging in: \(error)")
        }
    }
    
    func logout() async {
        do {
            try await secureStorage.delete(key: "authToken")
            if !rememberMe {
                try localStorage.delete(key: "lastUsername")
            }
            self.isLoggedIn = false
        } catch {
            print("Error logging out: \(error)")
        }
    }
    
    private func checkLoginStatus() async {
        do {
            let token = try await secureStorage.retrieve(key: "authToken")
            self.isLoggedIn = token != nil
        } catch {
            self.isLoggedIn = false
        }
    }
    
    private func loadPreferences() {
        do {
            let savedUsername: String? = try localStorage.retrieve(String.self, key: "lastUsername")
            let remember: Bool? = try localStorage.retrieve(Bool.self, key: "rememberMe")
            
            self.username = savedUsername ?? ""
            self.rememberMe = remember ?? false
        } catch {
            print("Error loading preferences: \(error)")
        }
    }
}
```

### Vista SwiftUI

```swift
struct LoginView: View {
    @State private var viewModel = LoginViewModel()
    @State private var password = ""
    
    var body: some View {
        VStack {
            if viewModel.isLoggedIn {
                Text("Welcome, \(viewModel.username)!")
                Button("Logout") {
                    Task {
                        await viewModel.logout()
                    }
                }
            } else {
                TextField("Username", text: $viewModel.username)
                SecureField("Password", text: $password)
                Toggle("Remember me", isOn: $viewModel.rememberMe)
                
                Button("Login") {
                    Task {
                        // Simular autenticación
                        let token = "fake-token-123"
                        await viewModel.login(token: token, username: viewModel.username)
                    }
                }
            }
        }
        .padding()
    }
}
```

---

## 🧪 Testing

### Mock de LocalStorage

```swift
final class MockLocalStorage: LocalStorage {
    private var storage: [String: Data] = [:]
    
    func save<T: Codable>(_ value: T, key: String) throws {
        let data = try JSONEncoder().encode(value)
        storage[key] = data
    }
    
    func retrieve<T: Codable>(_ type: T.Type, key: String) throws -> T? {
        guard let data = storage[key] else { return nil }
        return try JSONDecoder().decode(T.self, from: data)
    }
    
    func delete(key: String) throws {
        storage.removeValue(forKey: key)
    }
    
    func clear() throws {
        storage.removeAll()
    }
}
```

### Mock de SecureStorage

```swift
actor MockSecureStorage: SecureStorage {
    private var storage: [String: String] = [:]
    
    func save(_ value: String, key: String) async throws {
        storage[key] = value
    }
    
    func retrieve(key: String) async throws -> String? {
        return storage[key]
    }
    
    func delete(key: String) async throws {
        storage.removeValue(forKey: key)
    }
    
    func clear() async throws {
        storage.removeAll()
    }
}
```

### Test del ViewModel

```swift
import Testing
@testable import MyApp

@Suite("LoginViewModel Tests")
struct LoginViewModelTests {
    
    @Test("Login saves token")
    @MainActor
    func loginSavesToken() async throws {
        // Given
        let mockSecure = MockSecureStorage()
        let mockLocal = MockLocalStorage()
        let viewModel = LoginViewModel(
            secureStorage: mockSecure,
            localStorage: mockLocal
        )
        
        // When
        await viewModel.login(token: "test-token", username: "john")
        
        // Then
        let token = try await mockSecure.retrieve(key: "authToken")
        #expect(token == "test-token")
        #expect(viewModel.isLoggedIn == true)
    }
    
    @Test("Logout removes token")
    @MainActor
    func logoutRemovesToken() async throws {
        // Given
        let mockSecure = MockSecureStorage()
        let mockLocal = MockLocalStorage()
        let viewModel = LoginViewModel(
            secureStorage: mockSecure,
            localStorage: mockLocal
        )
        
        await viewModel.login(token: "test-token", username: "john")
        
        // When
        await viewModel.logout()
        
        // Then
        let token = try await mockSecure.retrieve(key: "authToken")
        #expect(token == nil)
        #expect(viewModel.isLoggedIn == false)
    }
}
```

---

## 🏛️ Arquitectura

### Estructura del Paquete

```
StorageCore/
├── Protocols/
│   ├── LocalStorage.swift       # Protocolo sync para UserDefaults
│   └── SecureStorage.swift      # Protocolo async para Keychain
│
└── Implementation/
    ├── UserDefaultsStorage.swift  # Implementación UserDefaults
    └── KeychainStorage.swift      # Implementación Keychain + Actor
```

### Diagrama de Capas

```
┌─────────────────────────────────────┐
│         Tu Aplicación               │
│  (ViewModels, Managers, Services)   │
└─────────────┬───────────────────────┘
              │
              ▼
┌─────────────────────────────────────┐
│        StorageCore (Protocols)      │
│   LocalStorage  |  SecureStorage    │
└─────────────┬───────────────────────┘
              │
              ▼
┌─────────────────────────────────────┐
│    StorageCore (Implementations)    │
│  UserDefaults   |   Keychain+Actor  │
└─────────────┬───────────────────────┘
              │
              ▼
┌─────────────────────────────────────┐
│         iOS System APIs             │
│   UserDefaults  |  Security.framework │
└─────────────────────────────────────┘
```

### Principios

- **Separation of Concerns:** Dos protocolos para dos propósitos
- **Dependency Injection:** Fácil testear con mocks
- **Thread Safety:** Actor para Keychain, nativo para UserDefaults
- **Fail-safe:** Fallback automático en Keychain

---

## ❓ FAQ

### ¿Cuál usar: LocalStorage o SecureStorage?

| Dato | LocalStorage | SecureStorage |
|------|--------------|---------------|
| Preferencias UI | ✅ | ❌ |
| Token auth | ❌ | ✅ |
| API key | ❌ | ✅ |
| Password | ❌ | ✅ |
| Cache | ✅ | ❌ |
| Configuración | ✅ | ❌ |

### ¿Por qué SecureStorage es async?

Keychain usa un **actor interno** para thread-safety, lo que requiere `async/await`. UserDefaults es thread-safe nativamente, por eso es sync.

### ¿Puedo usar SecureStorage desde código sync?

No directamente. Necesitas usar `Task`:

```swift
// ❌ No compila
let token = try secureStorage.retrieve(key: "auth")

// ✅ Correcto
Task {
    let token = try await secureStorage.retrieve(key: "auth")
}
```

### ¿Qué pasa si Keychain falla?

El paquete automáticamente usa **fallback en memoria**. Los datos se pierden al cerrar la app, pero la app no crashea.

### ¿Cómo compartir datos entre app y extension?

**Para UserDefaults:**
```swift
let groupDefaults = UserDefaults(suiteName: "group.com.myapp")!
let storage = UserDefaultsStorage(userDefaults: groupDefaults)
```

**Para Keychain:**
```swift
let storage = KeychainStorage(accessGroup: "group.com.myapp")
```

**Configurar en Xcode:**
1. App Capabilities → App Groups → Añadir grupo
2. Extension Capabilities → App Groups → Mismo grupo
3. Keychain Sharing → Añadir grupo (solo para Keychain)

### ¿Cuántos datos puedo guardar?

| Storage | Límite recomendado | Límite técnico |
|---------|-------------------|----------------|
| UserDefaults | 100KB - 1MB | ~100MB |
| Keychain | 100 bytes - 1KB | ~4KB |

### ¿Es seguro para producción?

✅ Sí:
- 27 tests passing
- Swift 6 concurrency compatible
- Thread-safe
- Usado en apps reales

### ¿Funciona en macOS?

✅ Sí, soporta iOS 15+ y macOS 12+

---

## 📚 Documentación Adicional

- [INSTALLATION.md](INSTALLATION.md) - Guía de instalación paso a paso
- [CONCURRENCY.md](CONCURRENCY.md) - Explicación de thread-safety
- [ACTOR_SOLUTION.md](ACTOR_SOLUTION.md) - Detalles de implementación actor
- [CHANGES_SUMMARY.md](CHANGES_SUMMARY.md) - Historial de cambios

---

## 🤝 Contribuir

¡Las contribuciones son bienvenidas!

1. Fork el proyecto
2. Crea tu feature branch: `git checkout -b feature/amazing-feature`
3. Commit tus cambios: `git commit -m 'Add amazing feature'`
4. Push al branch: `git push origin feature/amazing-feature`
5. Abre un Pull Request

---

## 📄 Licencia

Este proyecto está bajo la licencia MIT. Ver [LICENSE](LICENSE) para más detalles.

---

## 🙏 Agradecimientos

- Apple por Security.framework y UserDefaults
- Swift community por Swift Testing
- Todos los contribuidores

---

## 📞 Soporte

¿Problemas o preguntas?

- 🐛 [Reportar un bug](https://github.com/tu-usuario/StorageCore/issues)
- 💡 [Solicitar feature](https://github.com/tu-usuario/StorageCore/issues)
- 📧 Email: tu-email@example.com

---

**Hecho con ❤️ usando Swift 6.2**
