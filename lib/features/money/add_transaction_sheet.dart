import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_controller.dart';
import '../../core/models/account.dart';
import '../../core/models/category.dart';
import '../../core/models/money_transaction.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../widgets/surfaces.dart';

Future<void> openTransactionSheet(
  BuildContext context, {
  required AppController controller,
  TransactionKind kind = TransactionKind.expense,
  DateTime? initialDate,
  MoneyTransaction? transaction,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.ink.withValues(alpha: 0.28),
    builder: (_) => _TransactionSheet(
      controller: controller,
      initialKind: kind,
      initialDate: initialDate,
      transaction: transaction,
    ),
  );
}

class _TransactionSheet extends StatefulWidget {
  const _TransactionSheet({
    required this.controller,
    required this.initialKind,
    this.initialDate,
    this.transaction,
  });

  final AppController controller;
  final TransactionKind initialKind;
  final DateTime? initialDate;
  final MoneyTransaction? transaction;

  @override
  State<_TransactionSheet> createState() => _TransactionSheetState();
}

class _TransactionSheetState extends State<_TransactionSheet> {
  late TransactionKind _kind;
  late String _amountRaw;
  late String _date;
  late String _note;
  String? _categoryId;
  String? _accountId;
  String? _toAccountId;
  bool _saving = false;

  bool get _isEditing => widget.transaction != null;
  List<Account> get _accounts => widget.controller.activeAccounts;
  List<Category> get _categories => _kind == TransactionKind.expense
      ? widget.controller.expenseCategories
      : widget.controller.incomeCategories;

  @override
  void initState() {
    super.initState();
    final transaction = widget.transaction;
    _kind = transaction?.kind ?? widget.initialKind;
    _amountRaw = transaction == null
        ? ''
        : rawAmountFromMinor(transaction.amountMinor);
    _date = transaction?.date ?? dateKey(widget.initialDate ?? DateTime.now());
    _note = transaction?.note ?? '';
    _accountId =
        transaction?.accountId ??
        (_accounts.isEmpty ? null : _accounts.first.id);
    _toAccountId =
        transaction?.toAccountId ??
        (_accounts.length > 1 ? _accounts[1].id : null);
    _categoryId = transaction?.categoryId;
    if (_kind != TransactionKind.transfer) {
      final valid = _categories.any((category) => category.id == _categoryId);
      if (!valid) {
        _categoryId = _categories.isEmpty ? null : _categories.first.id;
      }
    } else {
      _categoryId = null;
    }
    if (_toAccountId == _accountId && _accounts.length > 1) {
      _toAccountId = _accounts.firstWhere((a) => a.id != _accountId).id;
    }
  }

  void _setKind(TransactionKind kind) {
    if (_kind == kind) return;
    HapticFeedback.selectionClick();
    setState(() {
      _kind = kind;
      if (kind == TransactionKind.transfer) {
        _categoryId = null;
        if (_toAccountId == _accountId && _accounts.length > 1) {
          _toAccountId = _accounts.firstWhere((a) => a.id != _accountId).id;
        }
      } else {
        final list = kind == TransactionKind.expense
            ? widget.controller.expenseCategories
            : widget.controller.incomeCategories;
        final valid = list.any((category) => category.id == _categoryId);
        if (!valid) _categoryId = list.isEmpty ? null : list.first.id;
      }
    });
  }

  void _pressKey(String key) {
    HapticFeedback.selectionClick();
    setState(() {
      if (key == 'back') {
        if (_amountRaw.isNotEmpty) {
          _amountRaw = _amountRaw.substring(0, _amountRaw.length - 1);
        }
        return;
      }
      if (key == ',') {
        if (!_amountRaw.contains(',')) {
          _amountRaw = _amountRaw.isEmpty ? '0,' : '$_amountRaw,';
        }
        return;
      }
      final parts = _amountRaw.split(',');
      if (parts.length == 2 && parts[1].length >= 2) return;
      if (parts[0].length >= 9) return;
      if (_amountRaw == '0') {
        _amountRaw = key;
      } else {
        _amountRaw += key;
      }
    });
  }

