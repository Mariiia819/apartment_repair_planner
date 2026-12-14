import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import '../core/image_picking.dart';
import '../core/theme/app_colors.dart';
import '../core/validators.dart';
import '../core/widgets/app_button.dart';
import '../core/widgets/app_text_field.dart';
import '../core/widgets/common.dart';
import '../providers/profile_provider.dart';

/// Розділ "Профіль": особисті дані, фото та зміна пароля.
/// Дані та стан завантаження беруться з ProfileProvider (ЛР5, завдання 3.2).
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // Готові аватарки з HTTPS-посиланнями (крім них можна завантажити своє фото)
  static const List<String> _avatarUrls = [
    'https://i.pravatar.cc/150?img=5',
    'https://i.pravatar.cc/150?img=9',
    'https://i.pravatar.cc/150?img=12',
    'https://i.pravatar.cc/150?img=32',
    'https://i.pravatar.cc/150?img=47',
    'https://i.pravatar.cc/150?img=53',
  ];

  final _profileFormKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _oldPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Завантажуємо поточне ім'я з провайдера у поле форми.
    _nameController.text = context.read<ProfileProvider>().name;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _oldPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_profileFormKey.currentState!.validate()) return;
    final profile = context.read<ProfileProvider>();
    final ok = await profile.updateName(_nameController.text.trim());
    if (!mounted) return;
    showAppMessage(
      context,
      ok ? 'Профіль оновлено' : profile.errorMessage ?? 'Помилка',
      isError: !ok,
    );
  }

  Future<void> _changePassword() async {
    if (!_passwordFormKey.currentState!.validate()) return;
    final profile = context.read<ProfileProvider>();
    final ok = await profile.changePassword(
      currentPassword: _oldPasswordController.text,
      newPassword: _newPasswordController.text,
    );
    if (!mounted) return;
    if (ok) {
      showAppMessage(context, 'Пароль змінено');
      _passwordFormKey.currentState!.reset();
      _oldPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
    } else {
      showAppMessage(context, profile.errorMessage ?? 'Помилка', isError: true);
    }
  }

  /// Значення, яке повертає діалог, коли користувач хоче своє фото.
  static const _uploadOwn = '__upload__';

  /// Вибір фото профілю: власне фото з пристрою (Supabase Storage, ЛР6)
  /// або одне з готових зображень.
  Future<void> _changePhoto() async {
    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.card,
        title: const Text('Оберіть фото'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OutlinedButton.icon(
              onPressed: () => Navigator.pop(dialogContext, _uploadOwn),
              icon: const Icon(Icons.upload_outlined),
              label: const Text('Завантажити з пристрою'),
            ),
            const SizedBox(height: 16),
            const Text(
              'або оберіть готове:',
              style: TextStyle(fontSize: 13, color: AppColors.muted),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final url in _avatarUrls)
                  GestureDetector(
                    onTap: () => Navigator.pop(dialogContext, url),
                    child: CircleAvatar(
                      radius: 30,
                      backgroundColor: AppColors.line,
                      backgroundImage: NetworkImage(url),
                    ),
                  ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Скасувати'),
          ),
        ],
      ),
    );
    if (selected == null || !mounted) return;

    final profile = context.read<ProfileProvider>();
    final bool ok;
    if (selected == _uploadOwn) {
      final picked = await pickImage(context);
      if (picked == null || !mounted) return;
      ok = await profile.uploadPhoto(
        bytes: picked.bytes,
        fileName: picked.name,
      );
    } else {
      ok = await profile.updatePhoto(selected);
    }
    if (!mounted) return;
    showAppMessage(
      context,
      ok ? 'Фото оновлено' : profile.errorMessage ?? 'Помилка',
      isError: !ok,
    );
  }

  /// Тестова нефатальна помилка для перевірки Crashlytics / Sentry (ЛР4).
  Future<void> _sendTestError() async {
    try {
      throw Exception('Тестова помилка з екрана профілю');
    } catch (error, stackTrace) {
      if (kIsWeb) {
        await Sentry.captureException(error, stackTrace: stackTrace);
      } else {
        await FirebaseCrashlytics.instance.recordError(
          error,
          stackTrace,
          reason: 'Перевірка інтеграції Crashlytics',
          fatal: false,
        );
      }
    }
    if (mounted) {
      showAppMessage(
        context,
        kIsWeb
            ? 'Тестову помилку надіслано в Sentry'
            : 'Тестову помилку надіслано в Crashlytics',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageHeader(
            title: 'Профіль',
            subtitle: 'Особисті дані та безпека',
          ),
          const SizedBox(height: 22),
          LayoutBuilder(
            builder: (context, constraints) {
              final personalCard = _PersonalDataCard(
                formKey: _profileFormKey,
                initials: profile.initials,
                photoUrl: profile.photoUrl,
                email: profile.email,
                nameController: _nameController,
                isSaving: profile.isSavingName,
                isUpdatingPhoto: profile.isUpdatingPhoto,
                onSave: _saveProfile,
                onChangePhoto: _changePhoto,
              );
              final passwordCard = _PasswordCard(
                formKey: _passwordFormKey,
                oldPasswordController: _oldPasswordController,
                newPasswordController: _newPasswordController,
                confirmPasswordController: _confirmPasswordController,
                isLoading: profile.isChangingPassword,
                onSubmit: _changePassword,
              );
              if (constraints.maxWidth > 700) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 2, child: personalCard),
                    const SizedBox(width: 16),
                    Expanded(flex: 1, child: passwordCard),
                  ],
                );
              }
              return Column(
                children: [
                  personalCard,
                  const SizedBox(height: 16),
                  passwordCard,
                ],
              );
            },
          ),
          const SizedBox(height: 22),
          // Кнопка для перевірки Crashlytics (ЛР4)
          TextButton.icon(
            onPressed: _sendTestError,
            icon: const Icon(
              Icons.bug_report_outlined,
              color: AppColors.muted,
              size: 18,
            ),
            label: const Text(
              'Надіслати тестову помилку',
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

/// Картка "Особисті дані": аватар, зміна фото, ім'я, email, збереження.
class _PersonalDataCard extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final String initials;
  final String? photoUrl;
  final String email;
  final TextEditingController nameController;
  final bool isSaving;
  final bool isUpdatingPhoto;
  final VoidCallback onSave;
  final VoidCallback onChangePhoto;

  const _PersonalDataCard({
    required this.formKey,
    required this.initials,
    required this.photoUrl,
    required this.email,
    required this.nameController,
    required this.isSaving,
    required this.isUpdatingPhoto,
    required this.onSave,
    required this.onChangePhoto,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedCard(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.accent,
                  backgroundImage: photoUrl != null
                      ? NetworkImage(
                          photoUrl!,
                          webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                        )
                      : null,
                  child: photoUrl == null
                      ? Text(
                          initials,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 14),
                OutlinedButton(
                  onPressed: isUpdatingPhoto ? null : onChangePhoto,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.ink,
                    side: const BorderSide(color: AppColors.line),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(7),
                    ),
                  ),
                  child: Text(
                    isUpdatingPhoto ? 'оновлення...' : 'змінити фото',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            AppTextField(
              label: "Ім'я",
              controller: nameController,
              validator: Validators.name,
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Email',
              initialValue: email,
              keyboardType: TextInputType.emailAddress,
              readOnly: true,
            ),
            const SizedBox(height: 18),
            AppButton(
              label: isSaving ? 'Збереження...' : 'Зберегти зміни',
              fullWidth: false,
              onPressed: isSaving ? null : onSave,
            ),
          ],
        ),
      ),
    );
  }
}

