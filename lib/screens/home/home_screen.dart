import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import '../../services/firebase_service.dart';
import '../../models/post_model.dart';
import '../../widgets/post_card.dart';
import '../posts/create_edit_post_screen.dart';
import '../posts/my_posts_screen.dart';
import '../posts/post_detail_screen.dart';
import '../profile/profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  String _selectedCategoria = 'Todos';
  String _selectedObjetivo = 'Todos';
  String _searchTerm = ''; // Término de búsqueda
  final TextEditingController _searchController = TextEditingController();
  Stream<QuerySnapshot>? _postsStream;
  StreamSubscription<QuerySnapshot>? _streamSubscription;
  Object? _streamKey;
  bool _isProcessing = false; // Flag para evitar procesamiento simultáneo
  bool _isFirstBuild = true; // Flag para saber si es el primer build
  DateTime? _firstBuildTime; // Timestamp del primer build
  bool _readyToProcess = false; // Flag para saber si ya podemos procesar datos
  
  // Cache de posts parseados para evitar reprocesar
  List<PostModel>? _cachedAllPosts;
  String? _lastCacheKey;
  
  // Cache de posts filtrados por combinación de filtros
  final Map<String, List<PostModel>> _filteredCache = {};

  final List<String> _categorias = [
    'Todos',
    'Rutinas',
    'Hábitos',
    'Productos',
  ];

  final List<String> _objetivos = [
    'Todos',
    'Perder peso',
    'Ganar masa',
    'Tonificar',
    'Mantener',
  ];

  @override
  void initState() {
    super.initState();
    _firstBuildTime = DateTime.now();
    // NO inicializar el stream inmediatamente - esperar MUCHO más tiempo
    // Esperar 1 segundo después del primer frame para asegurar que la UI está completamente renderizada
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 1000), () {
        if (mounted) {
          _readyToProcess = true;
          _updateStream();
          setState(() {}); // Forzar rebuild para que StreamBuilder se active
        }
      });
    });
  }

  @override
  void dispose() {
    _streamSubscription?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  // Método para generar título dinámico
  String _getDynamicTitle() {
    // Si hay búsqueda activa, mostrar eso primero
    if (_searchTerm.isNotEmpty) {
      if (_selectedCategoria == 'Todos' && _selectedObjetivo == 'Todos') {
        return 'Buscando: "$_searchTerm"';
      } else if (_selectedCategoria == 'Todos') {
        return 'Buscando "$_searchTerm" - $_selectedObjetivo';
      } else if (_selectedObjetivo == 'Todos') {
        return 'Buscando "$_searchTerm" - $_selectedCategoria';
      } else {
        return 'Buscando "$_searchTerm" - $_selectedCategoria para $_selectedObjetivo';
      }
    }
    
    // Sin búsqueda, mostrar filtros normales
    if (_selectedCategoria == 'Todos' && _selectedObjetivo == 'Todos') {
      return 'Todas las publicaciones';
    } else if (_selectedCategoria == 'Todos') {
      return 'Publicaciones para $_selectedObjetivo';
    } else if (_selectedObjetivo == 'Todos') {
      return '$_selectedCategoria para todos los objetivos';
    } else {
      return '$_selectedCategoria para $_selectedObjetivo';
    }
  }

  // Actualizar stream solo cuando cambian los filtros
  void _updateStream() {
    if (!mounted) return;
    // NO hacer setState aquí - solo actualizar el stream si no existe
    if (_postsStream == null) {
      try {
        // Siempre obtener todos los posts (el filtrado se hace en memoria)
        // Pero NO suscribirse inmediatamente - el StreamBuilder lo hará cuando esté listo
        _postsStream = FirebaseService.searchPosts(
          categoria: null,
          objetivo: null,
        );
        // Actualizar key para forzar rebuild del StreamBuilder
        _streamKey = DateTime.now().millisecondsSinceEpoch;
      } catch (e) {
        // Si hay error, usar stream vacío
        _postsStream = const Stream.empty();
        _streamKey = DateTime.now().millisecondsSinceEpoch;
      }
    }
  }

  // Procesar y filtrar posts de forma asíncrona - COMPLETAMENTE fuera del hilo principal
  Future<List<PostModel>> _processAndFilterPosts(QuerySnapshot snapshot) async {
    // Generar key para cache de filtros (incluyendo término de búsqueda)
    final filterKey = '${_selectedCategoria}_${_selectedObjetivo}_${_searchTerm.toLowerCase().trim()}';
    
    // Si ya tenemos posts filtrados para estos filtros, retornar cache INMEDIATAMENTE
    if (_filteredCache.containsKey(filterKey)) {
      return Future.value(_filteredCache[filterKey]!);
    }
    
    // Evitar procesamiento simultáneo
    if (_isProcessing) {
      // Si hay cache de todos los posts, filtrar rápidamente
      if (_cachedAllPosts != null) {
        return Future.value(_filterPostsQuickly(_cachedAllPosts!));
      }
      return Future.value(<PostModel>[]);
    }
    
    // Si es el primer build, ESPERAR mucho más tiempo para asegurar que la UI está renderizada
    if (_isFirstBuild && _firstBuildTime != null) {
      final timeSinceFirstBuild = DateTime.now().difference(_firstBuildTime!);
      if (timeSinceFirstBuild.inMilliseconds < 1000) {
        // Esperar hasta que hayan pasado 1000ms desde el primer build
        await Future.delayed(Duration(milliseconds: 1000 - timeSinceFirstBuild.inMilliseconds));
      }
      _isFirstBuild = false;
    } else {
      // Para builds subsecuentes, esperar más tiempo también
      await Future.delayed(const Duration(milliseconds: 200));
    }
    
    _isProcessing = true;
    
    // Procesar en múltiples microtasks para no bloquear
    return Future.microtask(() async {
      try {
        // Generar key para cache basado en los documentos
        final firstDocId = snapshot.docs.isNotEmpty 
            ? snapshot.docs.first.id 
            : '';
        final cacheKey = '${snapshot.docs.length}_$firstDocId';
        
        // Usar cache si existe y la key coincide
        List<PostModel> allPosts;
        if (_cachedAllPosts != null && _lastCacheKey == cacheKey) {
          allPosts = _cachedAllPosts!;
        } else {
          // Parsear documentos de forma COMPLETAMENTE asíncrona
          allPosts = await _parseDocumentsAsync(snapshot.docs);
          
          // Actualizar cache de forma segura usando post frame callback
          if (mounted) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                _cachedAllPosts = allPosts;
                _lastCacheKey = cacheKey;
              }
            });
          }
        }

        // Filtrar posts de forma rápida
        final filteredPosts = _filterPostsQuickly(allPosts);
        
        // Guardar en cache de filtros usando post frame callback
        if (mounted) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              _filteredCache[filterKey] = filteredPosts;
              
              // Limitar cache a 10 entradas para no consumir mucha memoria
              if (_filteredCache.length > 10) {
                _filteredCache.remove(_filteredCache.keys.first);
              }
            }
          });
        }

        return filteredPosts;
      } catch (e) {
        // Si hay error general, retornar lista vacía o cache
        return _cachedAllPosts != null ? _filterPostsQuickly(_cachedAllPosts!) : <PostModel>[];
      } finally {
        _isProcessing = false;
      }
    });
  }

  // Parsear documentos de forma COMPLETAMENTE asíncrona sin bloquear
  // Procesar SOLO 10 documentos inicialmente con pausas MUY largas
  Future<List<PostModel>> _parseDocumentsAsync(List<DocumentSnapshot> docs) async {
    // Si no hay documentos, retornar vacío inmediatamente
    if (docs.isEmpty) {
      return <PostModel>[];
    }
    
    // Procesar directamente en chunks pequeños para NO bloquear el hilo principal
    final allPosts = <PostModel>[];
    
    // LIMITAR el número de documentos a procesar inicialmente para evitar bloqueos
    // Procesar SOLO los primeros 5 documentos inicialmente
    final maxDocsToProcess = docs.length > 5 ? 5 : docs.length;
    
    // Procesar en chunks de 1 documento con pausas MUY largas (50ms cada uno)
    for (int i = 0; i < maxDocsToProcess; i++) {
      // Cada documento, dar oportunidad al hilo principal con delay MUY largo
      if (i > 0) {
        // Esperar 50ms entre cada documento para asegurar que el hilo principal puede procesar frames
        await Future.delayed(const Duration(milliseconds: 50));
      }
      
      try {
        final post = PostModel.fromFirestore(docs[i]);
        if (post.id.isNotEmpty && post.titulo.isNotEmpty) {
          allPosts.add(post);
        }
      } catch (e) {
        continue;
      }
    }
    
    // Si hay más documentos, procesarlos en background SIN esperar
    if (docs.length > maxDocsToProcess && mounted) {
      // Procesar el resto en background sin bloquear
      Future.microtask(() async {
        final remainingPosts = <PostModel>[];
        for (int i = maxDocsToProcess; i < docs.length; i++) {
          // Pausa cada 5 documentos en background
          if ((i - maxDocsToProcess) % 5 == 0 && i > maxDocsToProcess) {
            await Future.delayed(const Duration(milliseconds: 30));
          }
          
          try {
            final post = PostModel.fromFirestore(docs[i]);
            if (post.id.isNotEmpty && post.titulo.isNotEmpty) {
              remainingPosts.add(post);
            }
          } catch (e) {
            continue;
          }
        }
        
        // Actualizar cache cuando termine (solo si mounted)
        if (mounted && remainingPosts.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              allPosts.addAll(remainingPosts);
              _cachedAllPosts = allPosts;
            }
          });
        }
      });
    }
    
    return allPosts;
  }


  // Filtrar posts de forma rápida (sin pausas, ya son datos en memoria)
  List<PostModel> _filterPostsQuickly(List<PostModel> allPosts) {
    // Pre-calcular valores
    final categoriaFilter = _selectedCategoria != 'Todos' ? _selectedCategoria.toLowerCase().trim() : null;
    final objetivoFilter = _selectedObjetivo != 'Todos' ? _selectedObjetivo.toLowerCase().trim() : null;
    final searchTermLower = _searchTerm.toLowerCase().trim();

    // Si no hay filtros ni búsqueda, retornar todos
    if (categoriaFilter == null && objetivoFilter == null && searchTermLower.isEmpty) {
      return allPosts;
    }

    return allPosts.where((post) {
      // Filtrar por término de búsqueda (título o descripción)
      if (searchTermLower.isNotEmpty) {
        try {
          final tituloMatch = post.titulo.toLowerCase().contains(searchTermLower);
          final descripcionMatch = post.descripcion.toLowerCase().contains(searchTermLower);
          if (!tituloMatch && !descripcionMatch) {
            return false;
          }
        } catch (e) {
          return false;
        }
      }
      
      // Filtrar por categoría
      if (categoriaFilter != null) {
        try {
          if (post.categoria.isEmpty) return false;
          final postCat = post.categoria.toLowerCase().trim();
          if (postCat != categoriaFilter &&
              postCat != '${categoriaFilter}s' &&
              '${postCat}s' != categoriaFilter &&
              post.categoria != _selectedCategoria) {
            return false;
          }
        } catch (e) {
          return false;
        }
      }
      
      // Filtrar por objetivo
      if (objetivoFilter != null) {
        try {
          if (post.objetivo.isEmpty) return false;
          final postObj = post.objetivo.toLowerCase().trim();
          if (postObj != objetivoFilter && post.objetivo != _selectedObjetivo) {
            return false;
          }
    } catch (e) {
          return false;
    }
      }
      
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF2C2C2C),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2C2C2C),
        title: const Row(
          children: [
            Text(
              'GYMFIRE',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(width: 8),
            Text(
              '🔥',
              style: TextStyle(fontSize: 20),
            ),
          ],
        ),
        // Botón de búsqueda eliminado - la búsqueda está integrada en HomeScreen
        actions: const [],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF3C3C3C),
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                controller: _searchController,
                decoration: const InputDecoration(
                  hintText: 'Buscar por título o descripción...',
                  hintStyle: TextStyle(color: Colors.white70),
                  prefixIcon: Icon(Icons.search, color: Colors.white70),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                style: const TextStyle(color: Colors.white),
                onChanged: (value) {
                  // Actualizar término de búsqueda y limpiar cache
                  if (mounted) {
                    setState(() {
                      _searchTerm = value;
                      _filteredCache.clear(); // Limpiar cache al buscar
                    });
                  }
                },
              ),
            ),
          ),

          // Category filters
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const ClampingScrollPhysics(),
              child: Row(
                children: List.generate(_categorias.length, (index) {
                  final categoria = _categorias[index];
                  final isSelected = categoria == _selectedCategoria;
                  return Padding(
                    key: ValueKey('cat_$categoria'),
                    padding: const EdgeInsets.only(right: 8.0),
                    child: FilterChip(
                      label: Text(
                        categoria,
                        style: TextStyle(
                          color: isSelected ? Colors.white : Colors.white70,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      selected: isSelected,
                      onSelected: (selected) {
                               if (!mounted || !selected || _selectedCategoria == categoria) return;
                               // Limpiar cache al cambiar filtro
                               _filteredCache.clear();
                               if (mounted) {
                          setState(() {
                            _selectedCategoria = categoria;
                          });
                        }
                      },
                      backgroundColor: const Color(0xFF3C3C3C),
                      selectedColor: const Color(0xFFFF3B30),
                      checkmarkColor: Colors.white,
                    ),
                  );
                }),
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Objective filters
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const ClampingScrollPhysics(),
              child: Row(
                children: List.generate(_objetivos.length, (index) {
                  final objetivo = _objetivos[index];
                  final isSelected = objetivo == _selectedObjetivo;
                  return Padding(
                    key: ValueKey('obj_$objetivo'),
                    padding: const EdgeInsets.only(right: 8.0),
                    child: FilterChip(
                      label: Text(
                        objetivo,
                        style: TextStyle(
                          color: isSelected ? Colors.white : Colors.white70,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      selected: isSelected,
                      onSelected: (selected) {
                               if (!mounted || !selected || _selectedObjetivo == objetivo) return;
                               // Limpiar cache al cambiar filtro
                               _filteredCache.clear();
                               if (mounted) {
                          setState(() {
                            _selectedObjetivo = objetivo;
                          });
                        }
                      },
                      backgroundColor: const Color(0xFF3C3C3C),
                      selectedColor: const Color(0xFFFF3B30),
                      checkmarkColor: Colors.white,
                    ),
                  );
                }),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Título dinámico
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _getDynamicTitle(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          // Posts list
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              key: ValueKey(_streamKey),
              stream: _postsStream,
              builder: (context, snapshot) {
                // Evitar procesar si estamos en medio de un scroll u otra operación
                if (!mounted) {
                  return const SizedBox.shrink();
                }
                
                // NO procesar NADA hasta que estemos listos (después de 1 segundo)
                if (!_readyToProcess) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFFFF3B30),
                    ),
                  );
                }
                
                // Si está esperando, mostrar loading PERO no procesar aún
                if (snapshot.connectionState == ConnectionState.waiting) {
                  // Retornar un widget simple mientras se carga
                  return const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFFFF3B30),
                    ),
                  );
                }
                
                // Si no hay datos aún, mostrar loading
                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFFFF3B30),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Color(0xFFFF3B30),
                          size: 64,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Error al cargar publicaciones',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          child: Text(
                            snapshot.error?.toString() ?? 'Error desconocido',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                          textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () {
                            if (mounted) {
                            setState(() {
                              // Forzar rebuild
                            });
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFF3B30),
                          ),
                          child: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(
                    child: Text(
                      'No hay datos disponibles',
                      style: TextStyle(color: Colors.white70),
                    ),
                  );
                }

                try {
                  if (snapshot.data!.docs.isEmpty) {
                    return const Center(
                      child: Text(
                        'No hay publicaciones disponibles',
                        style: TextStyle(color: Colors.white70),
                      ),
                    );
                  }

                  // Limpiar cache cuando cambia el número de documentos o los IDs (se eliminó o agregó un post)
                  final currentDocsIds = snapshot.data!.docs.map((d) => d.id).toList()..sort();
                  final currentDocsKey = '${currentDocsIds.length}_${currentDocsIds.join(',')}';
                  
                  // Si cambió el número de documentos o los IDs, limpiar cache
                  if (_lastCacheKey != currentDocsKey) {
                    _filteredCache.clear();
                    _cachedAllPosts = null;
                    _lastCacheKey = currentDocsKey;
                  }
                  
                  // Procesar posts de forma asíncrona para no bloquear el hilo principal
                  // NO procesar inmediatamente - esperar a que el frame se renderice
                  // Usar un delay adicional MUY largo para asegurar que el frame está renderizado
                  return FutureBuilder<List<PostModel>>(
                    key: ValueKey('${_selectedCategoria}_${_selectedObjetivo}_${_searchTerm}_${snapshot.data!.docs.length}_${snapshot.data!.docs.map((d) => d.id).join(',')}'),
                    future: Future.delayed(
                      const Duration(milliseconds: 200),
                      () => _processAndFilterPosts(snapshot.data!),
                    ),
                    builder: (context, postsSnapshot) {
                      if (postsSnapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFFFF3B30),
                          ),
                        );
                      }

                      if (postsSnapshot.hasError) {
                        return Center(
                          child: Text(
                            'Error: ${postsSnapshot.error}',
                            style: const TextStyle(color: Colors.white70),
                          ),
                        );
                      }

                      if (!postsSnapshot.hasData || postsSnapshot.data!.isEmpty) {
                  return const Center(
                    child: Text(
                      'No hay publicaciones disponibles',
                      style: TextStyle(color: Colors.white70),
                    ),
                  );
                }

                      final posts = postsSnapshot.data!;

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: posts.length,
                  itemBuilder: (context, index) {
                          if (index >= posts.length) {
                            return const SizedBox.shrink();
                          }
                          try {
                    return PostCard(
                      post: posts[index],
                      onTap: () {
                                if (!mounted) return;
                                try {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => PostDetailScreen(postId: posts[index].id),
                                    ),
                                  );
                                } catch (e) {
                                  // Manejar error de navegación
                                }
                              },
                            );
                          } catch (e) {
                            return const SizedBox.shrink();
                          }
                      },
                    );
                  },
                );
                } catch (e) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Color(0xFFFF3B30),
                          size: 64,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Error al procesar datos',
                          style: TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  );
                }
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          // NO cambiar _currentIndex aquí - siempre mantener en 0 (Home)
          // porque HomeScreen es la pantalla principal
          
          try {
            switch (index) {
              case 0:
                // Home - already here, no hacer nada
                break;
              case 1:
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const MyPostsScreen(),
                  ),
                ).then((_) {
                  // Cuando se regresa, resetear el índice a 0 (Home)
                  if (mounted) {
                    setState(() {
                      _currentIndex = 0;
                    });
                  }
                }).catchError((e) {
                  // Manejar error de navegación
                  if (mounted) {
                    setState(() {
                      _currentIndex = 0;
                    });
                  }
                });
                break;
              case 2:
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ProfileScreen(),
                  ),
                ).then((_) {
                  // Cuando se regresa, resetear el índice a 0 (Home)
                  if (mounted) {
                    setState(() {
                      _currentIndex = 0;
                    });
                  }
                }).catchError((e) {
                  // Manejar error de navegación
                  if (mounted) {
                    setState(() {
                      _currentIndex = 0;
                    });
                  }
                });
                break;
            }
          } catch (e) {
            if (mounted) {
              setState(() {
                _currentIndex = 0;
              });
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error de navegación: ${e.toString()}'),
                backgroundColor: const Color(0xFFFF3B30),
              ),
            );
            }
          }
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: const Color(0xFF2C2C2C),
        selectedItemColor: const Color(0xFFFF3B30),
        unselectedItemColor: Colors.white70,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.article),
            label: 'Mis publicaciones',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          try {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const CreateEditPostScreen(),
            ),
            ).catchError((e) {
              // Manejar error de navegación
            });
          } catch (e) {
            // Manejar error
          }
        },
        backgroundColor: const Color(0xFFFF3B30),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
