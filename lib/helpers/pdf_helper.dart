import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/building.dart';
import '../models/defect.dart';

class PdfHelper {
  static Future<void> generateReport(Building building, List<Defect> defects) async {
    final pdf = pw.Document();
    
    // 1. خواندن تنظیمات
    final prefs = await SharedPreferences.getInstance();
    final companyName = prefs.getString('company_name') ?? 'Fire Safety Report';
    final inspectorName = prefs.getString('inspector_name') ?? '';
    final logoPath = prefs.getString('logo_path');
    
    pw.MemoryImage? logoImage;
    if (logoPath != null && File(logoPath).existsSync()) {
      logoImage = pw.MemoryImage(File(logoPath).readAsBytesSync());
    }

    final theme = pw.ThemeData.withFont(
      base: await PdfGoogleFonts.openSansRegular(),
      bold: await PdfGoogleFonts.openSansBold(),
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        theme: theme,
        
        // --- هدر ---
        header: (context) {
          return pw.Container(
            decoration: const pw.BoxDecoration(
              border: pw.Border(bottom: pw.BorderSide(width: 1, color: PdfColors.grey)),
            ),
            padding: const pw.EdgeInsets.only(bottom: 10),
            margin: const pw.EdgeInsets.only(bottom: 20),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                if (logoImage != null)
                  pw.Image(logoImage, width: 60, height: 60)
                else
                  pw.Text(companyName, style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: PdfColors.blue800)),
                
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text('MÄNGELPROTOKOLL', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    pw.Text(DateFormat('dd.MM.yyyy').format(DateTime.now()), style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey)),
                  ],
                ),
              ],
            ),
          );
        },
        
        // --- فوتر ---
        footer: (context) {
          return pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Inspector: $inspectorName', style: const pw.TextStyle(fontSize: 10)),
              pw.Text('Page ${context.pageNumber} of ${context.pagesCount}', style: const pw.TextStyle(fontSize: 10)),
            ],
          );
        },

        build: (context) {
          return [
            // اطلاعات ساختمان
            pw.Container(
              padding: const pw.EdgeInsets.all(15),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: pw.BorderRadius.circular(5),
              ),
              child: pw.Row(
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('Objekt:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                      pw.Text(building.name, style: pw.TextStyle(fontSize: 16)),
                    ],
                  ),
                  pw.SizedBox(width: 50),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('Adresse:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                      pw.Text(building.address),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 20),
            
            pw.Text('Festgestellte Mängel (Defects):', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            pw.Divider(),

            // حلقه روی ایرادات
            ...defects.map((defect) {
              return pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 25),
                padding: const pw.EdgeInsets.only(bottom: 10),
                decoration: const pw.BoxDecoration(
                  border: pw.Border(bottom: pw.BorderSide(width: 0.5, color: PdfColors.grey300))
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    // عنوان و مهلت
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                         pw.Text(defect.title, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
                         pw.Container(
                            padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: pw.BoxDecoration(
                              color: PdfColors.red50,
                              borderRadius: pw.BorderRadius.circular(4),
                              border: pw.Border.all(color: PdfColors.red),
                            ),
                            child: pw.Text(
                              'Frist: ${defect.deadline.split('T')[0]}',
                              style: pw.TextStyle(color: PdfColors.red, fontSize: 10, fontWeight: pw.FontWeight.bold),
                            ),
                          ),
                      ]
                    ),
                    pw.SizedBox(height: 5),
                    pw.Text(defect.description),
                    pw.SizedBox(height: 10),

                    // --- نمایش لیست عکس‌ها در PDF ---
                    if (defect.photoPaths.isNotEmpty)
                      pw.Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: defect.photoPaths.map((path) {
                           final imageFile = File(path);
                           if (imageFile.existsSync()) {
                             return pw.Container(
                                width: 100,
                                height: 100,
                                decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey)),
                                child: pw.Image(
                                  pw.MemoryImage(imageFile.readAsBytesSync()),
                                  fit: pw.BoxFit.cover,
                                ),
                              );
                           } else {
                             return pw.Container();
                           }
                        }).toList(),
                      )
                    else 
                      pw.Text("No photos attached.", style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey)),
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
      name: 'Report_${building.name}.pdf',
    );
  }
}