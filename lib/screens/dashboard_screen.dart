import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/services/analytics_service.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/app_sidebar.dart';
import '../core/widgets/common.dart';
import '../providers/estimate_provider.dart';
import '../providers/materials_provider.dart';
import '../providers/stages_provider.dart';

/// Головна сторінка: зведена статистика ремонту та швидкий перехід до розділів.
/// Статистика рахується з провайдерів, тому після будь-якої зміни етапів,
/// кошторису чи матеріалів цифри тут оновлюються автоматично.
class DashboardScreen extends StatelessWidget {
  final ValueChanged<AppSection> onOpenSection;

  const DashboardScreen({super.key, required this.onOpenSection});

  void _openSection(AppSection section) {
    AnalyticsService.instance.logQuickLinkOpened(section.label);
    onOpenSection(section);
  }

  @override
  Widget build(BuildContext context) {
    final stages = context.watch<StagesProvider>();
    final estimate = context.watch<EstimateProvider>();
    final materials = context.watch<MaterialsProvider>();

    final planned = estimate.totalPlanned;
    final actual = estimate.totalActual;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageHeader(
            title: 'Головна',
            subtitle: 'Загальний стан вашого ремонту',
          ),
          const SizedBox(height: 22),

          // --- Статистичні картки ---
          _ResponsiveRow(
            spacing: 16,
            children: [
              _StatCard(
                label: 'Прогрес ремонту',
                value: '${(stages.averageProgress * 100).round()}%',
                progress: stages.averageProgress,
                footer:
                    '${stages.doneCount} з ${stages.allStages.length} етапів завершено',
              ),
              _StatCard(
                label: 'Бюджет витрачено',
                value: '${formatMoney(actual)} ₴',
                progress: planned == 0 ? 0 : actual / planned,
                footer: 'з плану ${formatMoney(planned)} ₴',
              ),
              _StatCard(
                label: 'Матеріали куплено',
                value: '${materials.boughtCount}/${materials.allMaterials.length}',
                progress: null,
                footer: 'позицій зі списку закупівлі',
              ),
            ],
          ),

          const SizedBox(height: 30),
          const Text(
            'Швидкий перехід',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 14),

          _ResponsiveRow(
            spacing: 16,
            children: [
              for (final section in [
                AppSection.stages,
                AppSection.estimate,
                AppSection.materials,
              ])
                _QuickLinkCard(
                  icon: section.icon,
                  title: section.label,
                  onTap: () => _openSection(section),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// На широкому екрані — картки в рядок, на вузькому — стовпчиком.
class _ResponsiveRow extends StatelessWidget {
  final List<Widget> children;
  final double spacing;

  const _ResponsiveRow({required this.children, required this.spacing});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth > 700) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (int i = 0; i < children.length; i++) ...[
                Expanded(child: children[i]),
                if (i != children.length - 1) SizedBox(width: spacing),
              ],
            ],
          );
        }
        return Column(
          children: [
            for (final c in children) ...[c, SizedBox(height: spacing)],
          ],
        );
      },
    );
  }
}

/// Картка статистики (прогрес, бюджет, матеріали).
class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final double? progress;
  final String footer;

  const _StatCard({
    required this.label,
    required this.value,
    required this.progress,
    required this.footer,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: AppColors.ink,
            ),
          ),
          if (progress != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress!.clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: AppColors.line,
                valueColor: const AlwaysStoppedAnimation(AppColors.accent),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(footer, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
        ],
      ),
    );
  }
}

/// Картка швидкого переходу до розділу.
class _QuickLinkCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _QuickLinkCard({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.ink, width: 1.5),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColors.ink, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Перейти до розділу',
                          style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                        ),
                        SizedBox(width: 4),
                        Icon(Icons.arrow_forward_rounded,
                            size: 14, color: AppColors.muted),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
