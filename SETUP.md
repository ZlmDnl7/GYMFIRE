# Guía de Configuración - GYMFIRE 🔥

Esta guía te ayudará a configurar y ejecutar la aplicación GYMFIRE en tu entorno de desarrollo.

## Prerrequisitos

- Flutter SDK (versión 3.0.0 o superior)
- Android Studio o VS Code
- Cuenta de Google para Firebase
- Git

## Pasos de Configuración

### 1. Clonar el Repositorio

```bash
git clone <url-del-repositorio>
cd GYMFIRE
```

### 2. Instalar Dependencias

```bash
flutter pub get
```

### 3. Configurar Firebase

#### 3.1 Crear Proyecto en Firebase Console

1. Ve a [Firebase Console](https://console.firebase.google.com)
2. Haz clic en "Crear proyecto"
3. Nombra tu proyecto (ej: "gymfire-app")
4. Habilita Google Analytics (opcional)
5. Crea el proyecto

#### 3.2 Configurar Authentication

1. En el panel lateral, ve a "Authentication"
2. Haz clic en "Comenzar"
3. Ve a la pestaña "Sign-in method"
4. Habilita "Correo electrónico/contraseña"
5. Guarda los cambios

#### 3.3 Configurar Firestore Database

1. Ve a "Firestore Database"
2. Haz clic en "Crear base de datos"
3. Selecciona "Comenzar en modo de prueba"
4. Elige una ubicación (ej: us-central1)
5. Crea la base de datos

#### 3.4 Configurar Storage

1. Ve a "Storage"
2. Haz clic en "Comenzar"
3. Acepta las reglas por defecto
4. Elige una ubicación (ej: us-central1)
5. Crear bucket

#### 3.5 Configurar la Aplicación Android

1. En la configuración del proyecto, haz clic en el ícono de Android
2. Registra tu aplicación:
   - Nombre del paquete: `com.example.gymfire`
   - Apodo de la aplicación: `GYMFIRE`
3. Descarga el archivo `google-services.json`
4. Coloca el archivo en `android/app/google-services.json`

#### 3.6 Configurar la Aplicación iOS (opcional)

1. En la configuración del proyecto, haz clic en el ícono de iOS
2. Registra tu aplicación:
   - ID del paquete: `com.example.gymfire`
   - Apodo de la aplicación: `GYMFIRE`
3. Descarga el archivo `GoogleService-Info.plist`
4. Coloca el archivo en `ios/Runner/GoogleService-Info.plist`

### 4. Configurar Reglas de Firestore

Copia y pega las siguientes reglas en la pestaña "Reglas" de Firestore:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Users collection
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    
    // Posts collection
    match /posts/{postId} {
      allow read: if request.auth != null;
      allow create: if request.auth != null && request.auth.uid == resource.data.ownerId;
      allow update, delete: if request.auth != null && request.auth.uid == resource.data.ownerId;
    }
    
    // Comments subcollection
    match /posts/{postId}/comments/{commentId} {
      allow read: if request.auth != null;
      allow create: if request.auth != null;
    }
  }
}
```

### 5. Configurar Reglas de Storage

Copia y pega las siguientes reglas en la pestaña "Reglas" de Storage:

```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /{allPaths=**} {
      allow read, write: if request.auth != null;
    }
  }
}
```

### 6. Agregar Imagen de Fondo

1. Descarga una imagen de gimnasio (1080x1920px recomendado)
2. Renómbrala como `gym_background.jpg`
3. Colócala en la carpeta `assets/images/`

### 7. Ejecutar la Aplicación

```bash
# Para Android
flutter run

# Para iOS (solo en macOS)
flutter run -d ios

# Para web
flutter run -d web
```

## Estructura de Datos en Firestore

### Colección: users
```json
{
  "displayName": "string",
  "email": "string",
  "photoUrl": "string",
  "bio": "string",
  "objetivo": "Perder peso | Ganar masa | Tonificar | Mantener",
  "nivel": "Principiante | Intermedio | Avanzado",
  "createdAt": "timestamp"
}
```

### Colección: posts
```json
{
  "ownerId": "string",
  "titulo": "string",
  "descripcion": "string",
  "categoria": "Rutina | Ejercicio | Producto | Consejo",
  "objetivo": "Perder peso | Ganar masa | Tonificar | Mantener",
  "imagenUrl": "string",
  "autor": "string",
  "fecha": "timestamp"
}
```

### Subcolección: posts/{postId}/comments
```json
{
  "userId": "string",
  "userName": "string",
  "photoUrl": "string",
  "texto": "string",
  "timestamp": "timestamp"
}
```

## Solución de Problemas

### Error: "No Firebase App '[DEFAULT]' has been created"
- Verifica que `google-services.json` esté en la ubicación correcta
- Ejecuta `flutter clean` y `flutter pub get`

### Error: "Permission denied"
- Verifica que las reglas de Firestore estén configuradas correctamente
- Asegúrate de que el usuario esté autenticado

### Error: "Image not found"
- Verifica que `gym_background.jpg` esté en `assets/images/`
- Ejecuta `flutter pub get` después de agregar la imagen

### Error de compilación
- Ejecuta `flutter clean`
- Ejecuta `flutter pub get`
- Ejecuta `flutter pub upgrade`

## Comandos Útiles

```bash
# Limpiar proyecto
flutter clean

# Obtener dependencias
flutter pub get

# Actualizar dependencias
flutter pub upgrade

# Verificar configuración
flutter doctor

# Ejecutar tests
flutter test

# Generar APK
flutter build apk --release

# Generar AAB
flutter build appbundle --release
```

## Notas Importantes

1. **Seguridad**: Las reglas de Firestore y Storage están configuradas para desarrollo. En producción, considera reglas más restrictivas.

2. **Imágenes**: La aplicación requiere una imagen de fondo. Sin ella, la pantalla de login mostrará un error.

3. **Permisos**: La aplicación solicita permisos de cámara y almacenamiento para la funcionalidad de imágenes.

4. **Testing**: Usa un dispositivo físico o emulador para probar todas las funcionalidades, especialmente la cámara y el almacenamiento.

## Soporte

Si encuentras problemas durante la configuración:

1. Verifica que todos los archivos de configuración estén en su lugar
2. Revisa los logs de Flutter: `flutter logs`
3. Consulta la documentación oficial de Firebase
4. Verifica que tu proyecto Firebase esté configurado correctamente

¡Disfruta desarrollando con GYMFIRE! 🔥
