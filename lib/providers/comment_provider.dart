import 'package:flutter/material.dart';
import '../models/comment_model.dart';
import '../services/firebase_service.dart';
import '../core/utils/safe_notifier.dart';

class CommentProvider with ChangeNotifier, SafeNotifier {
  final List<CommentModel> _comments = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<CommentModel> get comments => _comments;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void clearError() {
    _errorMessage = null;
    safeNotifyListeners();
  }

  Future<bool> addComment({
    required String postId,
    required String userId,
    required String userName,
    required String photoUrl,
    required String texto,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      safeNotifyListeners();

      await FirebaseService.addComment(
        postId: postId,
        userId: userId,
        userName: userName,
        photoUrl: photoUrl,
        texto: texto,
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw Exception('Tiempo de espera agotado. Verifica tu conexión.');
        },
      );

      return true;
    } catch (e) {
      String errorMsg = 'Error al agregar comentario';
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
}
