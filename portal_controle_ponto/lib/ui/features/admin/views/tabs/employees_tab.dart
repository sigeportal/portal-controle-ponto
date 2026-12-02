import 'package:flutter/material.dart';
import '../../../../../domain/models/employee.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/facial_capture_dialog.dart';
import '../../view_models/admin_view_model.dart';

class EmployeesTab extends StatelessWidget {
  const EmployeesTab({super.key, required this.vm});

  final AdminViewModel vm;

  Future<void> _openCreateDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final userCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final salaryCtrl = TextEditingController();
    final hoursCtrl = TextEditingController(text: '44');
    String role = 'employee';
    bool obscure = true;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text('Novo Funcionário'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Nome Completo'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: userCtrl,
                    decoration: const InputDecoration(labelText: 'Login'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: passCtrl,
                    obscureText: obscure,
                    decoration: InputDecoration(
                      labelText: 'Senha',
                      suffixIcon: IconButton(
                        onPressed: () =>
                            setStateDialog(() => obscure = !obscure),
                        icon: Icon(obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: salaryCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Salário Base Mensal (R\$) (opcional)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: hoursCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Carga Horária Semanal (horas)',
                      helperText: 'Padrão CLT: 44 horas semanais',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: role,
                    decoration:
                        const InputDecoration(labelText: 'Tipo de Acesso'),
                    items: const [
                      DropdownMenuItem(
                          value: 'employee', child: Text('Funcionário')),
                      DropdownMenuItem(
                          value: 'admin', child: Text('Administrador')),
                    ],
                    onChanged: (v) {
                      if (v != null) setStateDialog(() => role = v);
                    },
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
                try {
                  await vm.createEmployee({
                    'fullName': nameCtrl.text.trim(),
                    'username': userCtrl.text.trim(),
                    'password': passCtrl.text,
                    'monthlySalary':
                        double.tryParse(salaryCtrl.text.replaceAll(',', '.')) ??
                            0,
                    'weeklyHours':
                        double.tryParse(hoursCtrl.text.replaceAll(',', '.')) ??
                            44,
                    'role': role,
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
              child: const Text('Cadastrar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openEditDialog(BuildContext context, Employee emp) async {
    final nameCtrl = TextEditingController(text: emp.fullName);
    final userCtrl = TextEditingController(text: emp.username);
    final passCtrl = TextEditingController();
    final salaryCtrl =
        TextEditingController(text: emp.monthlySalary.toStringAsFixed(0));
    final hoursCtrl =
        TextEditingController(text: emp.weeklyHours.toStringAsFixed(0));
    String role = emp.role;
    bool active = emp.active;
    bool hasFace = emp.hasFaceEnrolled;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) {
          final sal =
              double.tryParse(salaryCtrl.text.replaceAll(',', '.')) ?? 0;
          final hrs =
              double.tryParse(hoursCtrl.text.replaceAll(',', '.')) ?? 44;
          final rates = EmployeeRates.compute(sal, hrs);

          return AlertDialog(
            title: Text('Editar Funcionário • ${emp.fullName}'),
            content: SizedBox(
              width: 480,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Informações Básicas',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    TextField(
                      controller: nameCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Nome Completo'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: userCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Username (login)'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: passCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Nova Senha (deixe em branco para manter)',
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: role,
                      decoration:
                          const InputDecoration(labelText: 'Tipo de Acesso'),
                      items: const [
                        DropdownMenuItem(
                            value: 'employee', child: Text('Funcionário')),
                        DropdownMenuItem(
                            value: 'admin', child: Text('Administrador')),
                      ],
                      onChanged: (v) {
                        if (v != null) setStateDialog(() => role = v);
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Funcionário ativo no sistema'),
                      value: active,
                      onChanged: (v) => setStateDialog(() => active = v),
                    ),
                    const Divider(height: 24),
                    const Text('Reconhecimento Facial',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: hasFace
                            ? AppColors.emeraldSoft
                            : AppColors.amberSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            hasFace ? Icons.verified_user : Icons.face,
                            color:
                                hasFace ? AppColors.emerald : AppColors.amber,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  hasFace
                                      ? 'Rosto cadastrado'
                                      : 'Rosto não cadastrado',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700),
                                ),
                                const Text(
                                  'A identidade é conferida a cada batida de ponto',
                                  style: TextStyle(
                                      fontSize: 12, color: AppColors.textMuted),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            onPressed: () async {
                              final res = await FacialCaptureDialog.show(
                                ctx,
                                title: 'Cadastrar reconhecimento facial',
                                buttonLabel: 'Capturar foto de referência',
                                onCaptured: (capture) async {
                                  await vm.enrollFace(
                                    employeeId: emp.id,
                                    imageBase64: capture.imageBase64,
                                    thumbnailBase64: capture.thumbnailBase64,
                                  );
                                  return 'Rosto cadastrado com sucesso!';
                                },
                              );
                              if (res != null && ctx.mounted) {
                                setStateDialog(() => hasFace = true);
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  SnackBar(
                                    content: Text(res),
                                    backgroundColor: AppColors.emerald,
                                  ),
                                );
                              }
                            },
                            child: Text(hasFace ? 'Recadastrar' : 'Cadastrar'),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 24),
                    const Text('Configurações Financeiras',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: salaryCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                                labelText: 'Salário Mensal (R\$)'),
                            onChanged: (_) => setStateDialog(() {}),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: hoursCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Carga Horária Semanal'),
                            onChanged: (_) => setStateDialog(() {}),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.slateBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Cálculo de Hora Extra',
                            style: TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 12),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Valor hora normal: ${formatCurrencyBrl(rates.normalHourlyRate)}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          Text(
                            'Hora extra +50%: ${formatCurrencyBrl(rates.overtime50Rate)}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          Text(
                            'Hora extra +100%: ${formatCurrencyBrl(rates.overtime100Rate)}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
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
                  try {
                    await vm.updateEmployee(emp.id, {
                      'fullName': nameCtrl.text.trim(),
                      'username': userCtrl.text.trim(),
                      if (passCtrl.text.trim().isNotEmpty)
                        'password': passCtrl.text.trim(),
                      'role': role,
                      'active': active,
                      'monthlySalary': double.tryParse(
                              salaryCtrl.text.replaceAll(',', '.')) ??
                          0,
                      'weeklyHours': double.tryParse(
                              hoursCtrl.text.replaceAll(',', '.')) ??
                          44,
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
                child: const Text('Salvar'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openScheduleDialog(BuildContext context, Employee emp) async {
    String? selectedSchedule = emp.workScheduleId;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text('Atribuir Horário de Trabalho'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Funcionário: ${emp.fullName}',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  initialValue: selectedSchedule,
                  decoration:
                      const InputDecoration(labelText: 'Horário de Trabalho'),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Sem horário fixo (usa padrão da empresa)'),
                    ),
                    ...vm.schedules.map((s) => DropdownMenuItem<String?>(
                          value: s.id,
                          child: Text(s.name),
                        )),
                  ],
                  onChanged: (v) => setStateDialog(() => selectedSchedule = v),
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
                await vm.assignSchedule(emp.id, selectedSchedule);
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('Atribuir'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Employee emp) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir Funcionário'),
        content: Text('Deseja realmente excluir ${emp.fullName}?'),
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
      try {
        await vm.deleteEmployee(emp.id);
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString()), backgroundColor: AppColors.red),
          );
        }
      }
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
              Text(
                'Funcionários (${vm.employees.length})',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              ElevatedButton.icon(
                onPressed: () => _openCreateDialog(context),
                icon: const Icon(Icons.person_add_alt_1, size: 18),
                label: const Text('Novo Funcionário'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth > 900
                  ? 3
                  : constraints.maxWidth > 580
                      ? 2
                      : 1;
              final w = (constraints.maxWidth - (cols - 1) * 14) / cols;

              return Wrap(
                spacing: 14,
                runSpacing: 14,
                children: vm.employees.map((emp) {
                  return SizedBox(
                    width: w,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: AppColors.emeraldSoft,
                                  foregroundColor: AppColors.emerald,
                                  child: Text(
                                    emp.fullName.isNotEmpty
                                        ? emp.fullName[0].toUpperCase()
                                        : 'F',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        emp.fullName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 16,
                                        ),
                                      ),
                                      Text(
                                        '@${emp.username}',
                                        style: const TextStyle(
                                            color: AppColors.textMuted,
                                            fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                _StatusBadge(
                                  emp.active ? 'Ativo' : 'Inativo',
                                  emp.active
                                      ? AppColors.emerald
                                      : AppColors.red,
                                  emp.active
                                      ? AppColors.emeraldSoft
                                      : AppColors.redSoft,
                                ),
                                _StatusBadge(
                                  emp.isAdmin ? 'Admin' : 'Funcionário',
                                  AppColors.blue,
                                  AppColors.blueSoft,
                                ),
                                _StatusBadge(
                                  emp.hasFaceEnrolled
                                      ? 'Facial OK'
                                      : 'Sem facial',
                                  emp.hasFaceEnrolled
                                      ? AppColors.emerald
                                      : AppColors.amber,
                                  emp.hasFaceEnrolled
                                      ? AppColors.emeraldSoft
                                      : AppColors.amberSoft,
                                ),
                              ],
                            ),
                            const Divider(height: 20),
                            _InfoRow('Salário',
                                formatCurrencyBrl(emp.monthlySalary)),
                            _InfoRow('Carga Horária',
                                '${emp.weeklyHours.toStringAsFixed(0)}h/sem'),
                            _InfoRow('Horário',
                                emp.workScheduleName ?? 'Padrão empresa'),
                            _InfoRow('Horas (Mês)',
                                formatMinutesPt(emp.monthWorkedMinutes)),
                            _InfoRow('H.E. (Mês)',
                                formatMinutesPt(emp.monthOvertimeMinutes)),
                            _InfoRow('Valor H.E.',
                                formatCurrencyBrl(emp.monthOvertimeValue)),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () =>
                                        _openEditDialog(context, emp),
                                    child: const Text('Editar'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () =>
                                        _openScheduleDialog(context, emp),
                                    child: const Text('Horário'),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                IconButton(
                                  tooltip: 'Excluir',
                                  onPressed: () => _confirmDelete(context, emp),
                                  icon: const Icon(Icons.delete_outline,
                                      color: AppColors.red),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge(this.text, this.fg, this.bg);

  final String text;
  final Color fg;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
          Text(value,
              style:
                  const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
        ],
      ),
    );
  }
}
