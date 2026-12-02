import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../../data/repositories/auth_repository.dart';
import '../../../../../domain/models/time_record.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../view_models/admin_view_model.dart';

class RecordsTab extends StatefulWidget {
  const RecordsTab({super.key, required this.vm});

  final AdminViewModel vm;

  @override
  State<RecordsTab> createState() => _RecordsTabState();
}

class _RecordsTabState extends State<RecordsTab> {
  int _page = 0;
  static const _pageSize = 30;

  Future<void> _openManualFlow() async {
    final authRepo = context.read<AuthRepository>();
    final pwdCtrl = TextEditingController();
    String? pwdError;

    final adminPassword = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text('Autenticação de Administrador'),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: pwdCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Senha do Administrador',
                  ),
                ),
                if (pwdError != null) ...[
                  const SizedBox(height: 8),
                  Text(pwdError!,
                      style: const TextStyle(color: AppColors.red, fontSize: 12)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  await authRepo.verifyAdminPassword(pwdCtrl.text);
                  if (ctx.mounted) Navigator.of(ctx).pop(pwdCtrl.text);
                } catch (e) {
                  setStateDialog(() => pwdError = e.toString());
                }
              },
              child: const Text('Continuar'),
            ),
          ],
        ),
      ),
    );

    if (adminPassword == null || !mounted) return;
    await _openManualRecordDialog(adminPassword);
  }

  Future<void> _openManualRecordDialog(String adminPassword) async {
    final employees = widget.vm.employees;
    if (employees.isEmpty) return;

    String employeeId = employees.first.id;
    String dateIso = toIsoDate(DateTime.now());
    String correctionType = 'both';
    final cinCtrl = TextEditingController(text: '08:00');
    final coutCtrl = TextEditingController(text: '18:00');
    final lsCtrl = TextEditingController();
    final leCtrl = TextEditingController();
    final ssCtrl = TextEditingController();
    final seCtrl = TextEditingController();
    final notesCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text('Registro Manual de Ponto'),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: employeeId,
                    decoration: const InputDecoration(labelText: 'Funcionário'),
                    items: employees
                        .map((e) => DropdownMenuItem(
                              value: e.id,
                              child: Text(e.fullName),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setStateDialog(() => employeeId = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: DateTime.parse(dateIso),
                        firstDate: DateTime(2024),
                        lastDate: DateTime(2030),
                      );
                      if (picked != null) {
                        setStateDialog(() => dateIso = toIsoDate(picked));
                      }
                    },
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: Text('Data: ${formatBrDate(dateIso)}'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: correctionType,
                    decoration:
                        const InputDecoration(labelText: 'Tipo de Correção'),
                    items: const [
                      DropdownMenuItem(
                        value: 'clockInOnly',
                        child: Text('Apenas Entrada'),
                      ),
                      DropdownMenuItem(
                        value: 'clockOutOnly',
                        child: Text('Apenas Saída'),
                      ),
                      DropdownMenuItem(
                        value: 'both',
                        child: Text('Entrada e Saída'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setStateDialog(() => correctionType = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (correctionType != 'clockOutOnly')
                        Expanded(
                          child: TextField(
                            controller: cinCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Horário de Entrada (HH:mm)',
                            ),
                          ),
                        ),
                      if (correctionType == 'both') const SizedBox(width: 10),
                      if (correctionType != 'clockInOnly')
                        Expanded(
                          child: TextField(
                            controller: coutCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Horário de Saída (HH:mm)',
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Pausas (opcional)',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: lsCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Início Almoço'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: leCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Retorno Almoço'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: ssCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Início Lanche'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: seCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Retorno Lanche'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Observação (opcional)',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                String? clean(TextEditingController c) =>
                    c.text.trim().isEmpty ? null : c.text.trim();
                try {
                  await widget.vm.createManualRecord({
                    'adminPassword': adminPassword,
                    'employeeId': employeeId,
                    'date': dateIso,
                    'correctionType': correctionType,
                    'clockIn': clean(cinCtrl),
                    'clockOut': clean(coutCtrl),
                    'lunchStart': clean(lsCtrl),
                    'lunchEnd': clean(leCtrl),
                    'snackStart': clean(ssCtrl),
                    'snackEnd': clean(seCtrl),
                    'notes': clean(notesCtrl),
                  });
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(
                          content: Text(e.toString()),
                          backgroundColor: AppColors.red),
                    );
                  }
                }
              },
              child: const Text('Registrar'),
            ),
          ],
        ),
      ),
    );

    if (ok == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Registro manual salvo com sucesso.'),
          backgroundColor: AppColors.emerald,
        ),
      );
    }
  }

  Future<void> _openEditDialog(TimeRecord rec) async {
    final cinCtrl = TextEditingController(text: rec.clockIn ?? '');
    final coutCtrl = TextEditingController(text: rec.clockOut ?? '');
    final lsCtrl = TextEditingController(text: rec.lunchStart ?? '');
    final leCtrl = TextEditingController(text: rec.lunchEnd ?? '');
    final ssCtrl = TextEditingController(text: rec.snackStart ?? '');
    final seCtrl = TextEditingController(text: rec.snackEnd ?? '');
    final notesCtrl = TextEditingController(text: rec.notes ?? '');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Editar Registro de Ponto'),
            Text(
              '${rec.employeeName} • ${formatBrDate(rec.date)}',
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
          ],
        ),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: cinCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Entrada *'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: coutCtrl,
                        decoration: const InputDecoration(labelText: 'Saída'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: lsCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Início Almoço'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: leCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Retorno Almoço'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: ssCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Início Lanche'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: seCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Retorno Lanche'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Observação da Edição',
                    hintText: 'Motivo da correção...',
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              String? clean(TextEditingController c) =>
                  c.text.trim().isEmpty ? null : c.text.trim();
              try {
                await widget.vm.updateRecord(rec.id, {
                  'clockIn': cinCtrl.text.trim(),
                  'clockOut': clean(coutCtrl),
                  'lunchStart': clean(lsCtrl),
                  'lunchEnd': clean(leCtrl),
                  'snackStart': clean(ssCtrl),
                  'snackEnd': clean(seCtrl),
                  'notes': clean(notesCtrl),
                });
                if (ctx.mounted) Navigator.of(ctx).pop(true);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(
                        content: Text(e.toString()),
                        backgroundColor: AppColors.red),
                  );
                }
              }
            },
            child: const Text('Salvar Alterações'),
          ),
        ],
      ),
    );

    if (ok == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Registro atualizado.'),
          backgroundColor: AppColors.emerald,
        ),
      );
    }
  }

  Future<void> _confirmDelete(TimeRecord rec) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir Registro'),
        content: Text(
            'Deseja excluir o registro de ${rec.employeeName} em ${formatBrDate(rec.date)}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await widget.vm.deleteRecord(rec.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final records = widget.vm.records;
    final totalPages = (records.length / _pageSize).ceil().clamp(1, 9999);
    final safePage = _page.clamp(0, totalPages - 1);
    final start = safePage * _pageSize;
    final slice = records.skip(start).take(_pageSize).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Card(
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
                    'Registros de Ponto (${records.length})',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  ElevatedButton.icon(
                    onPressed: _openManualFlow,
                    icon: const Icon(Icons.edit_calendar, size: 18),
                    label: const Text('Corrigir Ponto Manual'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 220,
                    child: DropdownButtonFormField<String>(
                      initialValue: widget.vm.recordEmployeeFilter,
                      decoration:
                          const InputDecoration(labelText: 'Funcionário'),
                      items: [
                        const DropdownMenuItem(
                            value: 'all', child: Text('Todos os funcionários')),
                        ...widget.vm.employees.map((e) => DropdownMenuItem(
                              value: e.id,
                              child: Text(e.fullName),
                            )),
                      ],
                      onChanged: (v) async {
                        if (v == null) return;
                        widget.vm.recordEmployeeFilter = v;
                        _page = 0;
                        await widget.vm.loadRecords();
                      },
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: widget.vm.recordStartDate.isNotEmpty
                            ? DateTime.parse(widget.vm.recordStartDate)
                            : DateTime.now(),
                        firstDate: DateTime(2024),
                        lastDate: DateTime(2030),
                      );
                      if (picked != null) {
                        widget.vm.recordStartDate = toIsoDate(picked);
                        _page = 0;
                        await widget.vm.loadRecords();
                      }
                    },
                    icon: const Icon(Icons.date_range, size: 16),
                    label: Text(
                      widget.vm.recordStartDate.isEmpty
                          ? 'Data início'
                          : 'Início: ${formatBrDate(widget.vm.recordStartDate)}',
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: widget.vm.recordEndDate.isNotEmpty
                            ? DateTime.parse(widget.vm.recordEndDate)
                            : DateTime.now(),
                        firstDate: DateTime(2024),
                        lastDate: DateTime(2030),
                      );
                      if (picked != null) {
                        widget.vm.recordEndDate = toIsoDate(picked);
                        _page = 0;
                        await widget.vm.loadRecords();
                      }
                    },
                    icon: const Icon(Icons.date_range, size: 16),
                    label: Text(
                      widget.vm.recordEndDate.isEmpty
                          ? 'Data fim'
                          : 'Fim: ${formatBrDate(widget.vm.recordEndDate)}',
                    ),
                  ),
                  if (widget.vm.recordEmployeeFilter != 'all' ||
                      widget.vm.recordStartDate.isNotEmpty ||
                      widget.vm.recordEndDate.isNotEmpty)
                    TextButton(
                      onPressed: () async {
                        widget.vm.recordEmployeeFilter = 'all';
                        widget.vm.recordStartDate = '';
                        widget.vm.recordEndDate = '';
                        _page = 0;
                        await widget.vm.loadRecords();
                      },
                      child: const Text('Limpar filtros'),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Funcionário')),
                    DataColumn(label: Text('Data')),
                    DataColumn(label: Text('Entrada')),
                    DataColumn(label: Text('Almoço')),
                    DataColumn(label: Text('Retorno')),
                    DataColumn(label: Text('Lanche')),
                    DataColumn(label: Text('Retorno')),
                    DataColumn(label: Text('Saída')),
                    DataColumn(label: Text('Trabalhado')),
                    DataColumn(label: Text('Horas Extras')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Ações')),
                  ],
                  rows: slice.map((r) {
                    return DataRow(
                      cells: [
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(r.employeeName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)),
                              if (r.isManual) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.blueSoft,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    'Manual',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.blue,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        DataCell(Text(formatBrDate(r.date))),
                        DataCell(Text(r.clockIn ?? '-')),
                        DataCell(Text(r.lunchStart ?? '-')),
                        DataCell(Text(r.lunchEnd ?? '-')),
                        DataCell(Text(r.snackStart ?? '-')),
                        DataCell(Text(r.snackEnd ?? '-')),
                        DataCell(Text(r.clockOut ?? '-')),
                        DataCell(Text(formatMinutesPt(r.workedMinutes))),
                        DataCell(
                          Text(
                            r.overtimeMinutes > 0
                                ? '+ ${formatMinutesPt(r.overtimeMinutes)}'
                                : '-',
                            style: TextStyle(
                              color: r.overtimeMinutes > 0
                                  ? AppColors.emerald
                                  : AppColors.textMuted,
                              fontWeight: r.overtimeMinutes > 0
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: r.isConcluded
                                      ? AppColors.emeraldSoft
                                      : AppColors.amberSoft,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  r.isConcluded ? 'Concluído' : 'Em aberto',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: r.isConcluded
                                        ? AppColors.emerald
                                        : AppColors.amber,
                                  ),
                                ),
                              ),
                              if (r.facialVerified) ...[
                                const SizedBox(width: 6),
                                Tooltip(
                                  message: r.facialScore != null
                                      ? 'Facial verificada (${r.facialScore}%)'
                                      : 'Facial verificada',
                                  child: const Icon(
                                    Icons.verified_user,
                                    size: 16,
                                    color: AppColors.emerald,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Editar',
                                icon: const Icon(Icons.edit_outlined,
                                    color: AppColors.blue, size: 19),
                                onPressed: () => _openEditDialog(r),
                              ),
                              IconButton(
                                tooltip: 'Excluir',
                                icon: const Icon(Icons.delete_outline,
                                    color: AppColors.red, size: 19),
                                onPressed: () => _confirmDelete(r),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text('Página ${safePage + 1} de $totalPages'),
                  const SizedBox(width: 12),
                  IconButton(
                    onPressed: safePage > 0
                        ? () => setState(() => _page = safePage - 1)
                        : null,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  IconButton(
                    onPressed: safePage < totalPages - 1
                        ? () => setState(() => _page = safePage + 1)
                        : null,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
