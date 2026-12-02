import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../data/repositories/admin_repository.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/kpi_card.dart';
import '../view_models/admin_view_model.dart';
import 'tabs/assignments_tab.dart';
import 'tabs/bank_hours_tab.dart';
import 'tabs/employees_tab.dart';
import 'tabs/records_tab.dart';
import 'tabs/reports_tab.dart';
import 'tabs/schedules_tab.dart';
import 'tabs/settings_tab.dart';

class AdminView extends StatefulWidget {
  const AdminView({super.key});

  @override
  State<AdminView> createState() => _AdminViewState();
}

class _AdminViewState extends State<AdminView> with SingleTickerProviderStateMixin {
  late final AdminViewModel _vm;
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _vm = AdminViewModel(repository: context.read<AdminRepository>());
    _tabController = TabController(length: 7, vsync: this);
    _vm.loadAll();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        final ov = _vm.overview;
        final notifications = <String>[
          if (ov != null && ov.openTodayCount > 0)
            '${ov.openTodayCount} registro(s) em aberto hoje',
          if (ov != null && ov.pendingRequestsCount > 0)
            '${ov.pendingRequestsCount} solicitação(ões) de banco de horas pendente(s)',
        ];

        return AppShell(
          currentRoute: '/admin',
          notificationLines: notifications,
          body: _vm.isLoading && ov == null
              ? const Center(child: CircularProgressIndicator())
              : _vm.error != null && ov == null
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_vm.error!,
                              style: const TextStyle(color: AppColors.red)),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: _vm.loadAll,
                            child: const Text('Recarregar'),
                          ),
                        ],
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          color: Colors.white,
                          padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 1280),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      const Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Painel Administrativo',
                                              style: TextStyle(
                                                fontSize: 24,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            SizedBox(height: 2),
                                            Text(
                                              'Gerencie funcionários e configurações',
                                              style: TextStyle(
                                                color: AppColors.textMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Atualizar dados',
                                        onPressed: _vm.loadAll,
                                        icon: const Icon(Icons.refresh),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  if (ov != null) _buildOverviewKpis(ov),
                                  const SizedBox(height: 12),
                                  TabBar(
                                    controller: _tabController,
                                    isScrollable: true,
                                    tabAlignment: TabAlignment.start,
                                    labelColor: AppColors.emerald,
                                    unselectedLabelColor: AppColors.textMuted,
                                    indicatorColor: AppColors.emerald,
                                    tabs: const [
                                      Tab(text: 'Registros'),
                                      Tab(text: 'Funcionários'),
                                      Tab(text: 'Horários'),
                                      Tab(text: 'Escalas'),
                                      Tab(text: 'Banco de Horas'),
                                      Tab(text: 'Relatórios'),
                                      Tab(text: 'Configurações'),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 1280),
                              child: TabBarView(
                                controller: _tabController,
                                children: [
                                  RecordsTab(vm: _vm),
                                  EmployeesTab(vm: _vm),
                                  SchedulesTab(vm: _vm),
                                  AssignmentsTab(vm: _vm),
                                  BankHoursTab(vm: _vm),
                                  ReportsTab(vm: _vm),
                                  SettingsTab(vm: _vm),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
        );
      },
    );
  }

  Widget _buildOverviewKpis(dynamic ov) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth > 900
            ? 4
            : constraints.maxWidth > 540
                ? 2
                : 1;
        final w = (constraints.maxWidth - (cols - 1) * 12) / cols;

        final items = [
          KpiCard(
            title: 'Funcionários',
            value: '${ov.totalEmployees}',
            icon: Icons.people_outline,
            iconColor: AppColors.blue,
            iconBgColor: AppColors.blueSoft,
          ),
          KpiCard(
            title: 'Registros (Mês)',
            value: '${ov.monthRecordsCount}',
            icon: Icons.access_time,
            iconColor: AppColors.emerald,
            iconBgColor: AppColors.emeraldSoft,
          ),
          KpiCard(
            title: 'Horas Extras (Mês)',
            value: formatMinutesPt(ov.monthOvertimeMinutes),
            icon: Icons.timer_outlined,
            iconColor: AppColors.amber,
            iconBgColor: AppColors.amberSoft,
          ),
          KpiCard(
            title: 'Valor H.E. (Mês)',
            value: formatCurrencyBrl(ov.monthOvertimeValue),
            icon: Icons.attach_money,
            iconColor: AppColors.purple,
            iconBgColor: AppColors.purpleSoft,
          ),
        ];

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: items.map((c) => SizedBox(width: w, child: c)).toList(),
        );
      },
    );
  }
}
