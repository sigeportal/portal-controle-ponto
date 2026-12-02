String formatMinutesPt(int totalMinutes) {
  final safe = totalMinutes < 0 ? 0 : totalMinutes;
  final h = safe ~/ 60;
  final m = safe % 60;
  return '${h}h ${m}min';
}

String formatCurrencyBrl(double value) {
  return 'R\$ ${value.toStringAsFixed(2).replaceAll('.', ',')}';
}

String formatBrDate(String isoDate) {
  if (isoDate.length < 10) return isoDate;
  final parts = isoDate.split('-');
  if (parts.length != 3) return isoDate;
  return '${parts[2]}/${parts[1]}/${parts[0]}';
}

String toIsoDate(DateTime dt) {
  final y = dt.year.toString().padLeft(4, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

String punchActionLabel(String action) {
  switch (action) {
    case 'clockIn':
      return 'Registrar Entrada';
    case 'lunchStart':
      return 'Iniciar Almoço';
    case 'lunchEnd':
      return 'Retornar do Almoço';
    case 'snackStart':
      return 'Iniciar Lanche';
    case 'snackEnd':
      return 'Retornar do Lanche';
    case 'clockOut':
      return 'Registrar Saída';
    default:
      return action;
  }
}

String compensationStatusLabel(String status) {
  switch (status) {
    case 'approved':
      return 'Aprovado';
    case 'rejected':
      return 'Recusado';
    default:
      return 'Pendente';
  }
}

String recurrenceLabel(String recurrence) {
  switch (recurrence) {
    case 'once':
      return 'Apenas uma vez';
    case 'weekly':
      return 'Semanal';
    case 'biweekly':
      return 'Quinzenal';
    case 'monthly':
      return 'Mensal';
    default:
      return recurrence;
  }
}
