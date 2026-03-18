/// Esquemas de formularios dinámicos por tipo de incidencia.
/// SPEC 3.3: Campos dependientes del tipo de ticket; solo los necesarios.
enum FieldType { text, dropdown, checkbox, date }

class FieldSchema {
  final String name;
  final String label;
  final FieldType type;
  final List<String>? options;
  final bool required;
  final String? hint;

  const FieldSchema({
    required this.name,
    required this.label,
    this.type = FieldType.text,
    this.options,
    this.required = false,
    this.hint,
  });
}

class FormSchemas {
  static const _instalacion = [
    FieldSchema(name: 'direccion_exacta', label: 'Dirección exacta', required: true),
    FieldSchema(name: 'numero_vivienda', label: 'Nº vivienda'),
    FieldSchema(name: 'tipo_entrada', label: 'Tipo de entrada', type: FieldType.dropdown,
        options: ['Fachada', 'Patio', 'Comunitaria', 'Otro']),
    FieldSchema(name: 'telefono_cliente', label: 'Teléfono (WhatsApp)'),
    FieldSchema(name: 'email_cliente', label: 'Email cliente'),
    FieldSchema(name: 'comentarios', label: 'Comentarios', type: FieldType.text, hint: 'Observaciones adicionales'),
  ];

  static const _reconexion = [
    FieldSchema(name: 'motivo_corte', label: 'Motivo corte', type: FieldType.dropdown,
        options: ['Impago', 'Solicitud cliente', 'Avería', 'Otro']),
    FieldSchema(name: 'serial_onu_anterior', label: 'Serial ONU anterior'),
    FieldSchema(name: 'telefono_cliente', label: 'Teléfono (WhatsApp)'),
    FieldSchema(name: 'email_cliente', label: 'Email cliente'),
    FieldSchema(name: 'comentarios', label: 'Comentarios'),
  ];

  static const _corte = [
    FieldSchema(name: 'motivo', label: 'Motivo del corte', type: FieldType.dropdown,
        options: ['Impago', 'Solicitud', 'Técnico', 'Otro']),
    FieldSchema(name: 'fecha_corte_prevista', label: 'Fecha corte prevista', type: FieldType.date),
    FieldSchema(name: 'telefono_cliente', label: 'Teléfono (WhatsApp)'),
    FieldSchema(name: 'email_cliente', label: 'Email cliente'),
    FieldSchema(name: 'comentarios', label: 'Comentarios'),
  ];

  static const _mantenimiento = [
    FieldSchema(name: 'zona_afectada', label: 'Zona afectada'),
    FieldSchema(name: 'tipo_intervencion', label: 'Tipo intervención', type: FieldType.dropdown,
        options: ['Preventivo', 'Correctivo', 'Mejora', 'Otro']),
    FieldSchema(name: 'telefono_cliente', label: 'Teléfono (WhatsApp)'),
    FieldSchema(name: 'email_cliente', label: 'Email cliente'),
    FieldSchema(name: 'comentarios', label: 'Comentarios'),
  ];

  static const _queja = [
    FieldSchema(name: 'tipo_queja', label: 'Tipo queja', type: FieldType.dropdown,
        options: ['Cobertura', 'Atención', 'Facturación', 'Calidad', 'Otro']),
    FieldSchema(name: 'detalle', label: 'Detalle'),
    FieldSchema(name: 'telefono_cliente', label: 'Teléfono (WhatsApp)'),
    FieldSchema(name: 'email_cliente', label: 'Email cliente'),
    FieldSchema(name: 'comentarios', label: 'Comentarios'),
  ];

  static const _averia = [
    FieldSchema(name: 'serial_onu', label: 'Serial ONU'),
    FieldSchema(name: 'nivel_senal_db', label: 'Nivel señal (dBm)'),
    FieldSchema(name: 'sintomas', label: 'Síntomas'),
    FieldSchema(name: 'telefono_cliente', label: 'Teléfono (WhatsApp)'),
    FieldSchema(name: 'email_cliente', label: 'Email cliente'),
    FieldSchema(name: 'comentarios', label: 'Comentarios'),
  ];

  static final Map<String, List<FieldSchema>> _porTipo = {
    'instalación': _instalacion,
    'instalacion': _instalacion,
    'reconexión': _reconexion,
    'reconexion': _reconexion,
    'corte': _corte,
    'mantenimiento': _mantenimiento,
    'queja': _queja,
    'avería': _averia,
    'averia': _averia,
    'avería fibra': _averia,
    'averia fibra': _averia,
  };

  static String _norm(String s) => s.toLowerCase()
      .replaceAll('á', 'a').replaceAll('é', 'e').replaceAll('í', 'i')
      .replaceAll('ó', 'o').replaceAll('ú', 'u').replaceAll(' ', '');

  /// Campos del formulario para el tipo de ticket.
  static List<FieldSchema> getFieldsFor(String tipo) {
    final norm = _norm(tipo);
    for (final entry in _porTipo.entries) {
      final keyNorm = _norm(entry.key);
      if (norm.contains(keyNorm) || keyNorm.contains(norm)) {
        return List.from(entry.value);
      }
    }
    return _averia;
  }
}
