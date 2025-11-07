import 'package:cloud_firestore/cloud_firestore.dart';

class PostModel {
  final String id;
  final String ownerId;
  final String titulo;
  final String descripcion;
  final String categoria;
  final String objetivo;
  final String imagenUrl;
  final String autor;
  final DateTime fecha;

  PostModel({
    required this.id,
    required this.ownerId,
    required this.titulo,
    required this.descripcion,
    required this.categoria,
    required this.objetivo,
    required this.imagenUrl,
    required this.autor,
    required this.fecha,
  });

  factory PostModel.fromFirestore(DocumentSnapshot doc) {
    try {
      final data = doc.data();
      if (data == null || data is! Map<String, dynamic>) {
        throw Exception('Document data is null or invalid');
      }
      
      // Manejar fecha de forma segura
      DateTime fecha;
      try {
        if (data['fecha'] is Timestamp) {
          fecha = (data['fecha'] as Timestamp).toDate();
        } else if (data['fecha'] is DateTime) {
          fecha = data['fecha'] as DateTime;
        } else {
          fecha = DateTime.now();
        }
      } catch (e) {
        fecha = DateTime.now();
      }
      
      return PostModel(
        id: doc.id,
        ownerId: data['ownerId']?.toString() ?? '',
        titulo: data['titulo']?.toString() ?? '',
        descripcion: data['descripcion']?.toString() ?? '',
        categoria: data['categoria']?.toString() ?? '',
        objetivo: data['objetivo']?.toString() ?? '',
        imagenUrl: data['imagenUrl']?.toString() ?? '',
        autor: data['autor']?.toString() ?? '',
        fecha: fecha,
      );
    } catch (e) {
      // Retornar un modelo por defecto si hay error
      return PostModel(
        id: doc.id,
        ownerId: '',
        titulo: 'Error al cargar',
        descripcion: '',
        categoria: '',
        objetivo: '',
        imagenUrl: '',
        autor: '',
        fecha: DateTime.now(),
      );
    }
  }

  Map<String, dynamic> toFirestore() {
    return {
      'ownerId': ownerId,
      'titulo': titulo,
      'descripcion': descripcion,
      'categoria': categoria,
      'objetivo': objetivo,
      'imagenUrl': imagenUrl,
      'autor': autor,
      'fecha': Timestamp.fromDate(fecha),
    };
  }

  PostModel copyWith({
    String? titulo,
    String? descripcion,
    String? categoria,
    String? objetivo,
    String? imagenUrl,
  }) {
    return PostModel(
      id: id,
      ownerId: ownerId,
      titulo: titulo ?? this.titulo,
      descripcion: descripcion ?? this.descripcion,
      categoria: categoria ?? this.categoria,
      objetivo: objetivo ?? this.objetivo,
      imagenUrl: imagenUrl ?? this.imagenUrl,
      autor: autor,
      fecha: fecha,
    );
  }
}
