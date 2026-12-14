import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../core/widgets/common.dart';
import '../models/estimate_item.dart';
import '../providers/estimate_provider.dart';
import '../providers/load_status.dart';
import 'forms/estimate_form_dialog.dart';

/// Розділ "Кошторис": таблиця категорій витрат на CustomScrollView зі слайверами.
/// Заголовок, шапка таблиці, рядки та підсумок прокручуються як одне ціле.
class EstimateScreen extends StatelessWidget {
  const EstimateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EstimateProvider>();
    final items = provider.items;

    return CustomScrollView(
      slivers: [
        // SliverToBoxAdapter — звичайний віджет усередині CustomScrollView.
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(28, 28, 28, 18),
          sliver: SliverToBoxAdapter(
            child: PageHeader(
              title: 'Кошторис витрат',
              subtitle: 'Планові та фактичні витрати за категоріями',
              action: AddButton(onPressed: () => showEstimateFormDialog(context)),
            ),
          ),
        ),

        if (provider.status != LoadStatus.loaded || items.isEmpty)
          // Завантаження / помилка / порожній список займають решту екрана.
          SliverFillRemaining(
            hasScrollBody: false,
            child: ListStateView(
              status: provider.status,
              errorMessage: provider.errorMessage,
              isEmpty: items.isEmpty,
              emptyText: 'Категорій витрат поки немає',
              onRetry: provider.load,
              child: const SizedBox.shrink(),
            ),
          )
        else ...[
          const SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: 28),
            sliver: SliverToBoxAdapter(child: _TableHeader()),
          ),
          // SliverList — список рядків таблиці, створюється ліниво.
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            sliver: SliverList.builder(
              itemCount: items.length,
              itemBuilder: (context, index) => _EstimateRow(item: items[index]),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(28, 0, 28, 28),
            sliver: SliverToBoxAdapter(
              child: _TotalRow(
                planned: provider.totalPlanned,
                actual: provider.totalActual,
                difference: provider.totalDifference,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

const _headerStyle = TextStyle(
  fontSize: 12.5,
  fontWeight: FontWeight.w600,
  color: AppColors.muted,
);
const _cellStyle = TextStyle(fontSize: 14, color: AppColors.ink);

class _TableHeader extends StatelessWidget {
  const _TableHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.ink, width: 1.5)),
      ),
      child: const Row(
        children: [
          Expanded(flex: 3, child: Text('Категорія', style: _headerStyle)),
          Expanded(flex: 2, child: Text('План, ₴', style: _headerStyle)),
          Expanded(flex: 2, child: Text('Факт, ₴', style: _headerStyle)),
          Expanded(flex: 2, child: Text('Різниця', style: _headerStyle)),
          SizedBox(width: 96),
        ],
      ),
    );
  }
}

class _EstimateRow extends StatelessWidget {
  final EstimateItem item;
  const _EstimateRow({required this.item});

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showDeleteConfirmDialog(context, item.category);
    if (!confirmed || !context.mounted) return;
    final provider = context.read<EstimateProvider>();
    final ok = await provider.delete(item.id);
    if (!context.mounted) return;
    showAppMessage(
      context,
      ok ? 'Категорію видалено' : provider.errorMessage ?? 'Помилка',
      isError: !ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    final diff = item.difference;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text(item.category, style: _cellStyle)),
          Expanded(flex: 2, child: Text(formatMoney(item.planned), style: _cellStyle)),
          Expanded(flex: 2, child: Text(formatMoney(item.actual), style: _cellStyle)),
          Expanded(
            flex: 2,
            child: Text(
              '${diff >= 0 ? '+' : ''}${formatMoney(diff)}',
              style: _cellStyle.copyWith(
                color: diff >= 0 ? AppColors.teal : AppColors.red,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          SizedBox(
            width: 96,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  tooltip: 'Редагувати',
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  color: AppColors.ink,
                  onPressed: () => showEstimateFormDialog(context, item: item),
                ),
                IconButton(
                  tooltip: 'Видалити',
                  icon: const Icon(Icons.delete_outline, size: 20),
                  color: AppColors.red,
                  onPressed: () => _delete(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  final int planned;
  final int actual;
  final int difference;

  const _TotalRow({
    required this.planned,
    required this.actual,
    required this.difference,
  });

  @override
  Widget build(BuildContext context) {
    const bold = TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.bold,
      color: AppColors.ink,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          const Expanded(flex: 3, child: Text('Разом', style: bold)),
          Expanded(flex: 2, child: Text(formatMoney(planned), style: bold)),
          Expanded(flex: 2, child: Text(formatMoney(actual), style: bold)),
          Expanded(
            flex: 2,
            child: Text(
              '${difference >= 0 ? '+' : ''}${formatMoney(difference)}',
              style: bold.copyWith(
                color: difference >= 0 ? AppColors.teal : AppColors.red,
              ),
            ),
          ),
          const SizedBox(width: 96),
        ],
      ),
    );
  }
}
