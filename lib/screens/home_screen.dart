import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/ticket.dart';
import 'ticket_detail_screen.dart';
import '../core/services/hive_service.dart';
import '../core/services/agente_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isLoadingAssign = false;

  Future<void> _fetchAssignedTickets() async {
    setState(() => _isLoadingAssign = true);
    try {
      final count = await AgenteService.fetchAssignedTickets();
      if (mounted) {
        setState(() {});
        if (count > 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$count ticket(s) asignado(s) por cercanía')),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _isLoadingAssign = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _fetchAssignedTickets();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset(
              'assets/logo.png',
              height: 32,
            ),
            const SizedBox(width: 12),
            const Expanded(child: Text('FTTH Tech Pro', style: TextStyle(fontWeight: FontWeight.bold))),
            IconButton(
              icon: _isLoadingAssign
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.refresh),
              onPressed: _isLoadingAssign ? null : _fetchAssignedTickets,
              tooltip: 'Asignar tickets por cercanía',
            ),
          ],
        ),
      ),
      body: ValueListenableBuilder(
        valueListenable: HiveService.ticketsBox.listenable(),
        builder: (context, Box<Ticket> box, _) {
          final tickets = box.values.toList();
          if (tickets.isEmpty) {
            return const Center(child: Text("No hay tickets. Crea uno nuevo."));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: tickets.length,
            itemBuilder: (context, index) {
              final ticket = tickets[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFF00A8E8),
                    child: Text(ticket.id.substring(4)),
                  ),
                  title: Text(ticket.tipo, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  subtitle: Text('${ticket.direccion}\n${ticket.cliente}'),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => TicketDetailScreen(ticket: ticket)),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          final newTicket = Ticket(
            id: "TKT-${DateTime.now().millisecondsSinceEpoch}",
            tipo: "Avería fibra",
            direccion: "Calle Sol 23, Marbella",
            cliente: "Cliente Demo",
            descripcion: "ONT sin luz",
            materialRecomendado: ["Latiguillo SC/APC"],
          );
          HiveService.saveTicket(newTicket);
        },
        label: const Text("Nuevo ticket"),
        icon: const Icon(Icons.add),
      ),
    );
  }
}