import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  await Supabase.initialize(
    url: "https://ftth-tecnico-pro.supabase.co",           // ← SU URL REAL
    anonKey: "sb_publishable_VEKLlPEq81WGz3H6TOnPxw_4l_hcksU",                   // ← SU ANON KEY REAL
  );
  runApp(const WebAdminApp());
}

class WebAdminApp extends StatelessWidget {
  const WebAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FTTH Tech Pro - Panel Admin',
      debugShowCheckedModeBanner: false,
      home: const AdminDashboard(),
    );
  }
}

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  List<Map<String, dynamic>> tickets = [];

  @override
  void initState() {
    super.initState();
    _cargarTickets();
  }

  Future<void> _cargarTickets() async {
    final response = await Supabase.instance.client
        .from('tickets')
        .select()
        .order('created_at', ascending: false);
    setState(() => tickets = List<Map<String, dynamic>>.from(response));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Panel Admin - FTTH Tech Pro')),
      body: ListView.builder(
        itemCount: tickets.length,
        itemBuilder: (context, i) {
          final t = tickets[i];
          return ListTile(
            title: Text(t['tipo'] ?? 'Sin tipo'),
            subtitle: Text('${t['cliente']} - ${t['direccion']}'),
            trailing: Text(t['estado'] ?? ''),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _cargarTickets,
        child: const Icon(Icons.refresh),
      ),
    );
  }
}