import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/app_text_field.dart';
import '../core/widgets/app_button.dart';
import '../core/validators.dart';
import '../providers/auth_provider.dart';

/// Екран авторизації та реєстрації.
/// Перемикається між режимами "Вхід" / "Реєстрація" одним і тим самим
/// віджетом, а відновлення пароля показується як окремий діалог.
/// Стан запиту (завантаження, помилка) зберігається в AuthProvider.
/// Після успішного входу Consumer у main.dart сам відкриває головну.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();

  // Ефемерний стан: режим "вхід/реєстрація" потрібен лише цьому екрану,
  // тому він лишається у setState, а не в провайдері.
  bool _isLogin = true;

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _nameController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _showMessage(String text, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: isError ? AppColors.red : AppColors.ink,
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    // read — лише викликаємо метод, перебудовувати цей виклик не потрібно.
    final auth = context.read<AuthProvider>();
    final ok = _isLogin
        ? await auth.signIn(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          )
        : await auth.signUp(
            name: _nameController.text.trim(),
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );

    if (!ok && mounted) {
      _showMessage(auth.errorMessage ?? 'Сталася помилка', isError: true);
    }
  }

  void _showForgotPasswordDialog() {
    showDialog(
      context: context,
      builder: (_) => _ForgotPasswordDialog(
        initialEmail: _emailController.text.trim(),
        onResult: _showMessage,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // watch — екран перебудується, коли в AuthProvider зміниться isLoading.
    final isLoading = context.watch<AuthProvider>().isLoading;

    return Scaffold(
      backgroundColor: AppColors.paper,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.ink, width: 1.5),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.ink,
                      offset: Offset(6, 6),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: const [
                          Text(
                            '◆',
                            style: TextStyle(color: AppColors.accent, fontSize: 14),
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Кресля',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: AppColors.ink,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _isLogin
                            ? 'Вхід до планувальника ремонту'
                            : 'Створення нового акаунта',
                        style: const TextStyle(fontSize: 13, color: AppColors.muted),
                      ),
                      const SizedBox(height: 24),

                      if (!_isLogin) ...[
                        AppTextField(
                          label: "Ім'я",
                          hint: 'Ваше ім\'я',
                          controller: _nameController,
                          validator: Validators.name,
                        ),
                        const SizedBox(height: 14),
                      ],

                      AppTextField(
                        label: 'Email',
                        hint: 'you@mail.com',
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        validator: Validators.email,
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        label: 'Пароль',
                        hint: '••••••',
                        controller: _passwordController,
                        obscureText: true,
                        // При вході довжину не перевіряємо — це зробить Firebase
                        validator:
                            _isLogin ? Validators.required : Validators.password,
                      ),

                      if (!_isLogin) ...[
                        const SizedBox(height: 14),
                        AppTextField(
                          label: 'Повторіть пароль',
                          hint: '••••••',
                          controller: _confirmPasswordController,
                          obscureText: true,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Повторіть пароль';
                            }
                            if (value != _passwordController.text) {
                              return 'Паролі не співпадають';
                            }
                            return null;
                          },
                        ),
                      ],
                      const SizedBox(height: 20),

                      AppButton(
                        label: isLoading
                            ? 'Зачекайте...'
                            : (_isLogin ? 'Увійти' : 'Зареєструватися'),
                        // Поки йде запит — кнопка заблокована
                        onPressed: isLoading ? null : _submit,
                      ),
                      const SizedBox(height: 16),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          TextButton(
                            onPressed: isLoading
                                ? null
                                : () {
                                    _formKey.currentState?.reset();
                                    setState(() => _isLogin = !_isLogin);
                                  },
                            style: TextButton.styleFrom(padding: EdgeInsets.zero),
                            child: Text(
                              _isLogin ? 'Створити акаунт' : 'Вже маю акаунт',
                              style: const TextStyle(
                                color: AppColors.inkLight,
                                fontSize: 13,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                          if (_isLogin)
                            TextButton(
                              onPressed: isLoading ? null : _showForgotPasswordDialog,
                              style: TextButton.styleFrom(padding: EdgeInsets.zero),
                              child: const Text(
                                'Забули пароль?',
                                style: TextStyle(
                                  color: AppColors.inkLight,
                                  fontSize: 13,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Діалог відновлення пароля через email.
class _ForgotPasswordDialog extends StatefulWidget {
  final String initialEmail;
  final void Function(String text, {bool isError}) onResult;

  const _ForgotPasswordDialog({
    required this.initialEmail,
    required this.onResult,
  });

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _emailController = TextEditingController(text: widget.initialEmail);

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    final email = _emailController.text.trim();
    final ok = await auth.sendPasswordReset(email);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
      widget.onResult('Лист для відновлення пароля надіслано на $email');
    } else {
      widget.onResult(auth.errorMessage ?? 'Сталася помилка', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<AuthProvider>().isSendingReset;

    return AlertDialog(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AppColors.ink, width: 1.5),
      ),
      title: const Text('Відновлення пароля'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Введіть email — ми надішлемо посилання для скидання пароля.',
              style: TextStyle(fontSize: 13, color: AppColors.muted),
            ),
            const SizedBox(height: 14),
            AppTextField(
              label: 'Email',
              hint: 'you@mail.com',
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              validator: Validators.email,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: isLoading ? null : () => Navigator.pop(context),
          child: const Text('Скасувати', style: TextStyle(color: AppColors.muted)),
        ),
        AppButton(
          label: isLoading ? 'Надсилання...' : 'Надіслати',
          fullWidth: false,
          onPressed: isLoading ? null : _send,
        ),
      ],
    );
  }
}
