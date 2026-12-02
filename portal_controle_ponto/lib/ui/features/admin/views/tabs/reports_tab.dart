import 'package:flutter/material.dart';
import '../../../../../data/services/csv_exporter.dart';
import '../../../../../data/services/pdf_report_generator.dart';
import '../../../../../domain/models/report_models.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../view_models/admin_view_model.dart';

class ReportsTab extends StatefulWidget {
  const ReportsTab({super.key, required this.vm});

  final AdminViewModel vm;

  @override
  State<ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<ReportsTab> {
  bool _isOvertimeReport = false;
  String _preset = 'month';
  late String _startDate;
  late String _endDate;
  String _employeeId = 'all';
  String _status = 'all';
  String _dayType = 'all';
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _applyPreset('month', fetch: false);
    _runQuery();
  }

  void _applyPreset(String preset, {bool fetch = true}) {
    final now = DateTime.now();
    _preset = preset;
    if (preset == 'today') {
      _startDate = toIsoDate(now);
      _endDate = toIsoDate(now);
    } else if (preset == 'week') {
      final sunday = now.subtract(Duration(days: now.weekday % 7));
      final saturday = sunday.add(const Duration(days: 6));
      _startDate = toIsoDate(sunday);
      _endDate = toIsoDate(saturday);
    } else if (preset == 'month') {
      final first = DateTime(now.year, now.month, 1);
      final last = DateTime(now.year, now.month + 1, 0);
      _startDate = toIsoDate(first);
      _endDate = toIsoDate(last);
    }
    if (fetch) {
      setState(() {});
      _runQuery();
    }
  }

