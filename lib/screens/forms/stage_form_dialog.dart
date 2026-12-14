import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/validators.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/common.dart';
import '../../models/stage.dart';
import '../../providers/stages_provider.dart';
import 'form_dialog.dart';

/// Відкриває форму створення (stage == null) або редагування етапу.
Future<void> showStageFormDialog(BuildContext context, {Stage? stage}) {
  return showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => _StageFormDialog(stage: stage),
  );
}

class _StageFormDialog extends StatefulWidget {
  final Stage? stage;
  const _StageFormDialog({this.stage});

  @override
  State<_StageFormDialog> createState() => _StageFormDialogState();
}

class _StageFormDialogState extends State<_StageFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(text: widget.stage?.name);
  late final _progressController =
      TextEditingController(text: (widget.stage?.progress ?? 0).toString());
  late final _descriptionController =
      TextEditingController(text: widget.stage?.description);
  late StageStatus _status = widget.stage?.status ?? StageStatus.planned;

  bool get _isEditing => widget.stage != null;

  @override
  void dispose() {
    _nameController.dispose();
    _progressController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final provider = context.read<StagesProvider>();
    final data = Stage(
      id: widget.stage?.id ?? '',
      name: _nameController.text.trim(),
      status: _status,
      progress: Validators.parseNumber(_progressController.text)!.round(),
      description: _descriptionController.text.trim(),
      photoUrls: widget.stage?.photoUrls ?? const [],
    );

    final ok = _isEditing ? await provider.update(data) : await provider.add(data);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
      showAppMessage(context, _isEditing ? 'Етап оновлено' : 'Етап додано');
    } else {
      showAppMessage(context, provider.errorMessage ?? 'Помилка', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    // watch — щоб кнопка "Зберегти" блокувалась, поки йде збереження.
    final isSaving = context.watch<StagesProvider>().isSaving;

    return FormDialogFrame(
      title: _isEditing ? 'Редагувати етап' : 'Новий етап',
      formKey: _formKey,
      isSaving: isSaving,
      onSave: _save,
      fields: [
        AppTextField(
          label: 'Назва етапу',
          hint: 'Наприклад, Електропроводка',
          controller: _nameController,
          validator: Validators.required,
        ),
        LabeledDropdown<StageStatus>(
          label: 'Статус',
          value: _status,
          items: [
            for (final s in StageStatus.values)
              DropdownMenuItem(value: s, child: Text(s.label)),
          ],
          // Ефемерний стан: вибраний статус потрібен лише цій формі.
          onChanged: (value) => setState(() => _status = value ?? _status),
        ),
        AppTextField(
          label: 'Прогрес, %',
          hint: '0–100',
          controller: _progressController,
          keyboardType: TextInputType.number,
          validator: Validators.percent,
        ),
        AppTextField(
          label: 'Опис робіт',
          hint: 'Що потрібно зробити на цьому етапі',
          controller: _descriptionController,
          maxLines: 3,
        ),
      ],
    );
  }
}
