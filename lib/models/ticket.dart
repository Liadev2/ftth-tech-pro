import 'dart:convert';
import 'package:hive/hive.dart';

part 'ticket.g.dart';

@HiveType(typeId: 0)
class Ticket extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String tipo;

  @HiveField(2)
  final String direccion;

  @HiveField(3)
  final String cliente;

  @HiveField(4)
  final String descripcion;

  @HiveField(5)
  final List<String> materialRecomendado;

  @HiveField(6)
  String estado;

  @HiveField(7)
  String? notas;

  @HiveField(8)
  List<String> fotos;

  @HiveField(9)
  String formDataJson;

  Ticket({
    required this.id,
    required this.tipo,
    required this.direccion,
    required this.cliente,
    required this.descripcion,
    required this.materialRecomendado,
    this.estado = "Pendiente",
    this.notas,
    this.fotos = const [],
    this.formDataJson = '{}',
  });

  Map<String, dynamic> get formData {
    if (formDataJson.isEmpty) return {};
    try {
      return Map<String, dynamic>.from(jsonDecode(formDataJson) as Map);
    } catch (_) {
      return {};
    }
  }

  set formData(Map<String, dynamic> v) {
    formDataJson = jsonEncode(v);
  }

  // Método necesario para Supabase (sync offline 3.1)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tipo': tipo,
      'direccion': direccion,
      'cliente': cliente,
      'descripcion': descripcion,
      'materialRecomendado': materialRecomendado,
      'estado': estado,
      'notas': notas,
      'fotos': fotos,
      'formData': formData,
      'formDataJson': formDataJson,
    };
  }

  Future<void> save() async {
    await Hive.box<Ticket>('tickets').put(id, this);
  }
}