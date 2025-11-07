import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import '../services/firebase_service.dart';
import '../core/utils/safe_notifier.dart';

class AuthProvider with ChangeNotifier, SafeNotifier {
  User? _user;
  UserModel? _userModel;
  bool _isLoading = false;
  String? _errorMessage;

  User? get user => _user;
  UserModel? get userModel => _userModel;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  AuthProvider() {
    // NO inicializar inmediatamente - esperar MUCHO más tiempo
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Esperar 1.5 segundos antes de inicializar para que la UI esté completamente lista
      Future.delayed(const Duration(milliseconds: 1500), () {
        _init();
      });
    });
  }

  void _init() async {
    try {
      // Escuchar cambios de auth de forma asíncrona
      FirebaseService.authStateChanges.listen((User? user) {
        try {
          if (_user != user) {
            _user = user;
            if (user != null) {
              // NO cargar modelo inmediatamente - esperar más tiempo
              Future.delayed(const Duration(milliseconds: 500), () {
                if (_user == user) { // Verificar que el usuario no cambió
                  _loadUserModel().catchError((e) {
                    // Ignorar errores de carga
                  });
                }
              });
            } else {
              _userModel = null;
            }
            // Notificar de forma segura
            safeNotifyListeners();
          }
        } catch (e) {
          // Manejar errores del listener sin crashear
          _errorMessage = 'Error en listener: ${e.toString()}';
          safeNotifyListeners();
        }
      });
    } catch (e) {
      // Error en AuthProvider - continuar sin notificar
      _errorMessage = 'Error inicializando AuthProvider: ${e.toString()}';
      safeNotifyListeners();
    }
  }

  bool _isLoadingUserModel = false;

  Future<void> _loadUserModel() async {
    // Evitar cargar múltiples veces simultáneamente
    if (_isLoadingUserModel || _user == null) return;
    
    _isLoadingUserModel = true;
    try {
      final doc = await FirebaseService.getUserDocument(_user!.uid).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw Exception('Tiempo de espera agotado. Verifica tu conexión.');
        },
      );
      if (doc.exists) {
        final newUserModel = UserModel.fromFirestore(doc);
        // Solo actualizar y notificar si el modelo cambió
        if (_userModel?.uid != newUserModel.uid || 
            _userModel?.displayName != newUserModel.displayName ||
            _userModel?.bio != newUserModel.bio ||
            _userModel?.objetivo != newUserModel.objetivo ||
            _userModel?.nivel != newUserModel.nivel) {
          _userModel = newUserModel;
          _errorMessage = null;
          
          // Debug: Ver qué datos se cargan (solo una vez)
          print('Usuario cargado: ${_userModel?.displayName}');
          print('Bio cargada: ${_userModel?.bio}');
          print('Objetivo: ${_userModel?.objetivo}');
          print('Nivel: ${_userModel?.nivel}');
          
          // Notificar solo si hubo cambios
          safeNotifyListeners();
        }
      } else {
        // Si no existe el documento, crear uno automáticamente
        await _createUserProfile().catchError((e) {
          // Si falla crear perfil, no crashear
          _errorMessage = 'Error creando perfil: ${e.toString()}';
        });
      }
    } catch (e) {
      String errorMsg = 'Error cargando perfil';
      if (e.toString().contains('timeout') || e.toString().contains('Internet')) {
        errorMsg = 'Sin conexión a Internet. Verifica tu conexión.';
      } else if (e.toString().contains('UNAVAILABLE') || e.toString().contains('host')) {
        errorMsg = 'No se puede conectar a Firebase. Verifica tu conexión.';
      } else {
        errorMsg = 'Error: ${e.toString()}';
      }
      // Solo actualizar error si cambió
      if (_errorMessage != errorMsg) {
        _errorMessage = errorMsg;
        safeNotifyListeners();
      }
    } finally {
      _isLoadingUserModel = false;
    }
  }

  // Crear perfil automáticamente si no existe
  Future<void> _createUserProfile() async {
    if (_user != null) {
      try {
        final userModel = UserModel(
          uid: _user!.uid,
          displayName: _user!.displayName ?? 'Usuario',
          email: _user!.email ?? '',
          photoUrl: _user!.photoURL ?? '',
          bio: '',
          objetivo: 'Mantener',
          nivel: 'Principiante',
          createdAt: DateTime.now(),
        );

        await FirebaseService.createUserDocument(
          uid: _userModel!.uid,
          displayName: _userModel!.displayName,
          email: _userModel!.email,
          photoUrl: _userModel!.photoUrl,
          bio: _userModel!.bio,
          objetivo: _userModel!.objetivo,
          nivel: _userModel!.nivel,
        );
        _userModel = userModel;
        _errorMessage = null;
      } catch (e) {
        _errorMessage = 'Error creando perfil: ${e.toString()}';
      }
    }
  }

  // Método público para recargar perfil
  Future<void> reloadUserProfile() async {
    _userModel = null;
    try {
      await _loadUserModel().timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          _errorMessage = 'Tiempo de espera agotado. Verifica tu conexión.';
          safeNotifyListeners();
        },
      );
    } catch (e) {
      _errorMessage = 'Error al recargar perfil: ${e.toString()}';
      safeNotifyListeners();
    }
  }

  // Método para actualizar el userModel desde otros providers
  void updateUserModel(UserModel userModel) {
    _userModel = userModel;
    safeNotifyListeners();
  }

  Future<bool> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      safeNotifyListeners();

      await FirebaseService.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Esperar un momento para que el listener de authStateChanges se ejecute
      await Future.delayed(const Duration(milliseconds: 100));
      
      // Actualizar _user directamente desde Firebase para asegurar que esté sincronizado
      _user = FirebaseService.currentUser;
      
      // Si hay usuario, cargar su modelo
      if (_user != null) {
        _loadUserModel().catchError((e) {
          // Ignorar errores de carga
        });
      }
      
      // Notificar inmediatamente para que Consumer detecte el cambio
      safeNotifyListeners();

      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _getErrorMessage(e.code);
      return false;
    } catch (e) {
      _errorMessage = 'Error inesperado: $e';
      return false;
    } finally {
      _isLoading = false;
      safeNotifyListeners();
    }
  }

  Future<bool> createUserWithEmailAndPassword({
    required String email,
    required String password,
    required String displayName,
    String bio = '',
    String objetivo = 'Mantener',
    String nivel = 'Principiante',
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      safeNotifyListeners();

      final userCredential = await FirebaseService.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      await FirebaseService.createUserDocument(
        uid: userCredential.user!.uid,
        displayName: displayName,
        email: email,
        bio: bio,
        objetivo: objetivo,
        nivel: nivel,
      );

      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _getErrorMessage(e.code);
      return false;
    } catch (e) {
      _errorMessage = 'Error inesperado: $e';
      return false;
    } finally {
      _isLoading = false;
      safeNotifyListeners();
    }
  }

  Future<bool> sendPasswordResetEmail(String email) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      safeNotifyListeners();

      await FirebaseService.sendPasswordResetEmail(email);
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _getErrorMessage(e.code);
      return false;
    } catch (e) {
      _errorMessage = 'Error inesperado: $e';
      return false;
    } finally {
      _isLoading = false;
      safeNotifyListeners();
    }
  }

  Future<void> signOut() async {
    try {
      _isLoading = true;
      safeNotifyListeners();

      await FirebaseService.signOut();
      
      // Esperar un momento para que el listener de authStateChanges se ejecute
      await Future.delayed(const Duration(milliseconds: 100));
      
      // Actualizar _user y _userModel inmediatamente
      _user = null;
      _userModel = null;
      _errorMessage = null;
      
      // Notificar inmediatamente para que Consumer detecte el cambio
      safeNotifyListeners();
    } catch (e) {
      _errorMessage = 'Error al cerrar sesión: $e';
      safeNotifyListeners();
    } finally {
      _isLoading = false;
      safeNotifyListeners();
    }
  }

  Future<bool> updateProfile({
    required String displayName,
    required String bio,
    required String objetivo,
    required String nivel,
    String? photoUrl,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      safeNotifyListeners();

      final updateData = {
        'displayName': displayName,
        'bio': bio,
        'objetivo': objetivo,
        'nivel': nivel,
      };

      if (photoUrl != null) {
        updateData['photoUrl'] = photoUrl;
      }

      await FirebaseService.updateUserDocument(
        uid: _user!.uid,
        data: updateData,
      );

      _userModel = _userModel?.copyWith(
        displayName: displayName,
        bio: bio,
        objetivo: objetivo,
        nivel: nivel,
        photoUrl: photoUrl,
      );

      return true;
    } catch (e) {
      _errorMessage = 'Error al actualizar perfil: $e';
      return false;
    } finally {
      _isLoading = false;
      safeNotifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    safeNotifyListeners();
  }

  String _getErrorMessage(String errorCode) {
    switch (errorCode) {
      case 'user-not-found':
        return 'No se encontró un usuario con este correo electrónico.';
      case 'wrong-password':
        return 'Contraseña incorrecta.';
      case 'email-already-in-use':
        return 'Ya existe una cuenta con este correo electrónico.';
      case 'weak-password':
        return 'La contraseña es muy débil.';
      case 'invalid-email':
        return 'El correo electrónico no es válido.';
      case 'user-disabled':
        return 'Esta cuenta ha sido deshabilitada.';
      case 'too-many-requests':
        return 'Demasiados intentos. Intenta más tarde.';
      case 'operation-not-allowed':
        return 'Operación no permitida.';
      default:
        return 'Error de autenticación: $errorCode';
    }
  }
}
