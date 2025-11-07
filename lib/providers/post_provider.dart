import 'package:flutter/material.dart';
import '../models/post_model.dart';
import '../services/firebase_service.dart';
import '../core/utils/safe_notifier.dart';

class PostProvider with ChangeNotifier, SafeNotifier {
  List<PostModel> _posts = [];
  List<PostModel> _userPosts = [];
  PostModel? _currentPost;
  bool _isLoading = false;
  String? _errorMessage;

  List<PostModel> get posts => _posts;
  List<PostModel> get userPosts => _userPosts;
  PostModel? get currentPost => _currentPost;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void clearError() {
    _errorMessage = null;
    safeNotifyListeners();
  }

  Future<void> loadPosts() async {
    try {
      _isLoading = true;
      safeNotifyListeners();

      final snapshot = await FirebaseService.getPostsStream().first.timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw Exception('Tiempo de espera agotado. Verifica tu conexión.');
        },
      );
      _posts = snapshot.docs
          .map((doc) => PostModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      String errorMsg = 'Error al cargar publicaciones';
      if (e.toString().contains('timeout') || e.toString().contains('Internet')) {
        errorMsg = 'Sin conexión a Internet. Verifica tu conexión.';
      } else if (e.toString().contains('UNAVAILABLE') || e.toString().contains('host')) {
        errorMsg = 'No se puede conectar a Firebase. Verifica tu conexión.';
      } else {
        errorMsg = 'Error: ${e.toString()}';
      }
      _errorMessage = errorMsg;
    } finally {
      _isLoading = false;
      safeNotifyListeners();
    }
  }

  Future<void> loadUserPosts(String userId) async {
    try {
      _isLoading = true;
      safeNotifyListeners();

      final snapshot = await FirebaseService.getUserPosts(userId).first.timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw Exception('Tiempo de espera agotado. Verifica tu conexión.');
        },
      );
      _userPosts = snapshot.docs
          .map((doc) => PostModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      String errorMsg = 'Error al cargar publicaciones del usuario';
      if (e.toString().contains('timeout') || e.toString().contains('Internet')) {
        errorMsg = 'Sin conexión a Internet. Verifica tu conexión.';
      } else if (e.toString().contains('UNAVAILABLE') || e.toString().contains('host')) {
        errorMsg = 'No se puede conectar a Firebase. Verifica tu conexión.';
      } else {
        errorMsg = 'Error: ${e.toString()}';
      }
      _errorMessage = errorMsg;
    } finally {
      _isLoading = false;
      safeNotifyListeners();
    }
  }

  Future<void> loadPost(String postId) async {
    try {
      _isLoading = true;
      safeNotifyListeners();

      final doc = await FirebaseService.getPost(postId).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw Exception('Tiempo de espera agotado. Verifica tu conexión.');
        },
      );
      if (doc.exists) {
        _currentPost = PostModel.fromFirestore(doc);
      } else {
        _errorMessage = 'Publicación no encontrada';
      }
    } catch (e) {
      String errorMsg = 'Error al cargar publicación';
      if (e.toString().contains('timeout') || e.toString().contains('Internet')) {
        errorMsg = 'Sin conexión a Internet. Verifica tu conexión.';
      } else if (e.toString().contains('UNAVAILABLE') || e.toString().contains('host')) {
        errorMsg = 'No se puede conectar a Firebase. Verifica tu conexión.';
      } else {
        errorMsg = 'Error: ${e.toString()}';
      }
      _errorMessage = errorMsg;
    } finally {
      _isLoading = false;
      safeNotifyListeners();
    }
  }

  Future<bool> createPost({
    required String ownerId,
    required String titulo,
    required String descripcion,
    required String categoria,
    required String objetivo,
    required String imagenUrl,
    required String autor,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      safeNotifyListeners();

      await FirebaseService.createPost(
        ownerId: ownerId,
        titulo: titulo,
        descripcion: descripcion,
        categoria: categoria,
        objetivo: objetivo,
        imagenUrl: imagenUrl,
        autor: autor,
      ).timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw Exception('Tiempo de espera agotado. Verifica tu conexión.');
        },
      );

      return true;
    } catch (e) {
      String errorMsg = 'Error al crear publicación';
      if (e.toString().contains('timeout') || e.toString().contains('Internet')) {
        errorMsg = 'Sin conexión a Internet. Verifica tu conexión.';
      } else if (e.toString().contains('UNAVAILABLE') || e.toString().contains('host')) {
        errorMsg = 'No se puede conectar a Firebase. Verifica tu conexión.';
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

  Future<bool> updatePost({
    required String postId,
    required String titulo,
    required String descripcion,
    required String categoria,
    required String objetivo,
    String? imagenUrl,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      safeNotifyListeners();

      final updateData = {
        'titulo': titulo,
        'descripcion': descripcion,
        'categoria': categoria,
        'objetivo': objetivo,
      };

      if (imagenUrl != null) {
        updateData['imagenUrl'] = imagenUrl;
      }

      await FirebaseService.updatePost(
        postId: postId,
        data: updateData,
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw Exception('Tiempo de espera agotado. Verifica tu conexión.');
        },
      );

      return true;
    } catch (e) {
      String errorMsg = 'Error al actualizar publicación';
      if (e.toString().contains('timeout') || e.toString().contains('Internet')) {
        errorMsg = 'Sin conexión a Internet. Verifica tu conexión.';
      } else if (e.toString().contains('UNAVAILABLE') || e.toString().contains('host')) {
        errorMsg = 'No se puede conectar a Firebase. Verifica tu conexión.';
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

  Future<bool> deletePost(String postId) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      safeNotifyListeners();

      // Obtener el post antes de eliminarlo para poder eliminar la imagen
      PostModel? postToDelete;
      try {
        postToDelete = _posts.firstWhere(
          (p) => p.id == postId,
          orElse: () => _userPosts.firstWhere(
            (p) => p.id == postId,
            orElse: () => _currentPost!,
          ),
        );
      } catch (e) {
        // Si no está en memoria, intentar obtenerlo de Firestore
        try {
          final doc = await FirebaseService.getPost(postId);
          if (doc.exists) {
            postToDelete = PostModel.fromFirestore(doc);
          }
        } catch (e2) {
          // Si no se puede obtener, continuar sin eliminar la imagen
        }
      }

      // Eliminar el post de Firestore
      await FirebaseService.deletePost(postId).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw Exception('Tiempo de espera agotado. Verifica tu conexión.');
        },
      );

      // Eliminar la imagen de Storage si existe
      if (postToDelete != null && postToDelete.imagenUrl.isNotEmpty) {
        try {
          await FirebaseService.deleteImage(postToDelete.imagenUrl).timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              // Si falla eliminar la imagen, no fallar todo - solo loguear
              print('Timeout eliminando imagen: ${postToDelete!.imagenUrl}');
            },
          );
        } catch (e) {
          // Si falla eliminar la imagen, no fallar todo - solo loguear
          print('Error eliminando imagen: $e');
        }
      }

      _posts.removeWhere((post) => post.id == postId);
      _userPosts.removeWhere((post) => post.id == postId);

      return true;
    } catch (e) {
      String errorMsg = 'Error al eliminar publicación';
      if (e.toString().contains('timeout') || e.toString().contains('Internet')) {
        errorMsg = 'Sin conexión a Internet. Verifica tu conexión.';
      } else if (e.toString().contains('UNAVAILABLE') || e.toString().contains('host')) {
        errorMsg = 'No se puede conectar a Firebase. Verifica tu conexión.';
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

  bool canEditPost(String postId, String currentUserId) {
    final post = _posts.firstWhere(
      (p) => p.id == postId,
      orElse: () => _userPosts.firstWhere(
        (p) => p.id == postId,
        orElse: () => _currentPost!,
      ),
    );
    return post.ownerId == currentUserId;
  }
}
