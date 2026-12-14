import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../core/widgets/common.dart';
import '../models/stage.dart';
import '../providers/stages_provider.dart';
import 'forms/stage_form_dialog.dart';
import 'stage_details_screen.dart';

/// Розділ "Етапи ремонту": список етапів (ListView.builder) з фільтром.
class StagesScreen extends StatelessWidget {
  const StagesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // watch: екран перебудовується, коли StagesProvider викликає notifyListeners().
    final provider = context.watch<StagesProvider>();
    final stages = provider.stages;

    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeader(
            title: 'Етапи ремонту',
            subtitle: 'Список робіт і фотофіксацій',
            action: AddButton(onPressed: () => showStageFormDialog(context)),
          ),
          const SizedBox(height: 18),

          // --- Фільтр за статусом (зберігається в SharedPreferences) ---
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _FilterChip(
                label: 'Усі',
                selected: provider.filter == 'all',
                onTap: () => provider.setFilter('all'),
              ),
              for (final s in StageStatus.values)
                _FilterChip(
                  label: s.label,
                  selected: provider.filter == s.name,
                  onTap: () => provider.setFilter(s.name),
                ),
            ],
          ),
          const SizedBox(height: 16),

          Expanded(
            child: ListStateView(
              status: provider.status,
              errorMessage: provider.errorMessage,
              isEmpty: stages.isEmpty,
              emptyText: 'Етапів поки немає',
              onRetry: provider.load,
              // ListView.builder створює картки ліниво — лише видимі на екрані.
              child: ListView.builder(
                itemCount: stages.length,
                itemBuilder: (context, index) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _StageCard(stage: stages[index]),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.ink,
      backgroundColor: AppColors.card,
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.ink,
        fontWeight: FontWeight.w600,
        fontSize: 13,
      ),
      side: const BorderSide(color: AppColors.line),
      showCheckmark: false,
    );
  }
}

/// Кольорова мітка статусу етапу.
class StageStatusBadge extends StatelessWidget {
  final StageStatus status;
  const StageStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      StageStatus.planned => AppColors.muted,
      StageStatus.inProgress => AppColors.accent,
      StageStatus.done => AppColors.teal,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Прогрес-бар етапу.
class StageProgressBar extends StatelessWidget {
  final int progress;
  const StageProgressBar({super.key, required this.progress});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: LinearProgressIndicator(
        value: progress / 100,
        minHeight: 8,
        backgroundColor: AppColors.line,
        valueColor: const AlwaysStoppedAnimation(AppColors.accent),
      ),
    );
  }
}

class _StageCard extends StatelessWidget {
  final Stage stage;
  const _StageCard({required this.stage});

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showDeleteConfirmDialog(context, stage.name);
    if (!confirmed || !context.mounted) return;
    final provider = context.read<StagesProvider>();
    final ok = await provider.delete(stage.id);
    if (!context.mounted) return;
    showAppMessage(
      context,
      ok ? 'Етап видалено' : provider.errorMessage ?? 'Помилка',
      isError: !ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        // Перехід на екран перегляду етапу.
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => StageDetailsScreen(stageId: stage.id),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.ink, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      stage.name,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  StageStatusBadge(status: stage.status),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Редагувати',
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    color: AppColors.ink,
                    onPressed: () => showStageFormDialog(context, stage: stage),
                  ),
                  IconButton(
                    tooltip: 'Видалити',
                    icon: const Icon(Icons.delete_outline, size: 20),
                    color: AppColors.red,
                    onPressed: () => _delete(context),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: StageProgressBar(progress: stage.progress)),
                  const SizedBox(width: 12),
                  Text(
                    '${stage.progress}%',
                    style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
                  ),
                  const SizedBox(width: 16),
                  const Icon(Icons.photo_outlined, size: 16, color: AppColors.muted),
                  const SizedBox(width: 4),
                  Text(
                    '${stage.photoUrls.length}',
                    style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
