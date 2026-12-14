import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../core/widgets/common.dart';
import '../models/material_item.dart';
import '../providers/materials_provider.dart';
import 'forms/material_form_dialog.dart';

/// Розділ "Будівельні матеріали": список закупівлі (ListView.separated)
/// з фільтром "сховати куплені" і сортуванням.
class MaterialsScreen extends StatelessWidget {
  const MaterialsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MaterialsProvider>();
    final materials = provider.materials;

    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeader(
            title: 'Будівельні матеріали',
            subtitle: 'Список закупівлі · всього '
                '${formatMoney(provider.totalCost)} ₴',
            action: AddButton(onPressed: () => showMaterialFormDialog(context)),
          ),
          const SizedBox(height: 14),

          // --- Фільтр і сортування (зберігаються в SharedPreferences) ---
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 18,
            runSpacing: 6,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Switch(
                    value: provider.hideBought,
                    activeThumbColor: AppColors.ink,
                    onChanged: provider.setHideBought,
                  ),
                  const Text('Сховати куплені',
                      style: TextStyle(fontSize: 13.5, color: AppColors.ink)),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Сортувати: ',
                      style: TextStyle(fontSize: 13.5, color: AppColors.muted)),
                  DropdownButton<String>(
                    value: provider.sort,
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem(value: 'name', child: Text('за назвою')),
                      DropdownMenuItem(value: 'total', child: Text('за сумою')),
                    ],
                    onChanged: (value) {
                      if (value != null) provider.setSort(value);
                    },
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          const _TableHeader(),

          Expanded(
            child: ListStateView(
              status: provider.status,
              errorMessage: provider.errorMessage,
              isEmpty: materials.isEmpty,
              emptyText: provider.hideBought
                  ? 'Усі матеріали вже куплено'
                  : 'Матеріалів поки немає',
              onRetry: provider.load,
              // ListView.separated додає роздільник між рядками.
              child: ListView.separated(
                itemCount: materials.length,
                separatorBuilder: (_, _) =>
                    const Divider(height: 1, color: AppColors.line),
                itemBuilder: (context, index) =>
                    _MaterialRow(item: materials[index]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

const _headerStyle = TextStyle(
  fontSize: 12.5,
  fontWeight: FontWeight.w600,
  color: AppColors.muted,
);
const _cellStyle = TextStyle(fontSize: 14, color: AppColors.ink);

String _formatQuantity(double value) =>
    value == value.roundToDouble() ? value.round().toString() : value.toString();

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
          SizedBox(width: 48, child: Text('Куплено', style: _headerStyle)),
          SizedBox(width: 8),
          Expanded(flex: 3, child: Text('Назва', style: _headerStyle)),
          Expanded(flex: 2, child: Text('К-сть', style: _headerStyle)),
          Expanded(flex: 2, child: Text('Ціна, ₴', style: _headerStyle)),
          Expanded(flex: 2, child: Text('Сума, ₴', style: _headerStyle)),
          SizedBox(width: 96),
        ],
      ),
    );
  }
}

class _MaterialRow extends StatelessWidget {
  final MaterialItem item;
  const _MaterialRow({required this.item});

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showDeleteConfirmDialog(context, item.name);
    if (!confirmed || !context.mounted) return;
    final provider = context.read<MaterialsProvider>();
    final ok = await provider.delete(item.id);
    if (!context.mounted) return;
    showAppMessage(
      context,
      ok ? 'Матеріал видалено' : provider.errorMessage ?? 'Помилка',
      isError: !ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.read<MaterialsProvider>();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 48,
            child: Checkbox(
              value: item.isBought,
              activeColor: AppColors.ink,
              // Галочка одразу змінює статус "куплено" через провайдер.
              onChanged:
                  provider.isSaving ? null : (_) => provider.toggleBought(item),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: Text(
              item.name,
              style: _cellStyle.copyWith(
                decoration: item.isBought ? TextDecoration.lineThrough : null,
                color: item.isBought ? AppColors.muted : AppColors.ink,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text('${_formatQuantity(item.quantity)} ${item.unit}',
                style: _cellStyle),
          ),
          Expanded(flex: 2, child: Text(formatMoney(item.price), style: _cellStyle)),
          Expanded(flex: 2, child: Text(formatMoney(item.total), style: _cellStyle)),
          SizedBox(
            width: 96,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  tooltip: 'Редагувати',
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  color: AppColors.ink,
                  onPressed: () => showMaterialFormDialog(context, item: item),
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
