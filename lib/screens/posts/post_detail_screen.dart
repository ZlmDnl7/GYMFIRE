import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/post_provider.dart';
import '../../providers/comment_provider.dart';
import '../../services/firebase_service.dart';
import '../../models/post_model.dart';
import '../../models/comment_model.dart';
import '../../widgets/comment_item.dart';
import 'create_edit_post_screen.dart';
import 'my_posts_screen.dart';

class PostDetailScreen extends StatefulWidget {
  final String postId;

  const PostDetailScreen({super.key, required this.postId});

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final TextEditingController _commentController = TextEditingController();

  bool _isValidRemoteUrl(String url) {
    if (url.isEmpty) return false;
    final lower = url.toLowerCase();
    return lower.startsWith('http://') || lower.startsWith('https://');
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _addComment() async {
    if (_commentController.text.trim().isEmpty) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final commentProvider = Provider.of<CommentProvider>(context, listen: false);

    if (authProvider.user == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Usuario no autenticado'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    final success = await commentProvider.addComment(
      postId: widget.postId,
      userId: authProvider.user!.uid,
      userName: authProvider.userModel?.displayName ?? 'Usuario',
      photoUrl: authProvider.userModel?.photoUrl ?? '',
      texto: _commentController.text.trim(),
    );

    if (!mounted) return;
    if (success) {
      _commentController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Comentario agregado'),
          backgroundColor: Color(0xFFFF3B30),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(commentProvider.errorMessage ?? 'Error al agregar comentario'),
          backgroundColor: Colors.red,
        ),
      );
    }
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
          'Detalle de la Publicación',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: FutureBuilder(
        future: FirebaseService.getPost(widget.postId).timeout(
          const Duration(seconds: 15),
          onTimeout: () {
            throw Exception('Tiempo de espera agotado. Verifica tu conexión.');
          },
        ),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: Color(0xFFFF3B30),
              ),
            );
          }

          if (snapshot.hasError || !snapshot.hasData) {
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
                    'Error al cargar la publicación',
                    style: TextStyle(color: Colors.white, fontSize: 18),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    snapshot.error?.toString() ?? 'Error desconocido',
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        // Forzar rebuild
                      });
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

          final post = PostModel.fromFirestore(snapshot.data!);
          final authProvider = Provider.of<AuthProvider>(context);
          
          if (authProvider.user == null) {
            return const Center(
              child: Text(
                'Usuario no autenticado',
                style: TextStyle(color: Colors.white),
              ),
            );
          }

          return Column(
            children: [
              // Post content
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Image
                      if (_isValidRemoteUrl(post.imagenUrl))
                        ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxHeight: 400,
                            minHeight: 200,
                          ),
                          child: Image.network(
                            post.imagenUrl,
                            width: double.infinity,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                height: 250,
                                color: const Color(0xFF3C3C3C),
                                child: const Icon(
                                  Icons.image,
                                  color: Colors.white70,
                                  size: 50,
                                ),
                              );
                            },
                          ),
                        ),

                      // Post details
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Title
                            Text(
                              post.titulo,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),

                            // Category and objective
                            Text(
                              'Categoria: ${post.categoria} | Objetivo: ${post.objetivo}',
                              style: const TextStyle(
                                color: Color(0xFFFF3B30),
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Description
                            Text(
                              post.descripcion,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 16,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Author and date
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 16,
                                  backgroundColor: const Color(0xFF3C3C3C),
                                  child: Text(
                                    post.autor.isNotEmpty ? post.autor[0].toUpperCase() : 'U',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Por: ${post.autor}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      _formatDate(post.fecha),
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Action buttons (if user is the owner)
                            if (authProvider.user != null && post.ownerId == authProvider.user!.uid)
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => CreateEditPostScreen(
                                              post: post,
                                            ),
                                          ),
                                        ).then((_) {
                                          // Recargar el post después de editar
                                          if (mounted) {
                                            setState(() {});
                                          }
                                        });
                                      },
                                      icon: const Icon(Icons.edit, size: 16),
                                      label: const Text('Editar'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.white,
                                        side: const BorderSide(color: Colors.white70),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: () {
                                        _showDeleteDialog(context, post);
                                      },
                                      icon: const Icon(Icons.delete, size: 16),
                                      label: const Text('Eliminar'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFFFF3B30),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            const SizedBox(height: 24),

                            // Comments section
                            const Text(
                              'Comentarios',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Comments list
                            StreamBuilder(
                              stream: FirebaseService.getCommentsStream(widget.postId),
                              builder: (context, snapshot) {
                                if (snapshot.connectionState == ConnectionState.waiting) {
                                  return const Center(
                                    child: CircularProgressIndicator(
                                      color: Color(0xFFFF3B30),
                                      strokeWidth: 2,
                                    ),
                                  );
                                }

                                if (snapshot.hasError) {
                                  return Column(
                                    children: [
                                      const Icon(
                                        Icons.error_outline,
                                        color: Color(0xFFFF3B30),
                                        size: 32,
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Error al cargar comentarios: ${snapshot.error}',
                                        style: const TextStyle(color: Colors.white70),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  );
                                }

                                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                                  return const Text(
                                    'No hay comentarios aún',
                                    style: TextStyle(color: Colors.white70),
                                  );
                                }

                                final comments = snapshot.data!.docs
                                    .map((doc) => CommentModel.fromFirestore(doc))
                                    .toList();

                                return ListView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: comments.length,
                                  itemBuilder: (context, index) {
                                    return CommentItem(comment: comments[index]);
                                  },
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Comment input
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Color(0xFF3C3C3C),
                  border: Border(
                    top: BorderSide(color: Colors.white24),
                  ),
                ),
                child: Row(
                  children: [
                    ClipOval(
                      child: Container(
                        width: 32,
                        height: 32,
                        color: const Color(0xFF2C2C2C),
                        child: _isValidRemoteUrl(authProvider.userModel?.photoUrl ?? '')
                            ? Image.network(
                                authProvider.userModel!.photoUrl,
                                width: 32,
                                height: 32,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Center(
                                    child: Text(
                                      authProvider.userModel?.displayName.isNotEmpty == true
                                          ? authProvider.userModel!.displayName[0].toUpperCase()
                                          : 'U',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  );
                                },
                              )
                            : Center(
                                child: Text(
                                  authProvider.userModel?.displayName.isNotEmpty == true
                                      ? authProvider.userModel!.displayName[0].toUpperCase()
                                      : 'U',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _commentController,
                        decoration: const InputDecoration(
                          hintText: 'Escribe un comentario...',
                          hintStyle: TextStyle(color: Colors.white70),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        style: const TextStyle(color: Colors.white),
                        maxLines: null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Consumer<CommentProvider>(
                      builder: (context, commentProvider, child) {
                        return IconButton(
                          onPressed: commentProvider.isLoading ? null : _addComment,
                          icon: commentProvider.isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    color: Color(0xFFFF3B30),
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  Icons.send,
                                  color: Color(0xFFFF3B30),
                                ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, PostModel post) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF3C3C3C),
        title: const Text(
          'Eliminar publicación',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          '¿Estás seguro de que quieres eliminar esta publicación? Esta acción no se puede deshacer.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancelar',
              style: TextStyle(color: Colors.white70),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              if (!mounted) return;
              Navigator.pop(context); // Cerrar el diálogo
              
              final postProvider = Provider.of<PostProvider>(context, listen: false);
              final success = await postProvider.deletePost(post.id);
              
              if (!mounted) return;
              if (success) {
                // Navegar directamente a Mis publicaciones
                // Cerrar PostDetailScreen y todas las pantallas intermedias, luego ir a Mis publicaciones
                if (mounted) {
                  // Cerrar hasta llegar a Home (primera ruta) y luego navegar a Mis publicaciones
                  Navigator.popUntil(context, (route) => route.isFirst);
                  
                  // Esperar un momento para que el pop se complete, luego navegar
                  Future.delayed(const Duration(milliseconds: 100), () {
                    if (context.mounted) {
                      // Navegar a Mis publicaciones desde Home
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const MyPostsScreen(),
                        ),
                      );
                      
                      // Mostrar mensaje después de navegar
                      Future.delayed(const Duration(milliseconds: 300), () {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Publicación eliminada'),
                              backgroundColor: Color(0xFFFF3B30),
                            ),
                          );
                        }
                      });
                    }
                  });
                }
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(postProvider.errorMessage ?? 'Error al eliminar'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF3B30),
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 0) {
      return '${difference.inDays} días';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} horas';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} min';
    } else {
      return 'Ahora';
    }
  }
}
