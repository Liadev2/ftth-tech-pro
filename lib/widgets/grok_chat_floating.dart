import 'package:flutter/material.dart';
import '../core/services/api_service.dart';

class GrokChatFloating extends StatefulWidget {
  const GrokChatFloating({super.key});
  @override
  State<GrokChatFloating> createState() => _GrokChatFloatingState();
}

class _GrokChatFloatingState extends State<GrokChatFloating> {
  final TextEditingController _controller = TextEditingController();
  final List<String> _mensajes = ["¡Hola técnico! Soy Grok ISP. ¿Qué incidencia tienes hoy?"];

  void _enviarMensaje() async {
    if (_controller.text.isEmpty) return;
    final pregunta = _controller.text;
    setState(() {
      _mensajes.add("Tú: $pregunta");
    });
    _controller.clear();

    final respuesta = await ApiService.diagnosticarOnt("DEMO");
    setState(() {
      _mensajes.add("Grok ISP: $respuesta");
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
                const Text("Grok ISP - Asistente en vivo", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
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
                    Expanded(child: TextField(controller: _controller, decoration: const InputDecoration(hintText: "Pregunta a Grok..."))),
                    IconButton(icon: const Icon(Icons.send), onPressed: _enviarMensaje),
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