import 'package:flutter/material.dart';
import 'dart:io';
import '../models/user_model.dart';
import '../services/firebase_service.dart';
import 'auth_provider.dart';
import '../core/utils/safe_notifier.dart';

class ProfileProvider with ChangeNotifier, SafeNotifier {
  UserModel? _userModel;
  bool _isLoading = false;
  String? _errorMessage;

  UserModel? get userModel => _userModel;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void setUserModel(UserModel userModel) {
    _userModel = userModel;
    safeNotifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    safeNotifyListeners();
  }

  Future<bool> updateProfile({
    required String uid,
    required String displayName,
    required String bio,
    required String objetivo,
    required String nivel,
    File? imageFile,
    AuthProvider? authProvider,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      safeNotifyListeners();

      String? photoUrl = _userModel?.photoUrl;
      String? oldPhotoUrl; // Guardar URL de la foto anterior para eliminarla después

      // Subir imagen con timeout
      if (imageFile != null) {
        // Guardar la URL de la foto anterior antes de subir la nueva
        oldPhotoUrl = _userModel?.photoUrl;
        
        try {
          final fileName = 'profile_$uid.jpg';
          photoUrl = await FirebaseService.uploadImage(
            imageFile: imageFile,
            path: 'profile_images/$fileName',
          ).timeout(
            const Duration(seconds: 30),
            onTimeout: () {
              throw Exception('Tiempo de espera agotado al subir imagen. Verifica tu conexión.');
            },
          );
          
          // Si la subida fue exitosa y hay una foto anterior, eliminarla
          // IMPORTANTE: Solo eliminar si la URL anterior pertenece a este usuario
          if (oldPhotoUrl != null && oldPhotoUrl.isNotEmpty) {
            // Verificar que la URL anterior contiene el UID del usuario actual
            // Esto previene que se eliminen imágenes de otros usuarios
            final expectedPath = 'profile_$uid';
            if (oldPhotoUrl.contains(expectedPath)) {
              try {
                await FirebaseService.deleteImage(oldPhotoUrl, expectedUid: uid).timeout(
                  const Duration(seconds: 10),
                  onTimeout: () {
                    // No fallar si la eliminación tarda, solo loguear
                    print('Timeout eliminando foto anterior: $oldPhotoUrl');
                  },
                );
              } catch (e) {
                // No fallar si hay error al eliminar la foto anterior, solo loguear
                print('Error eliminando foto anterior: $e');
              }
            } else {
              // Si la URL no corresponde a este usuario, no eliminar
              print('No se eliminó la imagen anterior porque no pertenece a este usuario: $oldPhotoUrl');
            }
          }
        } catch (e) {
          _errorMessage = 'Error al subir imagen: ${e.toString()}';
          return false;
        }
      }

      final updateData = {
        'displayName': displayName,
        'bio': bio,
        'objetivo': objetivo,
        'nivel': nivel,
      };

      if (photoUrl != null) {
        updateData['photoUrl'] = photoUrl;
      }

      // Actualizar documento con timeout
      try {
        await FirebaseService.updateUserDocument(
          uid: uid,
          data: updateData,
        ).timeout(
          const Duration(seconds: 15),
          onTimeout: () {
            throw Exception('Tiempo de espera agotado. Verifica tu conexión a Internet.');
          },
        );
      } catch (e) {
        String errorMsg = 'Error al actualizar perfil';
        if (e.toString().contains('timeout') || e.toString().contains('Internet')) {
          errorMsg = 'Sin conexión a Internet. Verifica tu conexión y vuelve a intentar.';
        } else if (e.toString().contains('UNAVAILABLE') || e.toString().contains('host')) {
          errorMsg = 'No se puede conectar a Firebase. Verifica tu conexión a Internet.';
        } else {
          errorMsg = 'Error: ${e.toString()}';
        }
        _errorMessage = errorMsg;
        return false;
      }

      // Actualizar el modelo local solo si existe, si no, crear uno nuevo desde authProvider
      if (_userModel != null) {
        _userModel = _userModel!.copyWith(
          displayName: displayName,
          bio: bio,
          objetivo: objetivo,
          nivel: nivel,
          photoUrl: photoUrl,
        );
      } else if (authProvider != null && authProvider.userModel != null) {
        // Si no existe _userModel, crear uno nuevo desde authProvider
        _userModel = authProvider.userModel!.copyWith(
          displayName: displayName,
          bio: bio,
          objetivo: objetivo,
          nivel: nivel,
          photoUrl: photoUrl,
        );
      }

      // Actualizar también el AuthProvider si está disponible (con timeout)
      if (authProvider != null && _userModel != null) {
        try {
          authProvider.updateUserModel(_userModel!);
          // Recargar el perfil para asegurar sincronización (con timeout más corto)
          try {
            await authProvider.reloadUserProfile().timeout(
              const Duration(seconds: 10),
              onTimeout: () {
                // No fallar si la recarga tarda, ya actualizamos el modelo localmente
              },
            );
          } catch (e) {
            // Ignorar errores de recarga, ya actualizamos localmente
          }
        } catch (e) {
          // Si hay error al actualizar, no crashear
          _errorMessage = 'Error al actualizar perfil local: ${e.toString()}';
        }
      }

      return true;
    } catch (e) {
      String errorMsg = 'Error al actualizar perfil';
      if (e.toString().contains('timeout') || e.toString().contains('Internet')) {
        errorMsg = 'Sin conexión a Internet. Verifica tu conexión y vuelve a intentar.';
      } else if (e.toString().contains('UNAVAILABLE') || e.toString().contains('host')) {
        errorMsg = 'No se puede conectar a Firebase. Verifica tu conexión a Internet.';
      } else {
        errorMsg = 'Error: ${e.toString()}';
      }
      _errorMessage = errorMsg;
      return false;
    } finally {
      _isLoading = false;
      safeNotifyListeners();
    }
  }
}
