import 'package:flutter/material.dart';
import '../core/services/api_service.dart';

class LlmChatFloating extends StatefulWidget {
  const LlmChatFloating({super.key});
  @override
  State<LlmChatFloating> createState() => _LlmChatFloatingState();
}

class _LlmChatFloatingState extends State<LlmChatFloating> {
  final TextEditingController _controller = TextEditingController();
  final List<String> _mensajes = [
    "¡Hola técnico! Soy el Asistente IA. ¿Qué incidencia tienes hoy?"
  ];

  void _enviarMensaje() async {
    if (_controller.text.isEmpty) return;
    final pregunta = _controller.text;
    setState(() {
      _mensajes.add("Tú: $pregunta");
    });
    _controller.clear();

    final respuesta = await ApiService.diagnosticarOnt("DEMO");
    setState(() {
      _mensajes.add("Asistente IA: $respuesta");
    });
  }

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      child: const Icon(Icons.smart_toy, size: 32),
      onPressed: () {
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          builder: (_) => Container(
            height: MediaQuery.of(context).size.height * 0.75,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const Text(
                  "Asistente IA - Diagnóstico en vivo",
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: _mensajes.length,
                    itemBuilder: (_, i) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(_mensajes[i]),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        decoration: const InputDecoration(
                          hintText: "Pregunta al asistente...",
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.send),
                      onPressed: _enviarMensaje,
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
