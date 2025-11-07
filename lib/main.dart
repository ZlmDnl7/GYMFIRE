import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/post_provider.dart';
import 'providers/comment_provider.dart';
import 'providers/profile_provider.dart';
import 'providers/search_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Inicializar Firebase de forma completamente asíncrona para NO bloquear
  // NO esperar - dejar que se inicialice en background
  // Iniciar en un microtask para no bloquear
  Future.microtask(() async {
    try {
      await Firebase.initializeApp();
    } catch (e) {
      // Si hay error, continuar de todas formas - Firebase se inicializará cuando sea necesario
    }
  });
  
  // Iniciar la app inmediatamente sin esperar Firebase
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => PostProvider()),
        ChangeNotifierProvider(create: (_) => CommentProvider()),
        ChangeNotifierProvider(create: (_) => ProfileProvider()),
        ChangeNotifierProvider(create: (_) => SearchProvider()),
      ],
      child: MaterialApp(
        title: 'GYMFIRE',
        theme: AppTheme.lightTheme,
        home: const AuthWrapper(),
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    // Usar Consumer para escuchar cambios de usuario correctamente
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        // Mostrar loading solo si está cargando
        if (authProvider.isLoading) {
          return const Scaffold(
            backgroundColor: Color(0xFF2C2C2C),
            body: Center(
              child: CircularProgressIndicator(
                color: Color(0xFFFF3B30),
              ),
            ),
          );
        }
        
        // Si hay usuario, ir a Home
        if (authProvider.user != null) {
          return const HomeScreen();
        }
        
        // Si no hay usuario, ir a Login
        return const LoginScreen();
      },
    );
  }
}
