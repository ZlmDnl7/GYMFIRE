# GYMFIRE 

Una aplicación móvil de fitness desarrollada en Flutter con Firebase, diseñada para conectar a la comunidad fitness y compartir rutinas, ejercicios, productos y consejos.

# Ejecutar GYMFIRE

## Pasos Rápidos para Ejecutar la Aplicación

### 1. Instalar Dependencias
```bash
flutter pub get
```

### 2. Configurar Firebase
1. Ve a [Firebase Console](https://console.firebase.google.com)
2. Crea un nuevo proyecto llamado "GYMFIRE"
3. Habilita Authentication (Email/Password)
4. Crea una base de datos Firestore
5. Habilita Storage
6. Descarga `google-services.json` y colócalo en `android/app/`

### 3. Agregar Imagen de Fondo
1. Descarga una imagen de gimnasio
2. Renómbrala como `gym_background.jpg`
3. Colócala en `assets/images/`

### 4. Ejecutar la Aplicación
```bash
flutter run
```

## Funcionalidades Implementadas

###  Autenticación Completa
- Login con email y contraseña
- Registro con validación
- Recuperación de contraseña
- Perfil de usuario editable

###  CRUD de Publicaciones
- Crear publicaciones con imagen
- Ver todas las publicaciones
- Ver mis publicaciones
- Editar publicaciones propias
- Eliminar publicaciones propias

###  Comentarios en Tiempo Real
- Sistema de comentarios
- Actualizaciones automáticas
- Interfaz de chat moderna

###  Búsqueda y Filtros
- Búsqueda por texto
- Filtros por categoría y objetivo
- Resultados en tiempo real

###  Gestión de Archivos
- Subida de imágenes a Firebase Storage
- Vista previa de imágenes
- Borrado seguro

##  Pantallas Implementadas

1. **Login** - Pantalla de inicio de sesión
2. **Registro** - Formulario de registro
3. **Recuperar Contraseña** - Recuperación de contraseña
4. **Home** - Feed global con filtros
5. **Mis Publicaciones** - Gestión de publicaciones propias
6. **Crear/Editar Post** - Formulario de publicaciones
7. **Detalle de Post** - Vista completa con comentarios
8. **Búsqueda** - Pantalla de búsqueda con filtros
9. **Perfil** - Perfil de usuario
10. **Editar Perfil** - Edición de perfil


##  Comandos

```bash
# Limpiar proyecto
flutter clean

# Obtener dependencias
flutter pub get

# Verificar configuración
flutter doctor

# Ejecutar en modo debug
flutter run

# Ejecutar en modo release
flutter run --release

# Generar APK
flutter build apk --release
```


