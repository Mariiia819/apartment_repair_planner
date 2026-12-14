import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/services/analytics_service.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/app_sidebar.dart';
import '../providers/auth_provider.dart';
import '../providers/estimate_provider.dart';
import '../providers/materials_provider.dart';
import '../providers/stages_provider.dart';
import 'dashboard_screen.dart';
import 'estimate_screen.dart';
import 'materials_screen.dart';
import 'profile_screen.dart';
import 'stages_screen.dart';

/// Головний екран після входу: бокове меню + вибраний розділ.
/// На широкому екрані меню завжди видно, на телефоні воно у висувній панелі.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  // Ефемерний стан: який розділ відкрито. Потрібен лише цьому віджету,
  // тому достатньо setState (як вибраний таб у BottomNavigationBar).
  AppSection _section = AppSection.home;

  @override
  void initState() {
    super.initState();
    AnalyticsService.instance.logScreenView(_section.name);
    // Завантажуємо списки після першої побудови екрана
    // (notifyListeners не можна викликати прямо під час build).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StagesProvider>().load();
      context.read<EstimateProvider>().load();
      context.read<MaterialsProvider>().load();
    });
  }

  void _select(AppSection section) {
    if (section == _section) return;
    setState(() => _section = section);
    AnalyticsService.instance.logScreenView(section.name);
  }

  Widget _buildPage() {
    return switch (_section) {
      AppSection.home => DashboardScreen(onOpenSection: _select),
      AppSection.stages => const StagesScreen(),
      AppSection.estimate => const EstimateScreen(),
      AppSection.materials => const MaterialsScreen(),
      AppSection.profile => const ProfileScreen(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 900;
    final logout = context.read<AuthProvider>().signOut;

    if (isWide) {
      return Scaffold(
        backgroundColor: AppColors.paper,
        body: SafeArea(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppSidebar(current: _section, onSelect: _select, onLogout: logout),
              Expanded(child: _buildPage()),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        backgroundColor: AppColors.ink,
        foregroundColor: Colors.white,
        title: Text(_section.label),
      ),
      drawer: Drawer(
        width: 248,
        backgroundColor: AppColors.ink,
        child: SafeArea(
          child: Builder(
            builder: (drawerContext) => AppSidebar(
              current: _section,
              onSelect: (section) {
                Navigator.pop(drawerContext); // закрити панель
                _select(section);
              },
              onLogout: logout,
            ),
          ),
        ),
      ),
      body: _buildPage(),
    );
  }
}
