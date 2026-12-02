import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../../domain/models/schedule_assignment.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../view_models/admin_view_model.dart';

class AssignmentsTab extends StatefulWidget {
  const AssignmentsTab({super.key, required this.vm});

  final AdminViewModel vm;

  @override
  State<AssignmentsTab> createState() => _AssignmentsTabState();
}

class _AssignmentsTabState extends State<AssignmentsTab> {
  DateTime _currentMonth =
      DateTime(DateTime.now().year, DateTime.now().month, 1);

  Future<void> _openCreateAssignmentDialog() async {
    if (widget.vm.employees.isEmpty || widget.vm.schedules.isEmpty) return;

    String employeeId = widget.vm.employees.first.id;
    String scheduleId = widget.vm.schedules.first.id;
    String recurrence = 'weekly';
    String startDate = toIsoDate(DateTime.now());
    String? endDate;
    final notesCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text('Atribuir Escala a Funcionário'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: employeeId,
                    decoration:
                        const InputDecoration(labelText: 'Funcionário *'),
                    items: widget.vm.employees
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
                  DropdownButtonFormField<String>(
                    initialValue: scheduleId,
                    decoration: const InputDecoration(
                        labelText: 'Escala de Trabalho *'),
                    items: widget.vm.schedules
                        .map((s) => DropdownMenuItem(
                              value: s.id,
                              child: Text(s.name),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setStateDialog(() => scheduleId = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: recurrence,
                    decoration:
                        const InputDecoration(labelText: 'Recorrência *'),
                    items: const [
                      DropdownMenuItem(
                          value: 'once', child: Text('Apenas uma vez')),
                      DropdownMenuItem(value: 'weekly', child: Text('Semanal')),
                      DropdownMenuItem(
                          value: 'biweekly', child: Text('Quinzenal')),
                      DropdownMenuItem(value: 'monthly', child: Text('Mensal')),
                    ],
                    onChanged: (v) {
                      if (v != null) setStateDialog(() => recurrence = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: DateTime.parse(startDate),
                        firstDate: DateTime(2024),
                        lastDate: DateTime(2030),
                      );
                      if (picked != null) {
                        setStateDialog(() => startDate = toIsoDate(picked));
                      }
                    },
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: Text('Data Início *: ${formatBrDate(startDate)}'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: DateTime.parse(endDate ?? startDate),
                        firstDate: DateTime(2024),
                        lastDate: DateTime(2030),
                      );
                      if (picked != null) {
                        setStateDialog(() => endDate = toIsoDate(picked));
                      }
                    },
                    icon: const Icon(Icons.event, size: 16),
                    label: Text(
                      endDate == null
                          ? 'Data Fim (opcional)'
                          : 'Data Fim: ${formatBrDate(endDate!)}',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Observações',
                      hintText: 'Observações sobre esta escala...',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                await widget.vm.createAssignment({
                  'employeeId': employeeId,
                  'workScheduleId': scheduleId,
                  'recurrence': recurrence,
                  'startDate': startDate,
                  'endDate': endDate,
                  'notes': notesCtrl.text.trim().isEmpty
                      ? null
                      : notesCtrl.text.trim(),
                });
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('Criar Atribuição'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openCopyWeekDialog() async {
    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    String sourceMonday = toIsoDate(monday);
    String targetMonday = toIsoDate(monday.add(const Duration(days: 7)));

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text('Copiar Escalas entre Semanas'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: DateTime.parse(sourceMonday),
                      firstDate: DateTime(2024),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) {
                      setStateDialog(() => sourceMonday = toIsoDate(picked));
                    }
                  },
                  icon: const Icon(Icons.date_range, size: 16),
                  label: Text(
                      'Semana Origem (Segunda) *: ${formatBrDate(sourceMonday)}'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: DateTime.parse(targetMonday),
                      firstDate: DateTime(2024),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) {
                      setStateDialog(() => targetMonday = toIsoDate(picked));
                    }
                  },
                  icon: const Icon(Icons.date_range, size: 16),
                  label: Text(
                      'Semana Destino (Segunda) *: ${formatBrDate(targetMonday)}'),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.amberSoft,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Atenção: Todas as escalas da semana origem serão copiadas para a semana destino.',
                    style: TextStyle(fontSize: 12, color: AppColors.amber),
                  ),
                ),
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
                final copied = await widget.vm.copyWeekAssignments(
                  sourceMonday: sourceMonday,
                  targetMonday: targetMonday,
                );
                if (ctx.mounted) Navigator.of(ctx).pop();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('$copied escala(s) copiada(s).'),
                      backgroundColor: AppColors.emerald,
                    ),
                  );
                }
              },
              child: const Text('Copiar Escalas'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openDayModal(DateTime dt, List<ScheduleAssignment> items) async {
    final title = DateFormat("dd 'de' MMMM 'de' yyyy", 'pt_BR').format(dt);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Escalas de $title'),
        content: SizedBox(
          width: 420,
          child: items.isEmpty
              ? const Text(
                  'Nenhuma escala atribuída para este dia',
                  style: TextStyle(color: AppColors.textMuted),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: items
                      .map(
                        (a) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            '${a.employeeName} • ${a.workScheduleName}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            'Recorrência: ${recurrenceLabel(a.recurrence)}${a.notes != null ? ' • ${a.notes}' : ''}',
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: AppColors.red),
                            onPressed: () async {
                              await widget.vm.deleteAssignment(a.id);
                              if (ctx.mounted) Navigator.of(ctx).pop();
                            },
                          ),
                        ),
                      )
                      .toList(),
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final monthTitle = DateFormat('MMMM yyyy', 'pt_BR').format(_currentMonth);
    final daysInMonth =
        DateUtils.getDaysInMonth(_currentMonth.year, _currentMonth.month);
    final leadingBlanks = _currentMonth.weekday % 7;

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
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Calendário de Escalas',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                      Text(
                        'Visualize e gerencie as escalas de todos os funcionários',
                        style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      ElevatedButton.icon(
                        onPressed: _openCreateAssignmentDialog,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Nova Atribuição'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _openCopyWeekDialog,
                        icon: const Icon(Icons.copy, size: 16),
                        label: const Text('Copiar Semana'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text(
                    monthTitle[0].toUpperCase() + monthTitle.substring(1),
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => setState(() => _currentMonth = DateTime(
                        _currentMonth.year, _currentMonth.month - 1, 1)),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  OutlinedButton(
                    onPressed: () => setState(() => _currentMonth = DateTime(
                        DateTime.now().year, DateTime.now().month, 1)),
                    child: const Text('Hoje'),
                  ),
                  IconButton(
                    onPressed: () => setState(() => _currentMonth = DateTime(
                        _currentMonth.year, _currentMonth.month + 1, 1)),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Row(
                children: [
                  _CalHeader('Dom'),
                  _CalHeader('Seg'),
                  _CalHeader('Ter'),
                  _CalHeader('Qua'),
                  _CalHeader('Qui'),
                  _CalHeader('Sex'),
                  _CalHeader('Sáb'),
                ],
              ),
              const SizedBox(height: 6),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  childAspectRatio: 1.35,
                ),
                itemCount: leadingBlanks + daysInMonth,
                itemBuilder: (context, index) {
                  if (index < leadingBlanks) return const SizedBox.shrink();
                  final dayNum = index - leadingBlanks + 1;
                  final dt = DateTime(
                      _currentMonth.year, _currentMonth.month, dayNum);
                  final iso = toIsoDate(dt);
                  final matches = widget.vm.assignments
                      .where((a) => a.coversDate(iso))
                      .toList();

                  return InkWell(
                    onTap: () => _openDayModal(dt, matches),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: matches.isNotEmpty
                            ? AppColors.emeraldSoft
                            : Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$dayNum',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 13),
                          ),
                          if (matches.isNotEmpty) ...[
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.emerald,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${matches.length} escala(s)',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CalHeader extends StatelessWidget {
  const _CalHeader(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Center(
        child: Text(
          label,
          style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.textMuted),
        ),
      ),
    );
  }
}
