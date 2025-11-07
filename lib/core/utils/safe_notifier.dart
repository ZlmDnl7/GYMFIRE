import 'package:flutter/foundation.dart';

/// Mixin para hacer notifyListeners más seguro
mixin SafeNotifier on ChangeNotifier {
  bool _isDisposed = false;

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  /// Notifica listeners de forma segura, capturando cualquier error
  void safeNotifyListeners() {
    if (_isDisposed) return;
    try {
      notifyListeners();
    } catch (e) {
      // Ignorar errores al notificar (puede ocurrir si el widget fue disposed)
      // Esto previene crashes cuando se llama notifyListeners después de dispose
    }
  }
}

