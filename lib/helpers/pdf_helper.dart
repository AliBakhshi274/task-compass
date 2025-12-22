import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import '../models/building.dart';
import '../models/defect.dart';

class PdfHelper {
  static Future<void> generateReport(
    Building building,
    List<Defect> defects,
  ) async {
    final pdf = pw.Document();

    final theme = pw.ThemeData.withFont(
      base: await PdfGoogleFonts.openSansRegular(),
      bold: await PdfGoogleFonts.openSansBold(),
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        theme: theme,
        build: (context) {
          return [
            pw.Header(
              level: 0,
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Inspection Report', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
                  pw.Text(DateFormat('dd.MM.yyyy').format(DateTime.now())),
                ],
              ),
            ),
            pw.SizedBox(height: 20),

            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(border: pw.Border.all()),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('Objekt: ${building.name}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  pw.Text('Adresse: ${building.address}'),
                  pw.Text('Objekttyp: ${building.type}'),
                ],
              ),
            ),

            pw.SizedBox(height: 20),
            pw.Text('list of Defects', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
            pw.Divider(),

            ...defects.map((defect) {
              final imageFile = File(defect.photoPath);
              final imageExists = imageFile.existsSync();

              return pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 20),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    if (imageExists)
                      pw.Container(
                        width: 100,
                        height: 100,
                        child: pw.Image(
                          pw.MemoryImage(imageFile.readAsBytesSync()),
                          fit: pw.BoxFit.cover,
                        ),
                      )
                    else
                      pw.Container(
                        width: 100,
                        height: 100,
                        color: PdfColors.grey300,
                        child: pw.Center(child: pw.Text('No Image')),
                      ),
                    pw.SizedBox(width: 15),

                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(defect.title, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                          pw.Text(defect.description),
                          pw.SizedBox(height: 5),
                          pw.Text(
                            'Deadline: ${defect.deadline.split('T')[0]}',
                            style: pw.TextStyle(color: PdfColors.red, fontWeight: pw.FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ],
                  ),
              );
            }).toList(),
          ];
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
      name: 'Inspection_Report_${building.name}.pdf',
    );
  }
}
