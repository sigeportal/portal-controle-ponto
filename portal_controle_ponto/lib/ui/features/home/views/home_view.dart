import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/employee_portal_repository.dart';
import '../../../../domain/models/dashboard_models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/facial_capture_dialog.dart';
import '../../../core/widgets/kpi_card.dart';
import '../view_models/home_view_model.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  late final HomeViewModel _vm;
  late Timer _clockTimer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _vm = HomeViewModel(repository: context.read<EmployeePortalRepository>());
    _vm.load();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    _vm.dispose();
    super.dispose();
  }

  Future<void> _handlePunch(String action) async {
    final label = punchActionLabel(action);
    final res = await FacialCaptureDialog.show(
      context,
      title: 'Verificação Facial • $label',
      buttonLabel: 'Confirmar $label',
      onCaptured: (capture) async {
        final punchResult = await _vm.registerPunch(
          action: action,
          imageBase64: capture.imageBase64,
        );
        return '$label registrado! (Similaridade ${punchResult.verificationScore}%)';
      },
    );

    if (res != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res),
          backgroundColor: AppColors.emerald,
        ),
      );
    }
  }

  Future<void> _openCompensationDialog(int bankMinutes) async {
    final hoursCtrl = TextEditingController(text: '1.0');
    final reasonCtrl = TextEditingController();
    DateTime selectedDate = DateTime.now();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text('Solicitar Compensação'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Saldo disponível: ${formatMinutesPt(bankMinutes)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.emerald,
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: selectedDate,
                      firstDate: DateTime(2025),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) {
                      setStateDialog(() => selectedDate = picked);
                    }
                  },
                  icon: const Icon(Icons.calendar_today, size: 16),
                  label: Text('Data: ${formatBrDate(toIsoDate(selectedDate))}'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: hoursCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Quantidade de horas (ex: 1.5)',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Motivo',
                    hintText: 'Ex: Consulta médica / saída antecipada',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                final hrs = double.tryParse(hoursCtrl.text.replaceAll(',', '.')) ?? 0;
                if (hrs <= 0 || reasonCtrl.text.trim().length < 3) {
                  return;
                }
                try {
                  await _vm.submitCompensation(
                    date: toIsoDate(selectedDate),
                    hours: hrs,
                    reason: reasonCtrl.text.trim(),
                  );
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(
                        content: Text(e.toString()),
                        backgroundColor: AppColors.red,
                      ),
                    );
                  }
                }
              },
              child: const Text('Enviar Solicitação'),
            ),
          ],
        ),
      ),
    );

    if (ok == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Solicitação enviada para aprovação.'),
          backgroundColor: AppColors.emerald,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthRepository>().currentUser;

    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        final dash = _vm.dashboard;
        final notifications = <String>[
          if (dash?.todayRecord?.status == 'open') 'Ponto de hoje em aberto',
          if (dash != null && !dash.user.hasFaceEnrolled)
            'Rosto ainda não cadastrado — procure o Administrador',
        ];

        return AppShell(
          currentRoute: '/home',
          notificationLines: notifications,
          body: _vm.isLoading && dash == null
              ? const Center(child: CircularProgressIndicator())
              : _vm.error != null && dash == null
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_vm.error!, style: const TextStyle(color: AppColors.red)),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: _vm.load,
                            child: const Text('Tentar novamente'),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _vm.load,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(20),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1180),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildHeader(user?.fullName ?? dash?.user.fullName ?? ''),
                                const SizedBox(height: 20),
                                if (dash != null) ...[
                                  _buildPunchCard(dash),
                                  const SizedBox(height: 16),
                                  _buildBankHoursCard(dash),
                                  const SizedBox(height: 16),
                                  _buildKpisGrid(dash),
                                  const SizedBox(height: 20),
                                  _buildRequestsSection(dash),
                                  const SizedBox(height: 20),
                                  _buildRecentRecordsSection(dash),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
        );
      },
    );
  }

  Widget _buildHeader(String name) {
    final timeStr = DateFormat('HH:mm:ss').format(_now);
    final dateStr = DateFormat("EEEE, dd 'de' MMMM 'de' yyyy", 'pt_BR').format(_now);

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth > 640;
        final greeting = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Olá, $name!',
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Gerencie seu ponto de trabalho',
              style: TextStyle(color: AppColors.textMuted, fontSize: 14),
            ),
          ],
        );

        final clockBox = Column(
          crossAxisAlignment:
              wide ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              timeStr,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            Text(
              dateStr,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
          ],
        );

        if (wide) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [greeting, clockBox],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [greeting, const SizedBox(height: 12), clockBox],
        );
      },
    );
  }

  Widget _buildPunchCard(EmployeeDashboard dash) {
    final hasFace = dash.user.hasFaceEnrolled;
    final rec = dash.todayRecord;
    final actions = dash.availableActions;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (rec != null) ...[
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  _ChipInfo('Entrada', rec.clockIn ?? '-'),
                  _ChipInfo('Almoço', rec.lunchStart ?? '-'),
                  _ChipInfo('Retorno', rec.lunchEnd ?? '-'),
                  _ChipInfo('Lanche', rec.snackStart ?? '-'),
                  _ChipInfo('Retorno', rec.snackEnd ?? '-'),
                  _ChipInfo('Saída', rec.clockOut ?? '-'),
                ],
              ),
              const SizedBox(height: 16),
            ],
            if (actions.isEmpty)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.emeraldSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle, color: AppColors.emerald),
                    SizedBox(width: 8),
                    Text(
                      'Jornada de hoje concluída.',
                      style: TextStyle(
                        color: AppColors.emerald,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              )
            else
              Wrap(
                spacing: 12,
                runSpacing: 10,
                children: actions.map((action) {
                  final isPrimary = action == 'clockIn' ||
                      action == 'lunchEnd' ||
                      action == 'snackEnd';
                  final isExit = action == 'clockOut';
                  final bg = isExit
                      ? AppColors.navy
                      : isPrimary
                          ? AppColors.emerald
                          : AppColors.amber;

                  return SizedBox(
                    width: actions.length == 1 ? double.infinity : 220,
                    height: 50,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: bg),
                      onPressed: hasFace ? () => _handlePunch(action) : null,
                      icon: Icon(_actionIcon(action)),
                      label: Text(punchActionLabel(action)),
                    ),
                  );
                }).toList(),
              ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  hasFace ? Icons.verified_user : Icons.warning_amber_rounded,
                  size: 16,
                  color: hasFace ? AppColors.emerald : AppColors.amber,
                ),
                const SizedBox(width: 6),
                Text(
                  hasFace
                      ? 'Reconhecimento facial ativo'
                      : 'Rosto não cadastrado — solicite o cadastro ao administrador',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: hasFace ? AppColors.emerald : AppColors.amber,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  IconData _actionIcon(String action) {
    switch (action) {
      case 'clockIn':
        return Icons.login;
      case 'lunchStart':
      case 'lunchEnd':
        return Icons.restaurant;
      case 'snackStart':
      case 'snackEnd':
        return Icons.coffee;
      case 'clockOut':
        return Icons.logout;
      default:
        return Icons.fingerprint;
    }
  }

  Widget _buildBankHoursCard(EmployeeDashboard dash) {
    final balance = dash.bankHoursMinutes;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.emeraldSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.account_balance_wallet_outlined,
                color: AppColors.emerald,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Banco de Horas',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    formatMinutesPt(balance),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    balance > 0 ? 'Saldo positivo disponível' : 'Saldo zerado',
                    style: TextStyle(
                      fontSize: 12,
                      color: balance > 0 ? AppColors.emerald : AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKpisGrid(EmployeeDashboard dash) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth > 900
            ? 4
            : constraints.maxWidth > 540
                ? 2
                : 1;
        final itemWidth =
            (constraints.maxWidth - (cols - 1) * 12) / cols;

        final cards = [
          KpiCard(
            title: 'Hoje',
            value: formatMinutesPt(dash.todayWorkedMinutes),
            icon: Icons.today,
            iconColor: AppColors.blue,
            iconBgColor: AppColors.blueSoft,
          ),
          KpiCard(
            title: 'Esta Semana',
            value: formatMinutesPt(dash.weekWorkedMinutes),
            icon: Icons.date_range,
            iconColor: AppColors.emerald,
            iconBgColor: AppColors.emeraldSoft,
          ),
          KpiCard(
            title: 'Este Mês',
            value: formatMinutesPt(dash.monthWorkedMinutes),
            icon: Icons.calendar_month,
            iconColor: AppColors.purple,
            iconBgColor: AppColors.purpleSoft,
          ),
          KpiCard(
            title: 'Horas Extras (Mês)',
            value: formatMinutesPt(dash.monthOvertimeMinutes),
            subtitle: formatCurrencyBrl(dash.monthOvertimeValue),
            icon: Icons.trending_up,
            iconColor: AppColors.amber,
            iconBgColor: AppColors.amberSoft,
          ),
        ];

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: cards
              .map((c) => SizedBox(width: itemWidth, child: c))
              .toList(),
        );
      },
    );
  }

  Widget _buildRequestsSection(EmployeeDashboard dash) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Minhas Solicitações',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                ElevatedButton.icon(
                  onPressed: dash.bankHoursMinutes > 0
                      ? () => _openCompensationDialog(dash.bankHoursMinutes)
                      : null,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Solicitar Compensação'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (dash.compensationRequests.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  'Nenhuma solicitação encontrada',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textMuted),
                ),
              )
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Data')),
                    DataColumn(label: Text('Horas')),
                    DataColumn(label: Text('Motivo')),
                    DataColumn(label: Text('Status')),
                  ],
                  rows: dash.compensationRequests
                      .map(
                        (r) => DataRow(
                          cells: [
                            DataCell(Text(formatBrDate(r.date))),
                            DataCell(Text('${r.hours}h')),
                            DataCell(Text(r.reason)),
                            DataCell(Text(compensationStatusLabel(r.status))),
                          ],
                        ),
                      )
                      .toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentRecordsSection(EmployeeDashboard dash) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Últimos Registros',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            if (dash.recentRecords.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  'Nenhum registro encontrado',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textMuted),
                ),
              )
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [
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
                  ],
                  rows: dash.recentRecords.map((r) {
                    return DataRow(
                      cells: [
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
                                  horizontal: 8,
                                  vertical: 3,
                                ),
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
                      ],
                    );
                  }).toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ChipInfo extends StatelessWidget {
  const _ChipInfo(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.slateBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        '$label: $value',
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}
