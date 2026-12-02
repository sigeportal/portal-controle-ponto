import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../data/repositories/auth_repository.dart';
import '../theme/app_theme.dart';

class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.currentRoute,
    required this.body,
    this.notificationLines = const [],
  });

  final String currentRoute;
  final Widget body;
  final List<String> notificationLines;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthRepository>();
    final user = auth.currentUser;
    final scaffoldKey = GlobalKey<ScaffoldState>();

    return Scaffold(
      key: scaffoldKey,
      backgroundColor: AppColors.slateBg,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: Container(
          color: AppColors.navy,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SafeArea(
            bottom: false,
            child: Row(
              children: [
                InkWell(
                  onTap: () => context.go('/home'),
                  borderRadius: BorderRadius.circular(10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: AppColors.emerald,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Icon(
                          Icons.access_time_filled,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: 'Ponto',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            TextSpan(
                              text: 'App',
                              style: TextStyle(
                                color: AppColors.emeraldLight,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                PopupMenuButton<int>(
                  tooltip: 'Notificações',
                  icon: Badge(
                    isLabelVisible: notificationLines.isNotEmpty,
                    label: Text('${notificationLines.length}'),
                    backgroundColor: AppColors.emerald,
                    child: const Icon(Icons.notifications_none, color: Colors.white),
                  ),
                  itemBuilder: (ctx) {
                    if (notificationLines.isEmpty) {
                      return [
                        const PopupMenuItem<int>(
                          enabled: false,
                          child: Text('Nenhuma notificação pendente'),
                        ),
                      ];
                    }
                    return notificationLines
                        .map(
                          (line) => PopupMenuItem<int>(
                            enabled: false,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.info_outline,
                                  size: 16,
                                  color: AppColors.emerald,
                                ),
                                const SizedBox(width: 8),
                                Text(line),
                              ],
                            ),
                          ),
                        )
                        .toList();
                  },
                ),
                IconButton(
                  tooltip: 'Sair',
                  icon: const Icon(Icons.logout, color: Colors.white),
                  onPressed: () async {
                    await context.read<AuthRepository>().logout();
                  },
                ),
                IconButton(
                  tooltip: 'Menu',
                  icon: const Icon(Icons.menu, color: Colors.white),
                  onPressed: () => scaffoldKey.currentState?.openEndDrawer(),
                ),
              ],
            ),
          ),
        ),
      ),
      endDrawer: Drawer(
        backgroundColor: AppColors.navy,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: AppColors.emerald,
                          foregroundColor: Colors.white,
                          child: Text(
                            (user?.fullName.isNotEmpty ?? false)
                                ? user!.fullName[0].toUpperCase()
                                : 'U',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user?.fullName ?? '',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                '@${user?.username ?? ''}',
                                style: const TextStyle(
                                  color: Color(0xFF94A3B8),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(color: AppColors.navyLight, height: 1),
              const SizedBox(height: 12),
              _DrawerNavItem(
                icon: Icons.fingerprint,
                label: 'Meu Ponto',
                selected: currentRoute == '/home',
                onTap: () {
                  Navigator.of(context).pop();
                  context.go('/home');
                },
              ),
              _DrawerNavItem(
                icon: Icons.calendar_month,
                label: 'Minha Escala',
                selected: currentRoute == '/my-schedule',
                onTap: () {
                  Navigator.of(context).pop();
                  context.go('/my-schedule');
                },
              ),
              if (auth.isAdmin)
                _DrawerNavItem(
                  icon: Icons.admin_panel_settings,
                  label: 'Administração',
                  selected: currentRoute == '/admin',
                  onTap: () {
                    Navigator.of(context).pop();
                    context.go('/admin');
                  },
                ),
              const Spacer(),
              const Divider(color: AppColors.navyLight, height: 1),
              ListTile(
                leading: const Icon(Icons.logout, color: Color(0xFFFCA5A5)),
                title: const Text(
                  'Sair do Sistema',
                  style: TextStyle(color: Color(0xFFFCA5A5)),
                ),
                onTap: () async {
                  Navigator.of(context).pop();
                  await context.read<AuthRepository>().logout();
                },
              ),
            ],
          ),
        ),
      ),
      body: body,
    );
  }
}

class _DrawerNavItem extends StatelessWidget {
  const _DrawerNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        tileColor: selected ? AppColors.emerald.withValues(alpha: 0.18) : null,
        leading: Icon(
          icon,
          color: selected ? AppColors.emeraldLight : const Color(0xFFCBD5E1),
        ),
        title: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : const Color(0xFFE2E8F0),
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}
