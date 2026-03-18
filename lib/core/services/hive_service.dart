import 'package:hive_flutter/hive_flutter.dart';
import '../../models/ticket.dart';
import '../../models/video_capture.dart';

class HiveService {
  static Box<Ticket> get ticketsBox => Hive.box<Ticket>('tickets');
  static Box<VideoCapture>? _capturasBox;
  static Box<VideoCapture> get capturasBox =>
      _capturasBox ??= Hive.box<VideoCapture>('capturas');

  /// Registrar adapter y abrir box de capturas. Llamar antes de usar capturas.
  static Future<void> ensureCapturasInit() async {
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(VideoCaptureAdapter());
    }
    if (!Hive.isBoxOpen('capturas')) {
      _capturasBox = await Hive.openBox<VideoCapture>('capturas');
    }
  }

  static Future<void> saveTicket(Ticket ticket) async {
    await ticketsBox.put(ticket.id, ticket);
  }

  static List<Ticket> getAllTickets() {
    return ticketsBox.values.toList();
  }

  static Future<void> saveVideoCapture(VideoCapture c) async {
    await capturasBox.put(c.id, c);
  }

  static List<VideoCapture> getCapturasForTicket(String ticketId) {
    return capturasBox.values.where((c) => c.ticketId == ticketId).toList();
  }
}