import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'models/ticket.dart';
import 'models/video_capture.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  Hive.registerAdapter(TicketAdapter());
  Hive.registerAdapter(VideoCaptureAdapter());
  await Hive.openBox<Ticket>('tickets');

  await Supabase.initialize(
    url: "https://ftth-tecnico-pro.supabase.co",
    anonKey: "ucvxkihyocjqnwsioedb",
  );

  runApp(const FtthTecnicoApp());
}

/// App técnicos FTTH. SPEC 3.1: Offline-first con Hive + Sync Supabase.
class FtthTecnicoApp extends StatelessWidget {
  const FtthTecnicoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FTTH Tech Pro',
      debugShowCheckedModeBanner: false,
      home: const HomeScreen(),
    );
  }
}