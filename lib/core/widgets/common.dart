import 'package:flutter/material.dart';

import '../../providers/load_status.dart';
import '../theme/app_colors.dart';
import 'app_button.dart';

/// Заголовок сторінки розділу: назва, підзаголовок і кнопка праворуч.
class PageHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? action;

  const PageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 13.5, color: AppColors.muted),
              ),
            ],
          ),
        ),
        ?action,
      ],
    );
  }
}

/// Кнопка "+ Додати" з дизайну ЛР2.
class AddButton extends StatelessWidget {
  final VoidCallback? onPressed;
  const AddButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return AppButton(
      label: 'Додати',
      icon: Icons.add,
      style: AppButtonStyle.accent,
      fullWidth: false,
      onPressed: onPressed,
    );
  }
}

/// Показує стан списку: завантаження, помилку з кнопкою "Повторити",
/// порожній список — або сам список (child), коли все завантажено.
class ListStateView extends StatelessWidget {
  final LoadStatus status;
  final String? errorMessage;
  final bool isEmpty;
  final String emptyText;
  final VoidCallback onRetry;
  final Widget child;

  const ListStateView({
    super.key,
    required this.status,
    required this.errorMessage,
    required this.isEmpty,
    required this.emptyText,
    required this.onRetry,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case LoadStatus.initial:
      case LoadStatus.loading:
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(40),
            child: CircularProgressIndicator(),
          ),
        );
      case LoadStatus.error:
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                errorMessage ?? 'Сталася помилка',
                style: const TextStyle(color: AppColors.red),
              ),
              const SizedBox(height: 12),
              AppButton(
                label: 'Повторити',
                fullWidth: false,
                style: AppButtonStyle.ghost,
                onPressed: onRetry,
              ),
            ],
          ),
        );
      case LoadStatus.loaded:
        if (isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(40),
              child: Text(
                emptyText,
                style: const TextStyle(color: AppColors.muted),
              ),
            ),
          );
        }
        return child;
    }
  }
}

/// Діалог підтвердження видалення. Повертає true, якщо користувач погодився.
Future<bool> showDeleteConfirmDialog(
  BuildContext context,
  String itemName,
) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: AppColors.card,
      title: const Text('Видалити запис?'),
      content: Text('«$itemName» буде видалено без можливості відновлення.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Скасувати'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          style: TextButton.styleFrom(foregroundColor: AppColors.red),
          child: const Text('Видалити'),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Повідомлення внизу екрана (зелене — успіх, червоне — помилка).
void showAppMessage(BuildContext context, String text, {bool isError = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(text),
      backgroundColor: isError ? AppColors.red : AppColors.teal,
    ),
  );
}

/// Обведена картка в стилі застосунку.
class OutlinedCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const OutlinedCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.ink, width: 1.5),
      ),
      child: child,
    );
  }
}

/// Форматує гроші з пробілами: 120000 → "120 000".
String formatMoney(num value) {
  final s = value.round().abs().toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    final posFromEnd = s.length - i;
    buf.write(s[i]);
    if (posFromEnd > 1 && posFromEnd % 3 == 1) buf.write(' ');
  }
  return value < 0 ? '-$buf' : buf.toString();
}
