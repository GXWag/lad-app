import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/sync/sync_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../widgets/surfaces.dart';
import 'sync_setup_screen.dart';

class SyncSettingsCard extends StatefulWidget {
  const SyncSettingsCard({super.key});

  @override
  State<SyncSettingsCard> createState() => _SyncSettingsCardState();
}

class _SyncSettingsCardState extends State<SyncSettingsCard> {
  bool _busy = false;
  bool _started = false;
  SavedSync? _saved;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load();
  }

  SyncService get _service {
    final controller = AppScope.of(context);
    return SyncService(db: controller.db, deviceId: controller.deviceId);
  }

  Future<void> _load() async {
    try {
      final saved = await _service.loadSaved();
      if (!mounted) return;
      setState(() {
        _saved = saved;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
      });
    }
  }

  Future<void> _openSetup() async {
    final configured = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const SyncSetupScreen()),
    );
    if (!mounted) return;
    if (configured == true) {
      await AppScope.of(context).reloadAll();
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Синхронизация настроена'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _sync() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await _service.syncSaved();
      if (!mounted) return;
      await AppScope.of(context).reloadAll();
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.importedRows > 0
                ? 'Синхронизировано · обновлено ${result.importedRows} строк'
                : 'Синхронизировано · изменений нет',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.toString();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.coralInk,
        ),
      );
    }
  }

  Future<void> _disconnect() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Отключить синхронизацию?'),
        content: const Text(
          'Данные останутся на этом устройстве. Логин и пароль приложения будут удалены.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Отключить'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _service.disconnect();
    if (!mounted) return;
    await AppScope.of(context).reloadAll();
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Синхронизация отключена'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    if (_saved == null) {
      return ClayCard(
        color: AppColors.skyTile,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const ClayIcon(asset: 'assets/icons/globe.png', size: 38),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Синхронизация',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Локальный режим · данные только на этом устройстве',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _openSetup,
                  child: const Text(
                    'Настроить',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.violet,
                    ),
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: const TextStyle(fontSize: 10, color: AppColors.coralInk),
              ),
            ],
          ],
        ),
      );
    }

    final lastSync = controller.lastSyncAt;
    final lastLabel = lastSync == null
        ? 'ещё не синхронизировалось'
        : DateFormat('d MMM, HH:mm', 'ru_RU').format(lastSync);
    return ClayCard(
      color: AppColors.mintTile,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const ClayIcon(asset: 'assets/icons/globe.png', size: 38),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Облако Mail',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      _saved!.login,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 9.5,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.lock_rounded,
                      size: 10,
                      color: AppColors.mintInk,
                    ),
                    SizedBox(width: 3),
                    Text(
                      'E2EE',
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.mintInk,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Последняя синхронизация: $lastLabel',
            style: const TextStyle(fontSize: 9.5, color: AppColors.inkMuted),
          ),
          if (_error != null) ...[
            const SizedBox(height: 6),
            Text(
              _error!,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10,
                height: 1.3,
                color: AppColors.coralInk,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: _busy ? null : _sync,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 150),
                    opacity: _busy ? 0.55 : 1,
                    child: Container(
                      height: 38,
                      decoration: BoxDecoration(
                        gradient: AppGradients.primary,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Center(
                        child: _busy
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.white,
                                ),
                              )
                            : const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.sync_rounded,
                                    size: 16,
                                    color: AppColors.white,
                                  ),
                                  SizedBox(width: 5),
                                  Text(
                                    'Синхронизировать',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.white,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              TextButton(
                onPressed: _busy ? null : _disconnect,
                child: const Text(
                  'Отключить',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.coralInk,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
