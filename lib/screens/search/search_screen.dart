import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/search_provider.dart';
import '../../widgets/post_card.dart';
import '../posts/post_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF2C2C2C),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2C2C2C),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Buscar',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Search and filters
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Search bar
                TextField(
                  controller: _searchController,
                  decoration: const InputDecoration(
                    hintText: 'Buscar por título o palabra clave...',
                    hintStyle: TextStyle(color: Colors.white70),
                    prefixIcon: Icon(Icons.search, color: Colors.white70),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  style: const TextStyle(color: Colors.white),
                  onChanged: (value) {
                    Provider.of<SearchProvider>(context, listen: false)
                        .setSearchTerm(value);
                  },
                ),
                const SizedBox(height: 16),

                // Filters
                Row(
                  children: [
                    // Type filter
                    Expanded(
                      child: Consumer<SearchProvider>(
                        builder: (context, searchProvider, child) {
                          return DropdownButtonFormField<String>(
                            value: searchProvider.selectedCategoria,
                            decoration: const InputDecoration(
                              labelText: 'Tipo',
                              contentPadding: EdgeInsets.symmetric(horizontal: 12),
                            ),
                            style: const TextStyle(color: Colors.white),
                            dropdownColor: const Color(0xFF3C3C3C),
                            items: const [
                              DropdownMenuItem(value: 'Todo', child: Text('Todo')),
                              DropdownMenuItem(value: 'Rutina', child: Text('Rutina')),
                              DropdownMenuItem(value: 'Ejercicio', child: Text('Ejercicio')),
                              DropdownMenuItem(value: 'Producto', child: Text('Producto')),
                              DropdownMenuItem(value: 'Consejo', child: Text('Consejo')),
                            ],
                            onChanged: (value) {
                              searchProvider.setSelectedCategoria(value!);
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 16),

                    // Objective filter
                    Expanded(
                      child: Consumer<SearchProvider>(
                        builder: (context, searchProvider, child) {
                          return DropdownButtonFormField<String>(
                            value: searchProvider.selectedObjetivo,
                            decoration: const InputDecoration(
                              labelText: 'Objetivo',
                              contentPadding: EdgeInsets.symmetric(horizontal: 12),
                            ),
                            style: const TextStyle(color: Colors.white),
                            dropdownColor: const Color(0xFF3C3C3C),
                            items: const [
                              DropdownMenuItem(value: 'Todos', child: Text('Todos')),
                              DropdownMenuItem(value: 'Perder peso', child: Text('Perder peso')),
                              DropdownMenuItem(value: 'Ganar masa', child: Text('Ganar masa')),
                              DropdownMenuItem(value: 'Tonificar', child: Text('Tonificar')),
                              DropdownMenuItem(value: 'Mantener', child: Text('Mantener')),
                            ],
                            onChanged: (value) {
                              searchProvider.setSelectedObjetivo(value!);
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Search button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Provider.of<SearchProvider>(context, listen: false).searchPosts();
                    },
                    icon: const Icon(Icons.search),
                    label: const Text('Buscar'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF3B30),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Results
          Expanded(
            child: Consumer<SearchProvider>(
              builder: (context, searchProvider, child) {
                if (searchProvider.isLoading) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFFFF3B30),
                    ),
                  );
                }

                // Mostrar error si existe
                if (searchProvider.errorMessage != null) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 64,
                          color: Color(0xFFFF3B30),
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
                            searchProvider.errorMessage!,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: () {
                            searchProvider.clearError();
                            searchProvider.searchPosts();
                          },
                          icon: const Icon(Icons.refresh),
                          label: const Text('Reintentar'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFF3B30),
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                if (searchProvider.searchResults.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search_off,
                          size: 64,
                          color: Colors.white70,
                        ),
                        SizedBox(height: 16),
                        Text(
                          'No se encontraron resultados',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 18,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Intenta con otros términos de búsqueda',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: searchProvider.searchResults.length,
                  itemBuilder: (context, index) {
                    final post = searchProvider.searchResults[index];
                    return PostCard(
                      post: post,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => PostDetailScreen(postId: post.id),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
