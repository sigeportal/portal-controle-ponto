import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../view_models/admin_view_model.dart';

class BankHoursTab extends StatelessWidget {
  const BankHoursTab({super.key, required this.vm});

  final AdminViewModel vm;

  @override
  Widget build(BuildContext context) {
    final list = vm.compensationRequests;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Solicitações de Compensação',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              const Text(
                'Gerencie solicitações de uso do banco de horas',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
              const SizedBox(height: 16),
              if (list.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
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
                      DataColumn(label: Text('Funcionário')),
                      DataColumn(label: Text('Data')),
                      DataColumn(label: Text('Horas')),
                      DataColumn(label: Text('Motivo')),
                      DataColumn(label: Text('Status')),
                      DataColumn(label: Text('Ações')),
                    ],
                    rows: list.map((req) {
                      final isPending = req.status == 'pending';
                      return DataRow(
                        cells: [
                          DataCell(Text(req.employeeName,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600))),
                          DataCell(Text(formatBrDate(req.date))),
                          DataCell(Text('${req.hours}h')),
                          DataCell(Text(req.reason)),
                          DataCell(
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: req.status == 'approved'
                                    ? AppColors.emeraldSoft
                                    : req.status == 'rejected'
                                        ? AppColors.redSoft
                                        : AppColors.amberSoft,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                compensationStatusLabel(req.status),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: req.status == 'approved'
                                      ? AppColors.emerald
                                      : req.status == 'rejected'
                                          ? AppColors.red
                                          : AppColors.amber,
                                ),
                              ),
                            ),
                          ),
                          DataCell(
                            isPending
                                ? Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      TextButton(
                                        onPressed: () => vm.reviewCompensation(
                                            req.id, 'approved'),
                                        child: const Text('Aprovar',
                                            style: TextStyle(
                                                color: AppColors.emerald)),
                                      ),
                                      TextButton(
                                        onPressed: () => vm.reviewCompensation(
                                            req.id, 'rejected'),
                                        child: const Text('Recusar',
                                            style: TextStyle(
                                                color: AppColors.red)),
                                      ),
                                    ],
                                  )
                                : Text(
                                    req.reviewedBy != null
                                        ? 'Por ${req.reviewedBy}'
                                        : '-',
                                    style: const TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 12),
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
      ),
    );
  }
}
