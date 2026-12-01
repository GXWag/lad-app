import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/sync/sync_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';
import '../../widgets/surfaces.dart';

class SyncSetupScreen extends StatefulWidget {
  const SyncSetupScreen({super.key});

  @override
  State<SyncSetupScreen> createState() => _SyncSetupScreenState();
}

class _SyncSetupScreenState extends State<SyncSetupScreen> {
  final _loginController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passphraseController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscurePassphrase = true;
  bool _busy = false;
  String? _busyAction;
  String? _error;

  @override
  void dispose() {
    _loginController.dispose();
    _passwordController.dispose();
    _passphraseController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (!_validate()) return;
    await _run(action: 'create');
  }

  Future<void> _join() async {
    if (!_validate()) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Подключиться к облаку?'),
        content: const Text(
          'Локальные операции, задачи и счета на этом устройстве будут заменены данными из облака. Это действие нельзя отменить.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Подключиться'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _run(action: 'join');
  }

  bool _validate() {
    final login = _loginController.text.trim();
    final password = _passwordController.text.trim();
    final passphrase = _passphraseController.text;
    final confirm = _confirmController.text;
    String? error;
    if (login.isEmpty) {
      error = 'Укажи логин Mail.ru';
    } else if (password.isEmpty) {
      error = 'Укажи пароль для внешнего приложения';
    } else if (passphrase.length < 8) {
      error = 'Парольная фраза должна быть не короче 8 символов';
    } else if (confirm != passphrase) {
      error = 'Парольные фразы не совпадают';
    }
    setState(() => _error = error);
    return error == null;
  }

  Future<void> _run({required String action}) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _busyAction = action;
      _error = null;
    });
    final controller = AppScope.of(context);
    final service = SyncService(
      db: controller.db,
      deviceId: controller.deviceId,
    );
    try {
      if (action == 'create') {
        await service.createWorkspace(
          login: _loginController.text.trim(),
          password: _passwordController.text.trim(),
          passphrase: _passphraseController.text,
        );
      } else {
        await service.joinWorkspace(
          login: _loginController.text.trim(),
          password: _passwordController.text.trim(),
          passphrase: _passphraseController.text,
        );
      }
      await controller.reloadAll();
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _busyAction = null;
        _error = error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          const Positioned.fill(child: AmbientBackground()),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 20, 8),
                  child: Row(
                    children: [
                      _RoundButton(
                        icon: Icons.arrow_back_rounded,
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Синхронизация',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.6,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 680),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            GlassCard(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const ClayIcon(
                                    asset: 'assets/icons/globe.png',
                                    size: 42,
                                  ),
                                  const SizedBox(width: 12),
                                  const Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Облако Mail',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.ink,
                                          ),
                                        ),
                                        SizedBox(height: 3),
                                        Text(
                                          'WebDAV · webdav.cloud.mail.ru',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            color: AppColors.inkMuted,
                                          ),
                                        ),
                                        SizedBox(height: 8),
                                        Text(
                                          'Данные шифруются на устройстве. В облаке лежат только зашифрованные файлы. Парольная фраза нигде не сохраняется.',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            height: 1.4,
                                            color: AppColors.inkSoft,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            ClayCard(
                              color: const Color(0xFFFFFBF5),
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Доступ к облаку',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  _Field(
                                    label: 'Логин Mail.ru',
                                    child: TextField(
                                      controller: _loginController,
                                      keyboardType: TextInputType.emailAddress,
                                      autocorrect: false,
                                      enabled: !_busy,
                                      decoration: _inputDecoration(
                                        'name@mail.ru',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  _Field(
                                    label: 'Пароль для внешнего приложения',
                                    child: TextField(
                                      controller: _passwordController,
                                      obscureText: _obscurePassword,
                                      enabled: !_busy,
                                      decoration:
                                          _inputDecoration(
                                            'Не основной пароль',
                                          ).copyWith(
                                            suffixIcon: IconButton(
                                              onPressed: () => setState(
                                                () => _obscurePassword =
                                                    !_obscurePassword,
                                              ),
                                              icon: Icon(
                                                _obscurePassword
                                                    ? Icons.visibility_outlined
                                                    : Icons
                                                          .visibility_off_outlined,
                                                size: 18,
                                                color: AppColors.inkMuted,
                                              ),
                                            ),
                                          ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Создай пароль в Mail.ru: Настройки → Безопасность → Пароли для внешних приложений.',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      height: 1.35,
                                      color: AppColors.inkMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            ClayCard(
                              color: AppColors.lavender,
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Row(
                                    children: [
                                      Icon(
                                        Icons.lock_outline_rounded,
                                        size: 17,
                                        color: AppColors.violet,
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        'Парольная фраза',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.ink,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Она защищает данные. Запомни её: без неё новое устройство не сможет подключиться.',
                                    style: TextStyle(
                                      fontSize: 10,
                                      height: 1.35,
                                      color: AppColors.inkSoft,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  _Field(
                                    label: 'Парольная фраза',
                                    child: TextField(
                                      controller: _passphraseController,
                                      obscureText: _obscurePassphrase,
                                      enabled: !_busy,
                                      decoration:
                                          _inputDecoration(
                                            'Минимум 8 символов',
                                          ).copyWith(
                                            suffixIcon: IconButton(
                                              onPressed: () => setState(
                                                () => _obscurePassphrase =
                                                    !_obscurePassphrase,
                                              ),
                                              icon: Icon(
                                                _obscurePassphrase
                                                    ? Icons.visibility_outlined
                                                    : Icons
                                                          .visibility_off_outlined,
                                                size: 18,
                                                color: AppColors.inkMuted,
                                              ),
                                            ),
                                          ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  _Field(
                                    label: 'Повтори парольную фразу',
                                    child: TextField(
                                      controller: _confirmController,
                                      obscureText: _obscurePassphrase,
                                      enabled: !_busy,
                                      decoration: _inputDecoration('Ещё раз'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (_error != null) ...[
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.peach,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: AppColors.coral.withValues(
                                      alpha: 0.35,
                                    ),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(
                                      Icons.error_outline_rounded,
                                      size: 18,
                                      color: AppColors.coralInk,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _error!,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          height: 1.35,
                                          color: AppColors.coralInk,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 18),
                            _ActionButton(
                              title: 'Создать новое облако',
                              subtitle: 'Загрузить данные с этого устройства и защитить их парольной фразой',
                              busy: _busy && _busyAction == 'create',
                              enabled: !_busy,
                              onTap: _create,
                            ),
                            const SizedBox(height: 10),
                            _ActionButton(
                              title: 'Подключиться к существующему',
                              subtitle: 'Заменить локальные данные тем, что уже лежит в облаке',
                              busy: _busy && _busyAction == 'join',
                              enabled: !_busy,
                              outlined: true,
                              onTap: _join,
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'Совет: создай облако на основном устройстве, а на остальных выбирай «Подключиться».',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 9.5,
                                height: 1.35,
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 12, color: AppColors.inkMuted),
      filled: true,
      fillColor: AppColors.white.withValues(alpha: 0.55),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide(color: AppColors.white.withValues(alpha: 0.72)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: AppColors.violet, width: 1.3),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: AppColors.coral, width: 1.3),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: AppColors.inkSoft,
          ),
        ),
        const SizedBox(height: 5),
        child,
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.title,
    required this.subtitle,
    required this.busy,
    required this.enabled,
    required this.onTap,
    this.outlined = false,
  });

  final String title;
  final String subtitle;
  final bool busy;
  final bool enabled;
  final VoidCallback onTap;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            gradient: outlined ? null : AppGradients.primary,
            color: outlined ? AppColors.white.withValues(alpha: 0.55) : null,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: outlined
                  ? AppColors.violet.withValues(alpha: 0.3)
                  : AppColors.white.withValues(alpha: 0.6),
              width: 1,
            ),
            boxShadow: outlined ? null : AppShadows.fab,
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: outlined
                      ? AppColors.lavender
                      : AppColors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: busy
                    ? Padding(
                        padding: const EdgeInsets.all(9),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: outlined ? AppColors.violet : AppColors.white,
                        ),
                      )
                    : Icon(
                        outlined
                            ? Icons.download_rounded
                            : Icons.cloud_upload_outlined,
                        size: 19,
                        color: outlined ? AppColors.violet : AppColors.white,
                      ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: outlined ? AppColors.ink : AppColors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 9.5,
                        height: 1.25,
                        color: outlined
                            ? AppColors.inkMuted
                            : AppColors.white.withValues(alpha: 0.78),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: outlined
                    ? AppColors.inkMuted
                    : AppColors.white.withValues(alpha: 0.8),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.white.withValues(alpha: 0.58),
          shape: BoxShape.circle,
          border: Border.all(
            color: AppColors.white.withValues(alpha: 0.75),
            width: 1,
          ),
        ),
        child: Icon(icon, size: 20, color: AppColors.inkSoft),
      ),
    );
  }
}