/// Картка "Зміна пароля": поточний/новий пароль та кнопка оновлення.
class _PasswordCard extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController oldPasswordController;
  final TextEditingController newPasswordController;
  final TextEditingController confirmPasswordController;
  final bool isLoading;
  final VoidCallback onSubmit;

  const _PasswordCard({
    required this.formKey,
    required this.oldPasswordController,
    required this.newPasswordController,
    required this.confirmPasswordController,
    required this.isLoading,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedCard(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Зміна пароля',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Поточний пароль',
              controller: oldPasswordController,
              obscureText: true,
              validator: Validators.required,
            ),
            const SizedBox(height: 14),
            AppTextField(
              label: 'Новий пароль',
              controller: newPasswordController,
              obscureText: true,
              validator: Validators.password,
            ),
            const SizedBox(height: 14),
            AppTextField(
              label: 'Повторіть новий пароль',
              controller: confirmPasswordController,
              obscureText: true,
              validator: (value) {
                if (value != newPasswordController.text) {
                  return 'Паролі не співпадають';
                }
                return null;
              },
            ),
            const SizedBox(height: 18),
            AppButton(
              label: isLoading ? 'Зачекайте...' : 'Оновити пароль',
              style: AppButtonStyle.ghost,
              fullWidth: false,
              onPressed: isLoading ? null : onSubmit,
            ),
          ],
        ),
      ),
    );
  }
}
