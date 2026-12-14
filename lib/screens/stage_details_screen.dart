import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/image_picking.dart';
import '../core/services/analytics_service.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/app_button.dart';
import '../core/widgets/common.dart';
import '../providers/stages_provider.dart';
import 'forms/stage_form_dialog.dart';
import 'stages_screen.dart';

/// Екран перегляду одного етапу: опис, статус, прогрес і фото (GridView).
class StageDetailsScreen extends StatefulWidget {
  final String stageId;
  const StageDetailsScreen({super.key, required this.stageId});

  @override
  State<StageDetailsScreen> createState() => _StageDetailsScreenState();
}

class _StageDetailsScreenState extends State<StageDetailsScreen> {
  @override
  void initState() {
    super.initState();
    AnalyticsService.instance.logScreenView('stage_details');
  }

  Future<void> _delete(String name) async {
    final confirmed = await showDeleteConfirmDialog(context, name);
    if (!confirmed || !mounted) return;
    final provider = context.read<StagesProvider>();
    final ok = await provider.delete(widget.stageId);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
      showAppMessage(context, 'Етап видалено');
    } else {
      showAppMessage(
        context,
        provider.errorMessage ?? 'Помилка',
        isError: true,
      );
    }
  }

  /// Вибір фото → завантаження у Supabase Storage через StagesProvider.
  Future<void> _addPhoto() async {
    final picked = await pickImage(context);
    if (picked == null || !mounted) return;
    final provider = context.read<StagesProvider>();
    final ok = await provider.addPhoto(
      stageId: widget.stageId,
      bytes: picked.bytes,
      fileName: picked.name,
    );
    if (!mounted) return;
    showAppMessage(
      context,
      ok ? 'Фото додано' : provider.errorMessage ?? 'Помилка',
      isError: !ok,
    );
  }

  /// Перегляд фото на весь екран з можливістю видалити.
  Future<void> _openPhoto(String url) async {
    final delete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: AppColors.card,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: InteractiveViewer(
                child: _NetworkPhoto(url: url, fit: BoxFit.contain),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: () => Navigator.pop(dialogContext, true),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Видалити'),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext, false),
                    child: const Text('Закрити'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (delete != true || !mounted) return;
    final provider = context.read<StagesProvider>();
    final ok = await provider.removePhoto(stageId: widget.stageId, url: url);
    if (!mounted) return;
    showAppMessage(
      context,
      ok ? 'Фото видалено' : provider.errorMessage ?? 'Помилка',
      isError: !ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Беремо етап з провайдера за id: після редагування екран оновиться сам.
    final provider = context.watch<StagesProvider>();
    final stage = provider.byId(widget.stageId);
    final isUploading = provider.isUploadingPhoto;

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        backgroundColor: AppColors.paper,
        foregroundColor: AppColors.ink,
        elevation: 0,
        title: const Text('Перегляд етапу'),
      ),
      body: stage == null
          ? const Center(child: Text('Етап не знайдено'))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      OutlinedCard(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    stage.name,
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                ),
                                StageStatusBadge(status: stage.status),
                              ],
                            ),
                            const SizedBox(height: 18),
                            Text(
                              'Прогрес: ${stage.progress}%',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.muted,
                              ),
                            ),
                            const SizedBox(height: 8),
                            StageProgressBar(progress: stage.progress),
                            const SizedBox(height: 18),
                            const Text(
                              'Опис робіт',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.inkLight,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              stage.description.isEmpty
                                  ? 'Опис не додано'
                                  : stage.description,
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 22),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                AppButton(
                                  label: 'Редагувати',
                                  icon: Icons.edit_outlined,
                                  fullWidth: false,
                                  onPressed: () => showStageFormDialog(
                                    context,
                                    stage: stage,
                                  ),
                                ),
                                AppButton(
                                  label: 'Видалити',
                                  icon: Icons.delete_outline,
                                  style: AppButtonStyle.ghost,
                                  fullWidth: false,
                                  onPressed: () => _delete(stage.name),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 26),
                      const Text(
                        'Фотофіксація',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Сітка фото. Перша клітинка — кнопка "+".
                      // shrinkWrap, бо сітка всередині SingleChildScrollView.
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 180,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                            ),
                        itemCount: stage.photoUrls.length + 1,
                        itemBuilder: (context, index) {
                          if (index == 0) {
                            return _AddPhotoTile(
                              isUploading: isUploading,
                              onTap: isUploading ? null : _addPhoto,
                            );
                          }
                          final url = stage.photoUrls[index - 1];
                          return InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => _openPhoto(url),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: _NetworkPhoto(url: url, fit: BoxFit.cover),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

class _AddPhotoTile extends StatelessWidget {
  final VoidCallback? onTap;
  final bool isUploading;
  const _AddPhotoTile({required this.onTap, required this.isUploading});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.line, width: 1.5),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isUploading)
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              const Icon(Icons.add_a_photo_outlined, color: AppColors.muted),
            const SizedBox(height: 6),
            Text(
              isUploading ? 'Завантаження...' : 'Додати фото',
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

/// Фото з хмарного сховища з індикатором завантаження і заглушкою помилки.
/// webHtmlElementStrategy.fallback — у браузері, якщо bucket не віддає
/// CORS-заголовки, картинка все одно покажеться через тег <img>.
class _NetworkPhoto extends StatelessWidget {
  final String url;
  final BoxFit fit;
  const _NetworkPhoto({required this.url, required this.fit});

  @override
  Widget build(BuildContext context) {
    return Image.network(
      url,
      fit: fit,
      webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
      loadingBuilder: (context, child, progress) => progress == null
          ? child
          : const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      errorBuilder: (_, _, _) => Container(
        color: AppColors.line,
        child: const Icon(Icons.broken_image_outlined, color: AppColors.muted),
      ),
    );
  }
}
