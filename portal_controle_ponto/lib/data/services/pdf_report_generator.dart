import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../domain/models/report_models.dart';
import '../../ui/core/utils/formatters.dart';

class PdfReportGenerator {
  static Future<Uint8List> generate({
    required ReportResult report,
    required String companyName,
    required bool isOvertimeReport,
  }) async {
    final doc = pw.Document();
    final title = isOvertimeReport
        ? 'Relatório de Horas Extras'
        : 'Relatório de Horas Trabalhadas';

    final periodLabel =
        '${formatBrDate(report.startDate)} a ${formatBrDate(report.endDate)}';

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    '$companyName • PontoApp',
                    style: pw.TextStyle(
                      fontSize: 12,
                      color: const PdfColor.fromInt(0xFF059669),
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    title,
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('Período: $periodLabel',
                      style: const pw.TextStyle(fontSize: 10)),
                  pw.Text(
                    '${report.totalRecords} registro(s) • ${report.totalEmployees} funcionário(s)',
                    style: const pw.TextStyle(
                      fontSize: 10,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 16),
          if (isOvertimeReport)
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
                fontSize: 9,
              ),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColor.fromInt(0xFF0F172A),
              ),
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellAlignment: pw.Alignment.centerLeft,
              headers: [
                'Funcionário',
                'Total H.E.',
                'Valor Total',
                'Dias Úteis',
                'Sábado',
                'Domingo',
                'Feriado',
              ],
              data: report.rows
                  .map((r) => [
                        r.employeeName,
                        formatMinutesPt(r.totalOvertimeMinutes),
                        formatCurrencyBrl(r.totalOvertimeValue),
                        formatMinutesPt(r.overtimeWeekdayMinutes),
                        formatMinutesPt(r.overtimeSaturdayMinutes),
                        formatMinutesPt(r.overtimeSundayMinutes),
                        formatMinutesPt(r.overtimeHolidayMinutes),
                      ])
                  .toList(),
            )
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
                fontSize: 9,
              ),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColor.fromInt(0xFF0F172A),
              ),
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellAlignment: pw.Alignment.centerLeft,
              headers: [
                'Funcionário',
                'Registros',
                'Total Horas',
                'H.E. Total',
                'Valor H.E.',
                'Dias Úteis',
                'Sábado',
                'Domingo',
                'Feriado',
              ],
              data: report.rows
                  .map((r) => [
                        r.employeeName,
                        '${r.recordsCount}',
                        formatMinutesPt(r.totalWorkedMinutes),
                        formatMinutesPt(r.totalOvertimeMinutes),
                        formatCurrencyBrl(r.totalOvertimeValue),
                        formatMinutesPt(r.weekdayMinutes),
                        formatMinutesPt(r.saturdayMinutes),
                        formatMinutesPt(r.sundayMinutes),
                        formatMinutesPt(r.holidayMinutes),
                      ])
                  .toList(),
            ),
        ],
      ),
    );

    return doc.save();
  }

  static Future<void> shareOrPrint({
    required ReportResult report,
    required String companyName,
    required bool isOvertimeReport,
  }) async {
    final bytes = await generate(
      report: report,
      companyName: companyName,
      isOvertimeReport: isOvertimeReport,
    );
    final prefix =
        isOvertimeReport ? 'relatorio_horas_extras' : 'relatorio_horas_trabalhadas';
    await Printing.sharePdf(
      bytes: bytes,
      filename: '${prefix}_${report.startDate}_${report.endDate}.pdf',
    );
  }
}
