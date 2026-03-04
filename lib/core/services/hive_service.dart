import 'package:hive_flutter/hive_flutter.dart';
import '../../models/ticket.dart';

class HiveService {
  static Box<Ticket> get ticketsBox => Hive.box<Ticket>('tickets');

  static Future<void> saveTicket(Ticket ticket) async {
    await ticketsBox.put(ticket.id, ticket);
  }

  static List<Ticket> getAllTickets() {
    return ticketsBox.values.toList();
  }
}