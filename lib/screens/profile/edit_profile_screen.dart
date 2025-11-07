import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../../providers/auth_provider.dart';
import '../../providers/profile_provider.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _bioController = TextEditingController();
  
  String _selectedObjetivo = 'Mantener';
  String _selectedNivel = 'Principiante';
  File? _selectedImage;
  bool _controllersDisposed = false;

  final List<String> _objetivos = [
    'Perder peso',
    'Ganar masa',
    'Tonificar',
    'Mantener',
  ];

  final List<String> _niveles = [
    'Principiante',
    'Intermedio',
    'Avanzado',
  ];

  @override
  void initState() {
    super.initState();
    // Inicializar datos de forma segura después del primer frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _initializeData();
      }
    });
  }

  void _initializeData() {
    if (_controllersDisposed || !mounted) return;
    
    try {
      // Obtener authProvider de forma segura
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userModel = authProvider.userModel;
      
      if (userModel != null && mounted && !_controllersDisposed) {
        try {
          // Inicializar controladores de forma segura
          _nameController.text = userModel.displayName.isNotEmpty 
              ? userModel.displayName 
              : '';
          _bioController.text = userModel.bio.isNotEmpty 
              ? userModel.bio 
              : '';
        } catch (e) {
          // Si los controllers fueron disposed, ignorar
        }
        
        // Inicializar valores de selección
        if (mounted) {
          try {
            setState(() {
              _selectedObjetivo = _objetivos.contains(userModel.objetivo) 
                  ? userModel.objetivo 
                  : _objetivos.first;
              _selectedNivel = _niveles.contains(userModel.nivel) 
                  ? userModel.nivel 
                  : _niveles.first;
            });
          } catch (e) {
            // Ignorar errores de setState
          }
        }
      }
    } catch (e) {
      // Si hay cualquier error, usar valores por defecto
      if (mounted) {
        try {
          setState(() {
            _selectedObjetivo = _objetivos.first;
            _selectedNivel = _niveles.first;
          });
        } catch (e2) {
          // Ignorar errores
        }
      }
    }
  }

  @override
  void dispose() {
    _controllersDisposed = true;
    try {
      _nameController.dispose();
    } catch (e) {
      // Manejar error silenciosamente
    }
    try {
      _bioController.dispose();
    } catch (e) {
      // Manejar error silenciosamente
    }
    super.dispose();
  }

  Widget _buildCurrentUserPhoto() {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userModel = authProvider.userModel;
      
      if (userModel != null && userModel.photoUrl.isNotEmpty) {
        final lower = userModel.photoUrl.toLowerCase();
        if (lower.startsWith('http://') || lower.startsWith('https://')) {
          return Image.network(
            userModel.photoUrl,
            width: 120,
            height: 120,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return _buildInitialsAvatar();
            },
          );
        }
      }
      
      return _buildInitialsAvatar();
    } catch (e) {
      return _buildInitialsAvatar();
    }
  }

  Widget _buildInitialsAvatar() {
    try {
      // Usar listen: false para evitar rebuilds
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      String firstLetter = 'U'; // Default
      
      final userModel = authProvider.userModel;
      if (userModel != null) {
        final name = userModel.displayName;
        if (name.isNotEmpty) {
          // Obtener solo la primera letra del nombre completo
          firstLetter = name.trim()[0].toUpperCase();
        }
      }
      
      return Center(
        child: Text(
          firstLetter,
          style: const TextStyle(
            fontSize: 48,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      );
    } catch (e) {
      // Si hay error, mostrar U por defecto
      return const Center(
        child: Text(
          'U',
          style: TextStyle(
            fontSize: 48,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      );
    }
  }

  Future<void> _pickImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(source: ImageSource.gallery);
      
      if (image != null && mounted) {
        setState(() {
          _selectedImage = File(image.path);
        });
      }
    } catch (e) {
      // Manejar error silenciosamente
    }
  }

  Future<void> _saveProfile() async {
    try {
      if (!_formKey.currentState!.validate()) return;

      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final profileProvider = Provider.of<ProfileProvider>(context, listen: false);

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

      // Obtener valores de forma segura
      String displayName = _nameController.text.trim();
      String bio = _bioController.text.trim();

      // Validar que el nombre no esté vacío
      if (displayName.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('El nombre es requerido'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      final success = await profileProvider.updateProfile(
        uid: authProvider.user!.uid,
        displayName: displayName,
        bio: bio,
        objetivo: _selectedObjetivo,
        nivel: _selectedNivel,
        imageFile: _selectedImage,
        authProvider: authProvider,
      );

      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Perfil actualizado exitosamente'),
              backgroundColor: Color(0xFFFF3B30),
            ),
          );
          Navigator.pop(context, true); // Retornar true para indicar éxito
        } else {
          String errorMsg = profileProvider.errorMessage ?? 'Error al actualizar perfil';
          // Mensajes más amigables para el usuario
          if (errorMsg.contains('conexión') || errorMsg.contains('Internet') || 
              errorMsg.contains('timeout') || errorMsg.contains('Firebase')) {
            errorMsg = 'Sin conexión a Internet. Verifica tu conexión y vuelve a intentar.';
          }
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMsg),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 5),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        String errorMsg = 'Error inesperado: ${e.toString()}';
        if (e.toString().contains('timeout') || e.toString().contains('Internet') ||
            e.toString().contains('conexión') || e.toString().contains('UNAVAILABLE')) {
          errorMsg = 'Sin conexión a Internet. Verifica tu conexión y vuelve a intentar.';
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMsg),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // No usar Consumer aquí para evitar rebuilds innecesarios
    // Obtener el provider una sola vez cuando sea necesario
    return Scaffold(
          backgroundColor: const Color(0xFF2C2C2C),
          appBar: AppBar(
            backgroundColor: const Color(0xFF2C2C2C),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            title: const Text(
              'Editar perfil',
              style: TextStyle(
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
              // Profile image
              Center(
                child: Stack(
                  children: [
                    ClipOval(
                      child: Container(
                        width: 120,
                        height: 120,
                        color: const Color(0xFF3C3C3C),
                        child: _selectedImage != null
                            ? Image.file(
                                _selectedImage!,
                                width: 120,
                                height: 120,
                                fit: BoxFit.cover,
                              )
                            : _buildCurrentUserPhoto(),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: CircleAvatar(
                        radius: 20,
                        backgroundColor: const Color(0xFFFF3B30),
                        child: IconButton(
                          onPressed: _pickImage,
                          icon: const Icon(
                            Icons.camera_alt,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Name field
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nombre completo',
                  hintText: 'Tu nombre completo',
                ),
                style: const TextStyle(color: Colors.white),
                textInputAction: TextInputAction.next,
                keyboardType: TextInputType.name,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Ingresa tu nombre';
                  }
                  if (value.length < 2) {
                    return 'El nombre debe tener al menos 2 caracteres';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Bio field
              TextFormField(
                controller: _bioController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Biografía',
                  hintText: 'Cuéntanos sobre ti...',
                  alignLabelWithHint: true,
                ),
                style: const TextStyle(color: Colors.white),
                // Eliminar onChanged para evitar rebuilds innecesarios que causan problemas con el teclado
                // El controller ya maneja el texto automáticamente
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                validator: (value) {
                  // Validación opcional
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Objective dropdown
              DropdownButtonFormField<String>(
                value: _objetivos.contains(_selectedObjetivo) ? _selectedObjetivo : _objetivos.first,
                decoration: const InputDecoration(
                  labelText: 'Objetivo',
                ),
                style: const TextStyle(color: Colors.white),
                dropdownColor: const Color(0xFF3C3C3C),
                items: _objetivos.map((objetivo) {
                  return DropdownMenuItem(
                    value: objetivo,
                    child: Text(
                      objetivo,
                      style: const TextStyle(color: Colors.white),
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null && mounted) {
                    try {
                      setState(() {
                        _selectedObjetivo = value;
                      });
                    } catch (e) {
                      // Manejar error silenciosamente
                    }
                  }
                },
              ),
              const SizedBox(height: 16),

              // Level dropdown
              DropdownButtonFormField<String>(
                value: _niveles.contains(_selectedNivel) ? _selectedNivel : _niveles.first,
                decoration: const InputDecoration(
                  labelText: 'Nivel',
                ),
                style: const TextStyle(color: Colors.white),
                dropdownColor: const Color(0xFF3C3C3C),
                items: _niveles.map((nivel) {
                  return DropdownMenuItem(
                    value: nivel,
                    child: Text(
                      nivel,
                      style: const TextStyle(color: Colors.white),
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null && mounted) {
                    try {
                      setState(() {
                        _selectedNivel = value;
                      });
                    } catch (e) {
                      // Manejar error silenciosamente
                    }
                  }
                },
              ),
              const SizedBox(height: 32),

              // Save button
              Consumer<ProfileProvider>(
                builder: (context, profileProvider, child) {
                  return ElevatedButton(
                    onPressed: profileProvider.isLoading ? null : () {
                      try {
                        _saveProfile();
                      } catch (e) {
                        // Manejar error silenciosamente
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF3B30),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: profileProvider.isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text(
                            'GUARDAR CAMBIOS',
                            style: TextStyle(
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