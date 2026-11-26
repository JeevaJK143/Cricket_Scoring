import 'package:flutter/material.dart';
import '../../../../core/utils/colors.dart';
import '../../domain/services/report_builder.dart';
import '../../domain/services/report_exporter.dart';

class ReportViewerPage extends StatelessWidget {
  final ReportDocument document;
  const ReportViewerPage({required this.document, super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: Text(document.title, overflow: TextOverflow.ellipsis),
        backgroundColor: const Color(0xFF2E4172),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_outlined),
            tooltip: 'Export as PDF',
            onPressed: () => _export(context, 'PDF', () => ReportExporter.exportAsPdf(document)),
          ),
          IconButton(
            icon: const Icon(Icons.grid_on),
            tooltip: 'Export as Excel',
            onPressed: () => _export(context, 'Excel', () => ReportExporter.exportAsExcel(document)),
          ),
          IconButton(
            icon: const Icon(Icons.table_rows_outlined),
            tooltip: 'Export as CSV',
            onPressed: () => _export(context, 'CSV', () => ReportExporter.exportAsCsv(document)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (document.subtitle != null) ...[
            Text(document.subtitle!, style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            const SizedBox(height: 12),
          ],
          for (final section in document.sections) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 8, top: 8),
              child: Text(
                section.title,
                style: const TextStyle(color: Color(0xFFFBC02D), fontSize: 14, fontWeight: FontWeight.bold),
              ),
            ),
            _sectionTable(section),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }

  Widget _sectionTable(ReportSection section) {
    if (section.rows.isEmpty) {
      return Text('No data', style: TextStyle(color: AppColors.textTertiary, fontSize: 12));
    }

    final headerStyle = TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.bold);
    final cellStyle = TextStyle(color: AppColors.textPrimary, fontSize: 12);

    TableRow buildRow(List<String> cells, {bool isHeader = false}) {
      return TableRow(
        children: cells
            .map((c) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                  child: Text(c, style: isHeader ? headerStyle : cellStyle),
                ))
            .toList(),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Table(
          defaultColumnWidth: const IntrinsicColumnWidth(),
          border: TableBorder(horizontalInside: BorderSide(color: Colors.white.withValues(alpha: 0.06))),
          children: [
            buildRow(section.headers, isHeader: true),
            for (final row in section.rows) buildRow(row),
          ],
        ),
      ),
    );
  }

  Future<void> _export(BuildContext context, String label, Future<String?> Function() action) async {
    try {
      final path = await action();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(path == null ? '$label export cancelled' : 'Saved to $path')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$label export failed: $e')));
    }
  }
}
