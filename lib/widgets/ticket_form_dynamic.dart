/// Formulario dinámico según tipo de incidencia. SPEC 3.3.
import 'package:flutter/material.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:form_builder_validators/form_builder_validators.dart';
import '../core/config/form_schemas.dart';
import '../models/ticket.dart';

class TicketFormDynamic extends StatefulWidget {
  final Ticket ticket;
  final VoidCallback? onSaved;

  const TicketFormDynamic({
    super.key,
    required this.ticket,
    this.onSaved,
  });

  @override
  State<TicketFormDynamic> createState() => TicketFormDynamicState();
}

/// Estado público para GlobalKey desde TicketDetailScreen.
class TicketFormDynamicState extends State<TicketFormDynamic> {
  final _formKey = GlobalKey<FormBuilderState>();
  late List<FieldSchema> _fields;

  @override
  void initState() {
    super.initState();
    _fields = FormSchemas.getFieldsFor(widget.ticket.tipo);
  }

  @override
  void didUpdateWidget(covariant TicketFormDynamic oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ticket.tipo != widget.ticket.tipo) {
      _fields = FormSchemas.getFieldsFor(widget.ticket.tipo);
    }
  }

  void _saveForm() {
    if (_formKey.currentState?.saveAndValidate() ?? false) {
      final values = _formKey.currentState!.value;
      widget.ticket.formData = Map<String, dynamic>.from(values);
      widget.ticket.save();
      widget.onSaved?.call();
    }
  }

  /// Guarda el formulario si es válido. Retorna true si se guardó.
  bool saveFormIfValid() {
    if (_formKey.currentState?.saveAndValidate() ?? false) {
      final values = _formKey.currentState!.value;
      widget.ticket.formData = Map<String, dynamic>.from(values);
      widget.ticket.save();
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final initial = widget.ticket.formData;

    return FormBuilder(
      key: _formKey,
      initialValue: initial,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ..._fields.map((f) => _buildField(f, initial[f.name])),
          const SizedBox(height: 8),
          ElevatedButton.icon(
            onPressed: _saveForm,
            icon: const Icon(Icons.save, size: 20),
            label: const Text('Guardar formulario'),
            style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 44)),
          ),
        ],
      ),
    );
  }

  Widget _buildField(FieldSchema f, dynamic initialValue) {
    final decoration = InputDecoration(
      labelText: f.label,
      hintText: f.hint,
      border: const OutlineInputBorder(),
    );
    final validator = f.required ? FormBuilderValidators.required() : null;

    switch (f.type) {
      case FieldType.text:
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: FormBuilderTextField(
            name: f.name,
            initialValue: initialValue?.toString(),
            decoration: decoration,
            validator: validator,
            minLines: f.name == 'comentarios' ? 2 : 1,
            maxLines: f.name == 'comentarios' ? 4 : 1,
          ),
        );
      case FieldType.dropdown:
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: FormBuilderDropdown<String>(
            name: f.name,
            initialValue: initialValue?.toString(),
            decoration: decoration,
            validator: validator,
            items: (f.options ?? [])
                .map((o) => DropdownMenuItem(value: o, child: Text(o)))
                .toList(),
          ),
        );
      case FieldType.checkbox:
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: FormBuilderCheckbox(
            name: f.name,
            title: Text(f.label),
            initialValue: initialValue == true || initialValue == 'true',
          ),
        );
      case FieldType.date:
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: FormBuilderTextField(
            name: f.name,
            initialValue: initialValue?.toString(),
            decoration: decoration.copyWith(hintText: f.hint ?? 'YYYY-MM-DD'),
            validator: validator,
          ),
        );
    }
  }
}