  Future<void> _runQuery() async {
    setState(() => _loading = true);
    try {
      await widget.vm.loadReport(
        startDate: _startDate,
        endDate: _endDate,
        employeeId: _employeeId,
        status: _status,
        dayType: _dayType,
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _exportCsv() async {
    final csv = await widget.vm.fetchReportCsv(
      startDate: _startDate,
      endDate: _endDate,
      employeeId: _employeeId,
      status: _status,
      dayType: _dayType,
    );
    await exportCsvFile(
      'relatorio_horas_trabalhadas_${_startDate}_$_endDate.csv',
      csv,
    );
  }

  Future<void> _exportPdf(ReportResult report) async {
    await PdfReportGenerator.shareOrPrint(
      report: report,
      companyName: widget.vm.settings?.companyName ?? 'Inttense',
      isOvertimeReport: _isOvertimeReport,
    );
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.vm.report;
    final hasRecords = (report?.totalRecords ?? 0) > 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(
                          value: false, label: Text('Horas Trabalhadas')),
                      ButtonSegment(value: true, label: Text('Horas Extras')),
                    ],
                    selected: {_isOvertimeReport},
                    onSelectionChanged: (v) =>
                        setState(() => _isOvertimeReport = v.first),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Hoje'),
                        selected: _preset == 'today',
                        onSelected: (_) => _applyPreset('today'),
                      ),
                      ChoiceChip(
                        label: const Text('Esta Semana'),
                        selected: _preset == 'week',
                        onSelected: (_) => _applyPreset('week'),
                      ),
                      ChoiceChip(
                        label: const Text('Este Mês'),
                        selected: _preset == 'month',
                        onSelected: (_) => _applyPreset('month'),
                      ),
                      ChoiceChip(
                        label: const Text('Personalizado'),
                        selected: _preset == 'custom',
                        onSelected: (_) => setState(() => _preset = 'custom'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: DateTime.parse(_startDate),
                            firstDate: DateTime(2024),
                            lastDate: DateTime(2030),
                          );
                          if (picked != null) {
                            setState(() {
                              _preset = 'custom';
                              _startDate = toIsoDate(picked);
                            });
                            _runQuery();
                          }
                        },
                        icon: const Icon(Icons.date_range, size: 16),
                        label: Text('Início: ${formatBrDate(_startDate)}'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: DateTime.parse(_endDate),
                            firstDate: DateTime(2024),
                            lastDate: DateTime(2030),
                          );
                          if (picked != null) {
                            setState(() {
                              _preset = 'custom';
                              _endDate = toIsoDate(picked);
                            });
                            _runQuery();
                          }
                        },
                        icon: const Icon(Icons.date_range, size: 16),
                        label: Text('Fim: ${formatBrDate(_endDate)}'),
                      ),
                      SizedBox(
                        width: 190,
                        child: DropdownButtonFormField<String>(
                          initialValue: _employeeId,
                          decoration:
                              const InputDecoration(labelText: 'Funcionário'),
                          items: [
                            const DropdownMenuItem(
                                value: 'all', child: Text('Todos')),
                            ...widget.vm.employees.map((e) => DropdownMenuItem(
                                  value: e.id,
                                  child: Text(e.fullName),
                                )),
                          ],
                          onChanged: (v) {
                            if (v == null) return;
                            setState(() => _employeeId = v);
                            _runQuery();
                          },
                        ),
                      ),
                      SizedBox(
                        width: 150,
                        child: DropdownButtonFormField<String>(
                          initialValue: _status,
                          decoration:
                              const InputDecoration(labelText: 'Status'),
                          items: const [
                            DropdownMenuItem(
                                value: 'all', child: Text('Todos')),
                            DropdownMenuItem(
                                value: 'concluded', child: Text('Fechado')),
                            DropdownMenuItem(
                                value: 'open', child: Text('Aberto')),
                          ],
                          onChanged: (v) {
                            if (v == null) return;
                            setState(() => _status = v);
                            _runQuery();
                          },
                        ),
                      ),
                      SizedBox(
                        width: 170,
                        child: DropdownButtonFormField<String>(
                          initialValue: _dayType,
                          decoration:
                              const InputDecoration(labelText: 'Tipo de Dia'),
                          items: const [
                            DropdownMenuItem(
                                value: 'all', child: Text('Todos')),
                            DropdownMenuItem(
                                value: 'weekday', child: Text('Dias Úteis')),
                            DropdownMenuItem(
                                value: 'saturday', child: Text('Sábado')),
                            DropdownMenuItem(
                                value: 'sunday', child: Text('Domingo')),
                            DropdownMenuItem(
                                value: 'holiday', child: Text('Feriado')),
                          ],
                          onChanged: (v) {
                            if (v == null) return;
                            setState(() => _dayType = v);
                            _runQuery();
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        report == null
                            ? 'Carregando...'
                            : '${formatBrDate(_startDate)} - ${formatBrDate(_endDate)} • ${report.totalRecords} registro(s) • ${report.totalEmployees} funcionário(s)',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          OutlinedButton.icon(
                            onPressed: hasRecords ? _exportCsv : null,
                            icon: const Icon(Icons.table_chart_outlined,
                                size: 18),
                            label: const Text('CSV'),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.red),
                            onPressed: hasRecords && report != null
                                ? () => _exportPdf(report)
                                : null,
                            icon:
                                const Icon(Icons.picture_as_pdf, size: 18),
                            label: const Text('PDF'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (report == null || report.rows.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Nenhum dado encontrado para os filtros selecionados.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    )
                  else
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: _isOvertimeReport
                          ? DataTable(
                              columns: const [
                                DataColumn(label: Text('Funcionário')),
                                DataColumn(label: Text('Total H.E.')),
                                DataColumn(label: Text('Valor Total')),
                                DataColumn(label: Text('Dias Úteis')),
                                DataColumn(label: Text('Sábado')),
                                DataColumn(label: Text('Domingo')),
                                DataColumn(label: Text('Feriado')),
                              ],
                              rows: report.rows
                                  .map(
                                    (r) => DataRow(cells: [
                                      DataCell(Text(r.employeeName,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600))),
                                      DataCell(Text(formatMinutesPt(
                                          r.totalOvertimeMinutes))),
                                      DataCell(Text(formatCurrencyBrl(
                                          r.totalOvertimeValue))),
                                      DataCell(Text(formatMinutesPt(
                                          r.overtimeWeekdayMinutes))),
                                      DataCell(Text(formatMinutesPt(
                                          r.overtimeSaturdayMinutes))),
                                      DataCell(Text(formatMinutesPt(
                                          r.overtimeSundayMinutes))),
                                      DataCell(Text(formatMinutesPt(
                                          r.overtimeHolidayMinutes))),
                                    ]),
                                  )
                                  .toList(),
                            )
                          : DataTable(
                              columns: const [
                                DataColumn(label: Text('Funcionário')),
                                DataColumn(label: Text('Registros')),
                                DataColumn(label: Text('Total Horas')),
                                DataColumn(label: Text('H.E. Total')),
                                DataColumn(label: Text('Valor H.E.')),
                                DataColumn(label: Text('Dias Úteis')),
                                DataColumn(label: Text('Sábado')),
                                DataColumn(label: Text('Domingo')),
                                DataColumn(label: Text('Feriado')),
                              ],
                              rows: report.rows
                                  .map(
                                    (r) => DataRow(cells: [
                                      DataCell(Text(r.employeeName,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600))),
                                      DataCell(Text('${r.recordsCount}')),
                                      DataCell(Text(formatMinutesPt(
                                          r.totalWorkedMinutes))),
                                      DataCell(Text(formatMinutesPt(
                                          r.totalOvertimeMinutes))),
                                      DataCell(Text(formatCurrencyBrl(
                                          r.totalOvertimeValue))),
                                      DataCell(
                                          Text(formatMinutesPt(r.weekdayMinutes))),
                                      DataCell(
                                          Text(formatMinutesPt(r.saturdayMinutes))),
                                      DataCell(
                                          Text(formatMinutesPt(r.sundayMinutes))),
                                      DataCell(
                                          Text(formatMinutesPt(r.holidayMinutes))),
                                    ]),
                                  )
                                  .toList(),
                            ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
