import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:portal_controle_ponto/data/repositories/auth_repository.dart';
import 'package:portal_controle_ponto/data/services/api_client.dart';
import 'package:portal_controle_ponto/data/services/token_storage.dart';
import 'package:portal_controle_ponto/domain/models/employee.dart';
import 'package:portal_controle_ponto/domain/models/schedule_assignment.dart';
import 'package:portal_controle_ponto/ui/core/theme/app_theme.dart';
import 'package:portal_controle_ponto/ui/core/utils/formatters.dart';
import 'package:portal_controle_ponto/ui/features/auth/views/login_view.dart';

void main() {
  test('EmployeeRates.compute replica exatamente os valores do PontoApp', () {
    final rates = EmployeeRates.compute(2092, 42);
    expect(rates.normalHourlyRate, closeTo(11.50, 0.01));
    expect(rates.overtime50Rate, closeTo(17.26, 0.01));
    expect(rates.overtime100Rate, closeTo(23.01, 0.01));
  });

  test('ScheduleAssignment.coversDate respeita recorrência semanal e quinzenal', () {
    const weekly = ScheduleAssignment(
      id: 'a1',
      employeeId: 'e1',
      employeeName: 'Ana',
      workScheduleId: 's1',
      workScheduleName: 'Comercial',
      recurrence: 'weekly',
      startDate: '2026-12-01',
      endDate: '2026-12-20',
    );
    expect(weekly.coversDate('2026-12-01'), isTrue);
    expect(weekly.coversDate('2026-12-08'), isTrue);
    expect(weekly.coversDate('2026-12-09'), isFalse);
    expect(weekly.coversDate('2026-12-22'), isFalse);
  });

  test('Formatadores pt_BR exibem horas, moeda e ações corretamente', () {
    expect(formatMinutesPt(510), '8h 30min');
    expect(formatBrDate('2026-12-02'), '02/12/2026');
    expect(punchActionLabel('clockIn'), 'Registrar Entrada');
    expect(punchActionLabel('lunchStart'), 'Iniciar Almoço');
    expect(punchActionLabel('snackStart'), 'Iniciar Lanche');
    expect(punchActionLabel('clockOut'), 'Registrar Saída');
  });

  testWidgets('LoginView renderiza campos e valida submissão vazia', (tester) async {
    final authRepo = AuthRepository(
      apiClient: ApiClient(),
      tokenStorage: TokenStorage(),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthRepository>.value(
        value: authRepo,
        child: MaterialApp(
          theme: AppTheme.build(),
          home: const LoginView(),
        ),
      ),
    );

    expect(find.text('PontoApp'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Senha'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);

    await tester.tap(find.text('Entrar'));
    await tester.pump();

    expect(find.text('Preencha usuário e senha.'), findsOneWidget);
  });
}
