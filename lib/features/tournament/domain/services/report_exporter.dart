import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart' as xl;
import 'package:file_picker/file_picker.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'report_builder.dart';

class ReportExporter {
  static Future<Uint8List> buildPdfBytes(ReportDocument doc) async {
    final pdfDoc = pw.Document();
    pdfDoc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Header(level: 0, text: doc.title),
          if (doc.subtitle != null) pw.Text(doc.subtitle!, style: pw.TextStyle(fontStyle: pw.FontStyle.italic)),
          pw.SizedBox(height: 12),
          for (final section in doc.sections) ...[
            pw.Header(level: 1, text: section.title),
            if (section.rows.isEmpty)
              pw.Text('No data')
            else
              pw.TableHelper.fromTextArray(
                headers: section.headers,
                data: section.rows,
                cellStyle: const pw.TextStyle(fontSize: 9),
                headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
                cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
              ),
            pw.SizedBox(height: 16),
          ],
        ],
      ),
    );
    return pdfDoc.save();
  }

  static Uint8List buildExcelBytes(ReportDocument doc) {
    final workbook = xl.Excel.createExcel();
    final sheetName = workbook.getDefaultSheet()!;
    final sheet = workbook[sheetName];

    sheet.appendRow([xl.TextCellValue(doc.title)]);
    if (doc.subtitle != null) sheet.appendRow([xl.TextCellValue(doc.subtitle!)]);

    for (final section in doc.sections) {
      sheet.appendRow([]);
      sheet.appendRow([xl.TextCellValue(section.title)]);
      sheet.appendRow(section.headers.map((h) => xl.TextCellValue(h)).toList());
      for (final row in section.rows) {
        sheet.appendRow(row.map((c) => xl.TextCellValue(c)).toList());
      }
    }

    final bytes = workbook.save();
    return Uint8List.fromList(bytes ?? []);
  }

  static String buildCsvString(ReportDocument doc) {
    final rows = <List<dynamic>>[
      [doc.title],
      if (doc.subtitle != null) [doc.subtitle],
      for (final section in doc.sections) ...[
        [],
        [section.title],
        section.headers,
        ...section.rows,
      ],
    ];
    return csv.encode(rows);
  }

  static Future<String?> exportAsPdf(ReportDocument doc) async {
    final bytes = await buildPdfBytes(doc);
    return _saveBytes(bytes, '${_slug(doc.title)}.pdf');
  }

  static Future<String?> exportAsExcel(ReportDocument doc) async {
    final bytes = buildExcelBytes(doc);
    return _saveBytes(bytes, '${_slug(doc.title)}.xlsx');
  }

  static Future<String?> exportAsCsv(ReportDocument doc) async {
    final bytes = Uint8List.fromList(utf8.encode(buildCsvString(doc)));
    return _saveBytes(bytes, '${_slug(doc.title)}.csv');
  }

  static Future<String?> _saveBytes(Uint8List bytes, String fileName) async {
    final path = await FilePicker.platform.saveFile(
      dialogTitle: 'Save Report',
      fileName: fileName,
      bytes: bytes,
    );
    if (path == null) return null;
    await File(path).writeAsBytes(bytes, flush: true);
    return path;
  }

  static String _slug(String title) =>
      title.replaceAll(RegExp(r'[^\w\s-]'), '').trim().replaceAll(RegExp(r'\s+'), '_');
}
