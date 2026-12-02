import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'data/repositories/admin_repository.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/employee_portal_repository.dart';
import 'data/services/api_client.dart';
import 'data/services/token_storage.dart';
import 'ui/core/routing/app_router.dart';
import 'ui/core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  await initializeDateFormatting('pt_BR');

  final apiClient = ApiClient();
  final tokenStorage = TokenStorage();
  final authRepository = AuthRepository(
    apiClient: apiClient,
    tokenStorage: tokenStorage,
  );
  await authRepository.restoreSession();

  runApp(
    PontoApp(
      apiClient: apiClient,
      authRepository: authRepository,
    ),
  );
}

class PontoApp extends StatefulWidget {
  const PontoApp({
    super.key,
    required this.apiClient,
    required this.authRepository,
  });

  final ApiClient apiClient;
  final AuthRepository authRepository;

  @override
  State<PontoApp> createState() => _PontoAppState();
}

class _PontoAppState extends State<PontoApp> {
  late final _router = buildAppRouter(widget.authRepository);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: widget.apiClient),
        ChangeNotifierProvider<AuthRepository>.value(
          value: widget.authRepository,
        ),
        Provider<EmployeePortalRepository>(
          create: (_) => EmployeePortalRepository(apiClient: widget.apiClient),
        ),
        Provider<AdminRepository>(
          create: (_) => AdminRepository(apiClient: widget.apiClient),
        ),
      ],
      child: MaterialApp.router(
        title: 'PontoApp | Ponto Certo',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(),
        routerConfig: _router,
      ),
    );
  }
}