  bool get _canSave {
    if (_saving) return false;
    final amount = parseMoneyInput(_amountRaw);
    if (amount == null || amount <= 0) return false;
    if (_accountId == null) return false;
    if (_kind == TransactionKind.transfer) {
      return _toAccountId != null && _toAccountId != _accountId;
    }
    return _categoryId != null;
  }

  Future<void> _save() async {
    if (!_canSave) return;
    final amount = parseMoneyInput(_amountRaw);
    if (amount == null) return;
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      if (_isEditing) {
        final old = widget.transaction!;
        final updated = old.copyWith(
          accountId: _accountId,
          toAccountId: _kind == TransactionKind.transfer ? _toAccountId : null,
          clearToAccount: _kind != TransactionKind.transfer,
          categoryId: _kind == TransactionKind.transfer ? null : _categoryId,
          clearCategory: _kind == TransactionKind.transfer,
          kind: _kind,
          amountMinor: amount,
          date: _date,
          note: _note,
          updatedAt: DateTime.now(),
        );
        await widget.controller.updateTransaction(updated);
        if (!mounted) return;
        HapticFeedback.mediumImpact();
        navigator.pop();
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Операция обновлена'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        final created = await widget.controller.addTransaction(
          accountId: _accountId!,
          toAccountId: _kind == TransactionKind.transfer ? _toAccountId : null,
          categoryId: _kind == TransactionKind.transfer ? null : _categoryId,
          kind: _kind,
          amountMinor: amount,
          date: _date,
          note: _note,
        );
        if (!mounted) return;
        HapticFeedback.mediumImpact();
        navigator.pop();
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              _kind == TransactionKind.expense
                  ? 'Расход добавлен'
                  : _kind == TransactionKind.income
                  ? 'Доход добавлен'
                  : 'Перевод добавлен',
            ),
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(
              label: 'Отменить',
              onPressed: () => widget.controller.deleteTransaction(created.id),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Удалить операцию?'),
        content: const Text('Это действие нельзя отменить.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    await widget.controller.deleteTransaction(widget.transaction!.id);
    if (!mounted) return;
    navigator.pop();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Операция удалена'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _pickDate() async {
    final current = parseDateKey(_date) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
      helpText: 'Дата операции',
    );
    if (picked == null) return;
    setState(() => _date = dateKey(picked));
  }

