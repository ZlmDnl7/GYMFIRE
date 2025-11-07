import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';

class FirebaseService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseStorage _storage = FirebaseStorage.instance;

  // Auth methods
  static User? get currentUser => _auth.currentUser;

  static Stream<User?> get authStateChanges => _auth.authStateChanges();

  static Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    return await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  static Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    return await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  static Future<void> signOut() async {
    await _auth.signOut();
  }

  static Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  // User methods
  static Future<void> createUserDocument({
    required String uid,
    required String displayName,
    required String email,
    String photoUrl = '',
    String bio = '',
    String objetivo = 'Mantener',
    String nivel = 'Principiante',
  }) async {
    await _firestore.collection('users').doc(uid).set({
      'displayName': displayName,
      'email': email,
      'photoUrl': photoUrl,
      'bio': bio,
      'objetivo': objetivo,
      'nivel': nivel,
      'createdAt': Timestamp.now(),
    });
  }


  static Future<DocumentSnapshot> getUserDocument(String uid) async {
    return await _firestore.collection('users').doc(uid).get();
  }

  static Future<void> updateUserDocument({
    required String uid,
    required Map<String, dynamic> data,
  }) async {
    await _firestore.collection('users').doc(uid).update(data);
  }

  // Posts methods
  static Stream<QuerySnapshot> getPostsStream() {
    try {
      return _firestore
          .collection('posts')
          .orderBy('fecha', descending: true)
          .snapshots();
    } catch (e) {
      return Stream<QuerySnapshot>.error(e);
    }
  }

  static Stream<QuerySnapshot> getUserPosts(String ownerId) {
    try {
      return _firestore
          .collection('posts')
          .where('ownerId', isEqualTo: ownerId)
          .snapshots();
    } catch (e) {
      return Stream<QuerySnapshot>.error(e);
    }
  }

  static Future<DocumentSnapshot> getPost(String postId) async {
    return await _firestore.collection('posts').doc(postId).get();
  }

  static Future<void> createPost({
    required String ownerId,
    required String titulo,
    required String descripcion,
    required String categoria,
    required String objetivo,
    required String imagenUrl,
    required String autor,
  }) async {
    await _firestore.collection('posts').add({
      'ownerId': ownerId,
      'titulo': titulo,
      'descripcion': descripcion,
      'categoria': categoria,
      'objetivo': objetivo,
      'imagenUrl': imagenUrl,
      'autor': autor,
      'fecha': Timestamp.now(),
    });
  }

  static Future<void> updatePost({
    required String postId,
    required Map<String, dynamic> data,
  }) async {
    await _firestore.collection('posts').doc(postId).update(data);
  }

  static Future<void> deletePost(String postId) async {
    await _firestore.collection('posts').doc(postId).delete();
  }

  // Comments methods
  static Stream<QuerySnapshot> getCommentsStream(String postId) {
    try {
      return _firestore
          .collection('posts')
          .doc(postId)
          .collection('comments')
          .orderBy('timestamp', descending: true)
          .snapshots();
    } catch (e) {
      return Stream<QuerySnapshot>.error(e);
    }
  }

  static Future<void> addComment({
    required String postId,
    required String userId,
    required String userName,
    required String photoUrl,
    required String texto,
  }) async {
    await _firestore
        .collection('posts')
        .doc(postId)
        .collection('comments')
        .add({
      'userId': userId,
      'userName': userName,
      'photoUrl': photoUrl,
      'texto': texto,
      'timestamp': Timestamp.now(),
    });
  }

  // Search methods
  static Stream<QuerySnapshot> searchPosts({
    String? searchTerm,
    String? categoria,
    String? objetivo,
  }) {
    try {
      // Estrategia ultra-simplificada: solo obtener todos los posts
      // y filtrar completamente en memoria para evitar cualquier error de índice
      Query query = _firestore.collection('posts');
      
      // Solo ordenar por fecha, sin filtros de Firestore
      return query.orderBy('fecha', descending: true).snapshots();
    } catch (e) {
      // Si hay error, retornar stream vacío
      return const Stream.empty();
    }
  }

  // Storage methods
  static Future<String> uploadImage({
    required File imageFile,
    required String path,
  }) async {
    try {
      final ref = _storage.ref().child(path);
      final uploadTask = ref.putFile(imageFile);
      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      throw Exception('Error uploading image: $e');
    }
  }

  static Future<void> deleteImage(String imageUrl, {String? expectedUid}) async {
    try {
      // Si se proporciona un UID esperado, verificar que la URL pertenece a ese usuario
      if (expectedUid != null) {
        final expectedPath = 'profile_$expectedUid';
        // Verificar que la URL contiene el path esperado del usuario
        if (!imageUrl.contains(expectedPath)) {
          throw Exception('La imagen no pertenece al usuario especificado. No se eliminará por seguridad.');
        }
      }
      
      // Validar que la URL es válida antes de intentar eliminarla
      if (imageUrl.isEmpty || (!imageUrl.startsWith('http://') && !imageUrl.startsWith('https://'))) {
        throw Exception('URL de imagen inválida');
      }
      
      final ref = _storage.refFromURL(imageUrl);
      await ref.delete();
    } catch (e) {
      // Si el error es que la imagen no existe o no pertenece al usuario, solo loguearlo
      if (e.toString().contains('No se eliminará por seguridad') || 
          e.toString().contains('object-not-found')) {
        print('Advertencia al eliminar imagen: $e');
        return; // No lanzar error en estos casos
      }
      throw Exception('Error deleting image: $e');
    }
  }
}
