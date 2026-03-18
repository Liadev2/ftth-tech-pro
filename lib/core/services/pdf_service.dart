import 'dart:io';
import 'package:flutter/material.dart';                    // ← Necesario para Colors
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../models/ticket.dart';                        // ← Ruta corregida
import 'package:url_launcher/url_launcher.dart';
import 'package:fluttertoast/fluttertoast.dart';

class PdfService {
  static Future<void> generarYEnviarPdf(Ticket ticket) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        build: (pw.Context context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('Ticket FTTH Tech Pro', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 20),
            pw.Text('ID: ${ticket.id}'),
            pw.Text('Tipo: ${ticket.tipo}'),
            pw.Text('Cliente: ${ticket.cliente}'),
            pw.Text('Dirección: ${ticket.direccion}'),
            pw.Text('Descripción: ${ticket.descripcion}'),
            pw.Text('Estado: ${ticket.estado}'),
            pw.SizedBox(height: 20),
            pw.Text('Material recomendado:'),
            ...ticket.materialRecomendado.map((m) => pw.Text('• $m')),
            if (ticket.formData.isNotEmpty) ...[
              pw.SizedBox(height: 12),
              pw.Text('Datos incidencia:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              ...ticket.formData.entries.map((e) => pw.Text('  ${e.key}: ${e.value}')),
            ],
            if (ticket.notas != null && ticket.notas!.isNotEmpty) ...[
              pw.SizedBox(height: 12),
              pw.Text('Notas: ${ticket.notas}'),
            ],
            pw.SizedBox(height: 30),
            pw.Text('Firma cliente: ___________________________'),
            pw.Text('Fecha: ${DateTime.now().toString().substring(0, 16)}'),
          ],
        ),
      ),
    );

    final output = await getTemporaryDirectory();
    final file = File("${output.path}/ticket_${ticket.id}.pdf");
    await file.writeAsBytes(await pdf.save());

    final uri = Uri.file(file.path);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
      Fluttertoast.showToast(msg: "✅ PDF generado y abierto", backgroundColor: Colors.green);
    } else {
      Fluttertoast.showToast(msg: "PDF guardado en: ${file.path}", backgroundColor: Colors.orange);
    }
  }
}