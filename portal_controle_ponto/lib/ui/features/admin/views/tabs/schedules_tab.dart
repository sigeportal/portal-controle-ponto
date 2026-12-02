import 'package:flutter/material.dart';
import '../../../../../domain/models/work_schedule.dart';
import '../../../../core/theme/app_theme.dart';
import '../../view_models/admin_view_model.dart';

class SchedulesTab extends StatelessWidget {
  const SchedulesTab({super.key, required this.vm});

  final AdminViewModel vm;

  Future<void> _openScheduleModal(
    BuildContext context, [
    WorkSchedule? existing,
  ]) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final days = <String, DaySchedule>{};
    for (final k in orderedDayKeys) {
      days[k] = existing?.days[k] ??
          DaySchedule(
            enabled: k != 'sunday',
            startTime: '08:00',
            endTime: k == 'saturday' ? '12:00' : '18:00',
            lunchMinutes: k == 'saturday' || k == 'sunday' ? 0 : 60,
          );
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: Text(
            existing == null ? 'Nova Escala Semanal' : 'Editar Escala Semanal',
          ),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nome da Escala',
                      hintText: 'Ex: Comercial, Turno A, Meio Período',
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Domingos e feriados têm acréscimo de 100% sobre o valor-hora.',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 10),
                  ...orderedDayKeys.map((k) {
                    final cfg = days[k]!;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Switch(
                                  value: cfg.enabled,
                                  onChanged: (v) {
                                    setStateDialog(() {
                                      days[k] = cfg.copyWith(enabled: v);
                                    });
                                  },
                                ),
                                Text(
                                  dayLabelsPt[k] ?? k,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600),
                                ),
                                if (k == 'saturday') ...[
                                  const SizedBox(width: 8),
                                  const Text(
                                    '(Horas extras +50%)',
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textMuted),
                                  ),
                                ],
                              ],
                            ),
                            if (cfg.enabled)
                              Row(
                                children: [
                                  Expanded(
                                    child: TextFormField(
                                      initialValue: cfg.startTime ?? '08:00',
                                      decoration: const InputDecoration(
                                          labelText: 'Entrada'),
                                      onChanged: (v) =>
                                          days[k] = days[k]!.copyWith(startTime: v),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextFormField(
                                      initialValue: cfg.endTime ?? '18:00',
                                      decoration: const InputDecoration(
                                          labelText: 'Saída'),
                                      onChanged: (v) =>
                                          days[k] = days[k]!.copyWith(endTime: v),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextFormField(
                                      initialValue: '${cfg.lunchMinutes}',
                                      keyboardType: TextInputType.number,
                                      decoration: const InputDecoration(
                                          labelText: 'Almoço (min)'),
                                      onChanged: (v) => days[k] = days[k]!
                                          .copyWith(
                                              lunchMinutes:
                                                  int.tryParse(v) ?? 0),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    );
                  }),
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
                try {
                  await vm.saveSchedule(existing?.id, {
                    'name': nameCtrl.text.trim(),
                    'days': days.map((k, v) => MapEntry(k, v.toJson())),
                  });
                  if (ctx.mounted) Navigator.of(ctx).pop();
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
              child: const Text('Salvar Escala'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WorkSchedule sched) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir Horário'),
        content: Text('Deseja excluir o horário "${sched.name}"?'),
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
      await vm.deleteSchedule(sched.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Horários de Trabalho',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              ElevatedButton.icon(
                onPressed: () => _openScheduleModal(context),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Novo Horário'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (vm.schedules.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Nenhum horário cadastrado.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textMuted),
                ),
              ),
            )
          else
            Wrap(
              spacing: 14,
              runSpacing: 14,
              children: vm.schedules.map((s) {
                return SizedBox(
                  width: 380,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.schedule,
                                  color: AppColors.emerald),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  s.name,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Chip(
                                label: Text(
                                  '${s.assignedEmployeesCount} funcionário(s)',
                                  style: const TextStyle(fontSize: 11),
                                ),
                                backgroundColor: AppColors.slateBg,
                              ),
                            ],
                          ),
                          const Divider(height: 18),
                          ...orderedDayKeys.map((k) {
                            final d = s.days[k]!;
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(dayLabelsPt[k] ?? k,
                                      style: const TextStyle(fontSize: 12)),
                                  Text(
                                    d.enabled
                                        ? '${d.startTime ?? '-'} - ${d.endTime ?? '-'} (${d.lunchMinutes}m)'
                                        : 'Folga',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: d.enabled
                                          ? AppColors.textPrimary
                                          : AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              OutlinedButton(
                                onPressed: () => _openScheduleModal(context, s),
                                child: const Text('Editar'),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.red),
                                onPressed: () => _confirmDelete(context, s),
                                child: const Text('Excluir'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}
