import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../../data/repositories/employee_portal_repository.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_shell.dart';
import '../view_models/my_schedule_view_model.dart';

class MyScheduleView extends StatefulWidget {
  const MyScheduleView({super.key});

  @override
  State<MyScheduleView> createState() => _MyScheduleViewState();
}

class _MyScheduleViewState extends State<MyScheduleView> {
  late final MyScheduleViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = MyScheduleViewModel(
      repository: context.read<EmployeePortalRepository>(),
    );
    _vm.load();
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      currentRoute: '/my-schedule',
      body: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) {
          final monthTitle = DateFormat('MMMM yyyy', 'pt_BR').format(_vm.currentMonth);
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Minha Escala de Trabalho',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Visualize seus horários e escalas aprovadas',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 20),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final wide = constraints.maxWidth > 760;
                        final calendarCard = _buildCalendarCard(monthTitle);
                        final detailCard = _buildDetailCard();

                        if (wide) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 2, child: calendarCard),
                              const SizedBox(width: 16),
                              Expanded(flex: 1, child: detailCard),
                            ],
                          );
                        }
                        return Column(
                          children: [
                            calendarCard,
                            const SizedBox(height: 16),
                            detailCard,
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCalendarCard(String monthTitle) {
    final first = _vm.currentMonth;
    final daysInMonth = DateUtils.getDaysInMonth(first.year, first.month);
    final leadingBlanks = first.weekday % 7; // Sunday = 0

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  monthTitle[0].toUpperCase() + monthTitle.substring(1),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: _vm.previousMonth,
                  icon: const Icon(Icons.chevron_left),
                ),
                OutlinedButton(
                  onPressed: _vm.goToday,
                  child: const Text('Hoje'),
                ),
                IconButton(
                  onPressed: _vm.nextMonth,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Row(
              children: [
                _WeekHeader('Dom'),
                _WeekHeader('Seg'),
                _WeekHeader('Ter'),
                _WeekHeader('Qua'),
                _WeekHeader('Qui'),
                _WeekHeader('Sex'),
                _WeekHeader('Sáb'),
              ],
            ),
            const SizedBox(height: 8),
            if (_vm.isLoading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  childAspectRatio: 1.15,
                ),
                itemCount: leadingBlanks + daysInMonth,
                itemBuilder: (context, index) {
                  if (index < leadingBlanks) return const SizedBox.shrink();
                  final dayNum = index - leadingBlanks + 1;
                  final dt = DateTime(first.year, first.month, dayNum);
                  final iso =
                      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
                  final dayInfo = _vm.days.where((d) => d.date == iso).firstOrNull;
                  final selected = _vm.selectedDay?.year == dt.year &&
                      _vm.selectedDay?.month == dt.month &&
                      _vm.selectedDay?.day == dt.day;

                  final isHoliday = dayInfo?.isHoliday ?? false;
                  final hasShift = dayInfo?.enabled ?? false;

                  return InkWell(
                    onTap: () => _vm.selectDay(dt),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.emerald
                            : isHoliday
                                ? AppColors.redSoft
                                : hasShift
                                    ? AppColors.emeraldSoft
                                    : Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected ? AppColors.emerald : AppColors.border,
                        ),
                      ),
                      padding: const EdgeInsets.all(4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$dayNum',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? Colors.white
                                  : isHoliday
                                      ? AppColors.red
                                      : AppColors.textPrimary,
                            ),
                          ),
                          if (isHoliday)
                            Text(
                              'Feriado',
                              style: TextStyle(
                                fontSize: 9,
                                color: selected ? Colors.white : AppColors.red,
                              ),
                              overflow: TextOverflow.ellipsis,
                            )
                          else if (hasShift && dayInfo?.startTime != null)
                            Text(
                              '${dayInfo!.startTime}',
                              style: TextStyle(
                                fontSize: 10,
                                color: selected
                                    ? Colors.white
                                    : AppColors.emerald,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailCard() {
    final selected = _vm.selectedDay;
    final info = _vm.selectedDayInfo;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: selected == null
            ? const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Selecione um dia',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Clique em um dia do calendário para ver os detalhes',
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    DateFormat("dd 'de' MMMM", 'pt_BR').format(selected),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (info == null)
                    const Text(
                      'Nenhuma escala para este dia',
                      style: TextStyle(color: AppColors.textMuted),
                    )
                  else if (info.isHoliday)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.redSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.celebration, color: AppColors.red),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Feriado: ${info.holidayName ?? ''}',
                              style: const TextStyle(
                                color: AppColors.red,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (!info.enabled)
                    const Text(
                      'Nenhuma escala para este dia (folga)',
                      style: TextStyle(color: AppColors.textMuted),
                    )
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (info.scheduleName != null)
                          Chip(
                            label: Text(info.scheduleName!),
                            backgroundColor: AppColors.emeraldSoft,
                          ),
                        const SizedBox(height: 8),
                        Text('Entrada: ${info.startTime ?? '-'}'),
                        Text('Saída: ${info.endTime ?? '-'}'),
                        Text('Almoço: ${info.lunchMinutes} min'),
                      ],
                    ),
                ],
              ),
      ),
    );
  }
}

class _WeekHeader extends StatelessWidget {
  const _WeekHeader(this.label);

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
            color: AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}
