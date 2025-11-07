import 'package:flutter/material.dart';
import '../models/post_model.dart';
import '../services/firebase_service.dart';
import '../core/utils/safe_notifier.dart';

class SearchProvider with ChangeNotifier, SafeNotifier {
  List<PostModel> _searchResults = [];
  bool _isLoading = false;
  String? _errorMessage;
  String _searchTerm = '';
  String _selectedCategoria = 'Todo';
  String _selectedObjetivo = 'Todos';

  List<PostModel> get searchResults => _searchResults;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get searchTerm => _searchTerm;
  String get selectedCategoria => _selectedCategoria;
  String get selectedObjetivo => _selectedObjetivo;

  void clearError() {
    _errorMessage = null;
    safeNotifyListeners();
  }

  void setSearchTerm(String term) {
    _searchTerm = term;
    safeNotifyListeners();
  }

  void setSelectedCategoria(String categoria) {
    _selectedCategoria = categoria;
    safeNotifyListeners();
  }

  void setSelectedObjetivo(String objetivo) {
    _selectedObjetivo = objetivo;
    safeNotifyListeners();
  }

  void clearFilters() {
    _searchTerm = '';
    _selectedCategoria = 'Todo';
    _selectedObjetivo = 'Todos';
    _searchResults = [];
    safeNotifyListeners();
  }

  Future<void> searchPosts() async {
    try {
      _isLoading = true;
      _errorMessage = null;
      safeNotifyListeners();

      // Obtener todos los posts sin filtros de Firestore con timeout
      final snapshot = await FirebaseService.searchPosts(
        searchTerm: null,
        categoria: null,
        objetivo: null,
      ).first.timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw Exception('Tiempo de espera agotado. Verifica tu conexión a Internet.');
        },
      );

      // Procesar en un isolate para evitar bloquear el hilo principal
      final allPosts = await Future.microtask(() {
        return snapshot.docs
            .map((doc) {
              try {
                return PostModel.fromFirestore(doc);
              } catch (e) {
                return null;
              }
            })
            .where((post) => post != null)
            .cast<PostModel>()
            .toList();
      });

      // Filtrar completamente en memoria de forma asíncrona
      final filteredPosts = await Future.microtask(() {
        List<PostModel> result = allPosts;

        // Filtrar por categoría
        if (_selectedCategoria != 'Todo') {
          result = result.where((post) => post.categoria == _selectedCategoria).toList();
        }

        // Filtrar por objetivo
        if (_selectedObjetivo != 'Todos') {
          result = result.where((post) => post.objetivo == _selectedObjetivo).toList();
        }

        // Filtrar por término de búsqueda
        if (_searchTerm.isNotEmpty) {
          final lowerSearchTerm = _searchTerm.toLowerCase();
          result = result.where((post) {
            return post.titulo.toLowerCase().contains(lowerSearchTerm) ||
                   post.descripcion.toLowerCase().contains(lowerSearchTerm);
          }).toList();
        }

        return result;
      });

      _searchResults = filteredPosts;
    } catch (e) {
      String errorMsg = 'Error al buscar publicaciones';
      if (e.toString().contains('timeout') || e.toString().contains('Internet')) {
        errorMsg = 'Sin conexión a Internet. Verifica tu conexión y vuelve a intentar.';
      } else if (e.toString().contains('UNAVAILABLE') || e.toString().contains('host')) {
        errorMsg = 'No se puede conectar a Firebase. Verifica tu conexión a Internet.';
      } else {
        errorMsg = 'Error: ${e.toString()}';
      }
      _errorMessage = errorMsg;
      _searchResults = []; // Limpiar resultados en caso de error
    } finally {
      _isLoading = false;
      safeNotifyListeners();
    }
  }
}