  Future<void> _editNote() async {
    final noteController = TextEditingController(text: _note);
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Заметка'),
        content: TextField(
          controller: noteController,
          autofocus: true,
          maxLines: 2,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'Например, продукты на неделю',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(noteController.text),
            child: const Text('Готово'),
          ),
        ],
      ),
    );
    noteController.dispose();
    if (result == null) return;
    setState(() => _note = result.trim());
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final height = math.min(screenHeight * 0.93, 860.0);
    final dateLabel = _date == todayKey()
        ? 'Сегодня'
        : shortDateWithWeekday(_date);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: Container(
            height: height,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFFFFCF7), Color(0xFFFFF2E8)],
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(32),
              ),
              border: Border.all(
                color: AppColors.white.withValues(alpha: 0.8),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.ink.withValues(alpha: 0.22),
                  blurRadius: 40,
                  offset: const Offset(0, -10),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.inkMuted.withValues(alpha: 0.28),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  _buildHeader(),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 6),
                          Text(
                            'Сумма',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.inkSoft.withValues(alpha: 0.9),
                            ),
                          ),
                          FittedBox(
                            alignment: Alignment.centerLeft,
                            fit: BoxFit.scaleDown,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  formatAmountInput(_amountRaw),
                                  style: const TextStyle(
                                    fontSize: 42,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -1.6,
                                    height: 1.1,
                                    color: AppColors.ink,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '₽',
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.inkSoft.withValues(
                                      alpha: 0.9,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          _buildKindTabs(),
                          const SizedBox(height: 18),
                          if (_kind == TransactionKind.transfer)
                            _buildTransferAccounts()
                          else ...[
                            _SectionLabel(
                              title: 'Категория',
                              trailing: _categories.length > 8
                                  ? '${_categories.length}'
                                  : null,
                            ),
                            const SizedBox(height: 8),
                            _buildCategoryGrid(),
                            const SizedBox(height: 16),
                            const _SectionLabel(title: 'Счёт'),
                            const SizedBox(height: 8),
                            _buildAccountChips(
                              selectedId: _accountId,
                              onSelected: (id) =>
                                  setState(() => _accountId = id),
                            ),
                          ],
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: _InfoChip(
                                  icon: Icons.calendar_today_rounded,
                                  label: dateLabel,
                                  onTap: _pickDate,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _InfoChip(
                                  icon: Icons.edit_note_rounded,
                                  label: _note.isEmpty ? 'Заметка' : _note,
                                  onTap: _editNote,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ),
                  _buildBottomArea(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 2),
      child: Row(
        children: [
          _RoundButton(
            icon: Icons.close_rounded,
            onTap: () => Navigator.of(context).pop(),
          ),
          const Spacer(),
          Text(
            _isEditing ? 'Операция' : 'Новая операция',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const Spacer(),
          if (_isEditing)
            _RoundButton(
              icon: Icons.delete_outline_rounded,
              color: AppColors.coralDeep,
              onTap: _delete,
            )
          else
            const SizedBox(width: 40),
        ],
      ),
    );
  }

  Widget _buildKindTabs() {
    const tabs = [
      (
        TransactionKind.expense,
        'Расход',
        Icons.remove_rounded,
        AppColors.peach,
        AppColors.coralInk,
      ),
      (
        TransactionKind.income,
        'Доход',
        Icons.add_rounded,
        AppColors.mintTile,
        AppColors.mintInk,
      ),
      (
        TransactionKind.transfer,
        'Перевод',
        Icons.swap_horiz_rounded,
        AppColors.lavender,
        AppColors.violet,
      ),
    ];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.56),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.white.withValues(alpha: 0.72),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          for (final tab in tabs)
            Expanded(
              child: GestureDetector(
                onTap: () => _setKind(tab.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    color: _kind == tab.$1 ? tab.$4 : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        tab.$3,
                        size: 15,
                        color: _kind == tab.$1 ? tab.$5 : AppColors.inkMuted,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        tab.$2,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _kind == tab.$1 ? tab.$5 : AppColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCategoryGrid() {
    if (_categories.isEmpty) {
      return const Text(
        'Нет категорий. Добавь их в настройках.',
        style: TextStyle(fontSize: 12, color: AppColors.inkMuted),
      );
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: _categories.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 7,
        crossAxisSpacing: 7,
        childAspectRatio: 1.02,
      ),
      itemBuilder: (context, index) {
        final category = _categories[index];
        final selected = category.id == _categoryId;
        return GestureDetector(
          onTap: () => setState(() => _categoryId = category.id),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            decoration: BoxDecoration(
              color: selected
                  ? AppColors.violet.withValues(alpha: 0.1)
                  : AppColors.white.withValues(alpha: 0.38),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected
                    ? AppColors.violet.withValues(alpha: 0.42)
                    : AppColors.white.withValues(alpha: 0.6),
                width: 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ClayIcon(
                  asset: category.icon,
                  size: 34,
                  background: Color(category.color).withValues(alpha: 0.8),
                ),
                const SizedBox(height: 4),
                Text(
                  category.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? AppColors.violet : AppColors.inkSoft,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAccountChips({
    required String? selectedId,
    required ValueChanged<String> onSelected,
  }) {
    if (_accounts.isEmpty) {
      return const Text(
        'Нет счетов. Добавь счёт в настройках.',
        style: TextStyle(fontSize: 12, color: AppColors.inkMuted),
      );
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < _accounts.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            _AccountChip(
              account: _accounts[i],
              selected: _accounts[i].id == selectedId,
              onTap: () => onSelected(_accounts[i].id),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTransferAccounts() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionLabel(title: 'Откуда'),
        const SizedBox(height: 8),
        _buildAccountChips(
          selectedId: _accountId,
          onSelected: (id) => setState(() {
            _accountId = id;
            if (_toAccountId == id) {
              final other = _accounts.where((a) => a.id != id).toList();
              _toAccountId = other.isEmpty ? null : other.first.id;
            }
          }),
        ),
        const SizedBox(height: 14),
        const _SectionLabel(title: 'Куда'),
        const SizedBox(height: 8),
        _buildAccountChips(
          selectedId: _toAccountId,
          onSelected: (id) => setState(() => _toAccountId = id),
        ),
      ],
    );
  }

  Widget _buildBottomArea() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.28),
        border: Border(
          top: BorderSide(
            color: AppColors.white.withValues(alpha: 0.7),
            width: 1,
          ),
        ),
      ),
      child: Column(
        children: [
          for (final row in const [
            ['1', '2', '3'],
            ['4', '5', '6'],
            ['7', '8', '9'],
            [',', '0', 'back'],
          ]) ...[
            SizedBox(
              height: 46,
              child: Row(
                children: [
                  for (var i = 0; i < row.length; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    Expanded(
                      child: _KeyButton(
                        label: row[i],
                        onTap: () => _pressKey(row[i]),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
          const SizedBox(height: 4),
          GestureDetector(
            onTap: _canSave ? _save : null,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 150),
              opacity: _canSave ? 1 : 0.45,
              child: Container(
                height: 52,
                decoration: BoxDecoration(
                  gradient: AppGradients.primary,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: _canSave ? AppShadows.fab : null,
                ),
                child: Center(
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.white,
                          ),
                        )
                      : const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check_rounded,
                              size: 20,
                              color: AppColors.white,
                            ),
                            SizedBox(width: 7),
                            Text(
                              'Сохранить',
                              style: TextStyle(
                                fontSize: 14,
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
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.inkSoft,
          ),
        ),
        if (trailing != null) ...[
          const Spacer(),
          Text(
            trailing!,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppColors.inkMuted,
            ),
          ),
        ],
      ],
    );
  }
}

class _AccountChip extends StatelessWidget {
  const _AccountChip({
    required this.account,
    required this.selected,
    required this.onTap,
  });

  final Account account;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.violet.withValues(alpha: 0.1)
              : AppColors.white.withValues(alpha: 0.52),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: selected
                ? AppColors.violet.withValues(alpha: 0.4)
                : AppColors.white.withValues(alpha: 0.7),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 22,
              height: 22,
              child: Image.asset(account.icon, fit: BoxFit.contain),
            ),
            const SizedBox(width: 6),
            Text(
              account.name,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? AppColors.violet : AppColors.inkSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.white.withValues(alpha: 0.52),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: AppColors.white.withValues(alpha: 0.72),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 15, color: AppColors.inkMuted),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkSoft,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.onTap,
    this.color = AppColors.inkSoft,
  });

  final IconData icon;
  final VoidCallback onTap;
  final Color color;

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
            color: AppColors.white.withValues(alpha: 0.72),
            width: 1,
          ),
        ),
        child: Icon(icon, size: 20, color: color),
      ),
    );
  }
}

class _KeyButton extends StatelessWidget {
  const _KeyButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.white.withValues(alpha: 0.52),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.white.withValues(alpha: 0.7),
              width: 1,
            ),
          ),
          child: Center(
            child: label == 'back'
                ? const Icon(
                    Icons.backspace_outlined,
                    size: 20,
                    color: AppColors.inkSoft,
                  )
                : Text(
                    label,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
