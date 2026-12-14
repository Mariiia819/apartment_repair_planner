import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/validators.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/common.dart';
import '../../models/material_item.dart';
import '../../providers/materials_provider.dart';
import 'form_dialog.dart';

/// Відкриває форму створення (item == null) або редагування матеріалу.
Future<void> showMaterialFormDialog(BuildContext context, {MaterialItem? item}) {
  return showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => _MaterialFormDialog(item: item),
  );
}

class _MaterialFormDialog extends StatefulWidget {
  final MaterialItem? item;
  const _MaterialFormDialog({this.item});

  @override
  State<_MaterialFormDialog> createState() => _MaterialFormDialogState();
}

class _MaterialFormDialogState extends State<_MaterialFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(text: widget.item?.name);
  late final _quantityController =
      TextEditingController(text: _numberText(widget.item?.quantity));
  late final _unitController =
      TextEditingController(text: widget.item?.unit ?? 'шт');
  late final _priceController =
      TextEditingController(text: _numberText(widget.item?.price));
  late bool _isBought = widget.item?.isBought ?? false;

  bool get _isEditing => widget.item != null;

  /// 42.0 → "42", 12.5 → "12.5"
  static String _numberText(double? value) {
    if (value == null) return '';
    return value == value.roundToDouble()
        ? value.round().toString()
        : value.toString();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _unitController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final provider = context.read<MaterialsProvider>();
    final data = MaterialItem(
      id: widget.item?.id ?? '',
      name: _nameController.text.trim(),
      quantity: Validators.parseNumber(_quantityController.text)!,
      unit: _unitController.text.trim(),
      price: Validators.parseNumber(_priceController.text)!,
      isBought: _isBought,
    );

    final ok = _isEditing ? await provider.update(data) : await provider.add(data);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
      showAppMessage(context, _isEditing ? 'Матеріал оновлено' : 'Матеріал додано');
    } else {
      showAppMessage(context, provider.errorMessage ?? 'Помилка', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = context.watch<MaterialsProvider>().isSaving;

    return FormDialogFrame(
      title: _isEditing ? 'Редагувати матеріал' : 'Новий матеріал',
      formKey: _formKey,
      isSaving: isSaving,
      onSave: _save,
      fields: [
        AppTextField(
          label: 'Назва',
          hint: 'Наприклад, Ламінат',
          controller: _nameController,
          validator: Validators.required,
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: AppTextField(
                label: 'Кількість',
                controller: _quantityController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: Validators.positiveNumber,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: AppTextField(
                label: 'Одиниця',
                hint: 'м², шт',
                controller: _unitController,
                validator: Validators.required,
              ),
            ),
          ],
        ),
        AppTextField(
          label: 'Ціна за одиницю, ₴',
          controller: _priceController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          validator: Validators.nonNegativeNumber,
        ),
        CheckboxListTile(
          value: _isBought,
          onChanged: (value) => setState(() => _isBought = value ?? false),
          title: const Text('Вже куплено', style: TextStyle(fontSize: 14)),
          activeColor: AppColors.ink,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
        ),
      ],
    );
  }
}
