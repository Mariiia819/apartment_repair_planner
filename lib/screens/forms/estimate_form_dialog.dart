import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/validators.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/common.dart';
import '../../models/estimate_item.dart';
import '../../providers/estimate_provider.dart';
import 'form_dialog.dart';

/// Відкриває форму створення (item == null) або редагування статті кошторису.
Future<void> showEstimateFormDialog(BuildContext context, {EstimateItem? item}) {
  return showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => _EstimateFormDialog(item: item),
  );
}

class _EstimateFormDialog extends StatefulWidget {
  final EstimateItem? item;
  const _EstimateFormDialog({this.item});

  @override
  State<_EstimateFormDialog> createState() => _EstimateFormDialogState();
}

class _EstimateFormDialogState extends State<_EstimateFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _categoryController =
      TextEditingController(text: widget.item?.category);
  late final _plannedController =
      TextEditingController(text: widget.item?.planned.toString());
  late final _actualController =
      TextEditingController(text: (widget.item?.actual ?? 0).toString());

  bool get _isEditing => widget.item != null;

  @override
  void dispose() {
    _categoryController.dispose();
    _plannedController.dispose();
    _actualController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final provider = context.read<EstimateProvider>();
    final data = EstimateItem(
      id: widget.item?.id ?? '',
      category: _categoryController.text.trim(),
      planned: Validators.parseNumber(_plannedController.text)!.round(),
      actual: Validators.parseNumber(_actualController.text)!.round(),
    );

    final ok = _isEditing ? await provider.update(data) : await provider.add(data);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
      showAppMessage(context, _isEditing ? 'Категорію оновлено' : 'Категорію додано');
    } else {
      showAppMessage(context, provider.errorMessage ?? 'Помилка', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = context.watch<EstimateProvider>().isSaving;

    return FormDialogFrame(
      title: _isEditing ? 'Редагувати категорію' : 'Нова категорія',
      formKey: _formKey,
      isSaving: isSaving,
      onSave: _save,
      fields: [
        AppTextField(
          label: 'Категорія',
          hint: 'Наприклад, Сантехніка',
          controller: _categoryController,
          validator: Validators.required,
        ),
        AppTextField(
          label: 'Заплановано, ₴',
          controller: _plannedController,
          keyboardType: TextInputType.number,
          validator: Validators.nonNegativeNumber,
        ),
        AppTextField(
          label: 'Витрачено, ₴',
          controller: _actualController,
          keyboardType: TextInputType.number,
          validator: Validators.nonNegativeNumber,
        ),
      ],
    );
  }
}
