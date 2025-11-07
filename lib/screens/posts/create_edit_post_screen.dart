import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../../providers/auth_provider.dart';
import '../../providers/post_provider.dart';
import '../../services/firebase_service.dart';
import '../../models/post_model.dart';

class CreateEditPostScreen extends StatefulWidget {
  final PostModel? post;

  const CreateEditPostScreen({super.key, this.post});

  @override
  State<CreateEditPostScreen> createState() => _CreateEditPostScreenState();
}

class _CreateEditPostScreenState extends State<CreateEditPostScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tituloController = TextEditingController();
  final _descripcionController = TextEditingController();

  late String _selectedCategoria;
  late String _selectedObjetivo;
  File? _selectedImage;
  String? _imageUrl;

  final List<String> _categorias = [
    'Rutinas',
    'Hábitos',
    'Productos',
  ];

  final List<String> _objetivos = [
    'Perder peso',
    'Ganar masa',
    'Tonificar',
    'Mantener',
  ];

  @override
  void initState() {
    super.initState();

    if (widget.post != null) {
      _tituloController.text = widget.post!.titulo;
      _descripcionController.text = widget.post!.descripcion;
      _selectedCategoria = _normalizeCategoria(widget.post!.categoria);
      _selectedObjetivo = _normalizeObjetivo(widget.post!.objetivo);
      _imageUrl = widget.post!.imagenUrl;
    } else {
      _selectedCategoria = _categorias.first;
      _selectedObjetivo = _objetivos.first;
    }
  }

  String _normalizeCategoria(String value) {
    final lower = value.toLowerCase();
    if (lower.contains('rutina')) {
      return 'Rutinas';
    }
    if (lower.contains('hab')) {
      return 'Hábitos';
    }
    if (lower.contains('product')) {
      return 'Productos';
    }
    // Si no coincide, devolver primera opción
    return _categorias.first;
  }

  String _normalizeObjetivo(String value) {
    final lower = value.toLowerCase();
    if (lower.contains('perder')) {
      return 'Perder peso';
    }
    if (lower.contains('ganar')) {
      return 'Ganar masa';
    }
    if (lower.contains('tonificar')) {
      return 'Tonificar';
    }
    if (lower.contains('mantener')) {
      return 'Mantener';
    }
    return _objetivos.first;
  }

  @override
  void dispose() {
    _tituloController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      setState(() {
        _selectedImage = File(image.path);
        _imageUrl = null;
      });
    }
  }

  Future<void> _savePost() async {
    if (!_formKey.currentState!.validate()) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final postProvider = Provider.of<PostProvider>(context, listen: false);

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

    try {
      String finalImageUrl = _imageUrl ?? '';

      // Upload image if selected
      if (_selectedImage != null) {
        try {
          final fileName = 'post_${DateTime.now().millisecondsSinceEpoch}.jpg';
          finalImageUrl = await FirebaseService.uploadImage(
            imageFile: _selectedImage!,
            path: 'post_images/$fileName',
          ).timeout(
            const Duration(seconds: 30),
            onTimeout: () {
              throw Exception('Tiempo de espera agotado al subir imagen.');
            },
          );
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error al subir imagen: ${e.toString()}'),
                backgroundColor: Colors.red,
              ),
            );
          }
          return;
        }
      }

      bool success;
      if (widget.post != null) {
        // Update existing post
        success = await postProvider.updatePost(
          postId: widget.post!.id,
          titulo: _tituloController.text.trim(),
          descripcion: _descripcionController.text.trim(),
          categoria: _selectedCategoria,
          objetivo: _selectedObjetivo,
          imagenUrl: finalImageUrl,
        );
      } else {
        // Create new post
        success = await postProvider.createPost(
          ownerId: authProvider.user!.uid,
          titulo: _tituloController.text.trim(),
          descripcion: _descripcionController.text.trim(),
          categoria: _selectedCategoria,
          objetivo: _selectedObjetivo,
          imagenUrl: finalImageUrl,
          autor: authProvider.userModel?.displayName ?? 'Usuario',
        );
      }

      if (success) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(widget.post != null ? 'Publicación actualizada' : 'Publicación creada'),
              backgroundColor: const Color(0xFFFF3B30),
            ),
          );
          Navigator.pop(context);
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(postProvider.errorMessage ?? 'Error al guardar'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF2C2C2C),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2C2C2C),
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.post != null ? 'Editar Publicación' : 'Crear Publicación',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Title field
              TextFormField(
                controller: _tituloController,
                decoration: const InputDecoration(
                  labelText: 'Título',
                  hintText: 'Ej: Mi rutina de pecho',
                ),
                style: const TextStyle(color: Colors.white),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Ingresa un título';
                  }
                  if (value.length < 3) {
                    return 'El título debe tener al menos 3 caracteres';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Description field
              TextFormField(
                controller: _descripcionController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Descripción',
                  hintText: 'Describe tu publicación...',
                  alignLabelWithHint: true,
                ),
                style: const TextStyle(color: Colors.white),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Ingresa una descripción';
                  }
                  if (value.length < 10) {
                    return 'La descripción debe tener al menos 10 caracteres';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Category dropdown
              DropdownButtonFormField<String>(
                value: _categorias.contains(_selectedCategoria)
                    ? _selectedCategoria
                    : _categorias.first,
                decoration: const InputDecoration(
                  labelText: 'Tipo',
                ),
                style: const TextStyle(color: Colors.white),
                dropdownColor: const Color(0xFF3C3C3C),
                items: _categorias.map((categoria) {
                  return DropdownMenuItem(
                    value: categoria,
                    child: Text(categoria),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedCategoria = value!;
                  });
                },
              ),
              const SizedBox(height: 16),

              // Objective dropdown
              DropdownButtonFormField<String>(
                value: _objetivos.contains(_selectedObjetivo)
                    ? _selectedObjetivo
                    : _objetivos.first,
                decoration: const InputDecoration(
                  labelText: 'Objetivo',
                ),
                style: const TextStyle(color: Colors.white),
                dropdownColor: const Color(0xFF3C3C3C),
                items: _objetivos.map((objetivo) {
                  return DropdownMenuItem(
                    value: objetivo,
                    child: Text(objetivo),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedObjetivo = value!;
                  });
                },
              ),
              const SizedBox(height: 16),

              // Image selection
              Container(
                height: 200,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Colors.white70,
                    style: BorderStyle.solid,
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: InkWell(
                  onTap: _pickImage,
                  borderRadius: BorderRadius.circular(12),
                  child: _selectedImage != null || _imageUrl != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image(
                            image: _selectedImage != null
                                ? FileImage(_selectedImage!)
                                : NetworkImage(_imageUrl!) as ImageProvider,
                            width: double.infinity,
                            height: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return const Center(
                                child: Icon(
                                  Icons.image,
                                  color: Colors.white70,
                                  size: 50,
                                ),
                              );
                            },
                          ),
                        )
                      : const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_photo_alternate,
                                color: Colors.white70,
                                size: 50,
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Seleccionar imagen',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 32),

              // Save button
              Consumer<PostProvider>(
                builder: (context, postProvider, child) {
                  return ElevatedButton(
                    onPressed: postProvider.isLoading ? null : _savePost,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF3B30),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: postProvider.isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text(
                            widget.post != null
                                ? 'ACTUALIZAR PUBLICACIÓN'
                                : 'SUBIR PUBLICACIÓN',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
