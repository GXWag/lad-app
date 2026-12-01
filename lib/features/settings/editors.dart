import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../core/app_scope.dart';
import '../../core/models/account.dart';
import '../../core/models/category.dart';
import '../../core/models/project.dart';
import '../../core/utils/money.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';

const _iconChoices = <String>[
  'assets/icons/money_bag.png',
  'assets/icons/credit_card.png',
  'assets/icons/bank.png',
  'assets/icons/shopping_cart.png',
  'assets/icons/pot_of_food.png',
  'assets/icons/automobile.png',
  'assets/icons/house.png',
  'assets/icons/heart.png',
  'assets/icons/party.png',
  'assets/icons/gift.png',
  'assets/icons/globe.png',
  'assets/icons/light_bulb.png',
  'assets/icons/money_wings.png',
  'assets/icons/check_mark.png',
  'assets/icons/bar_chart.png',
  'assets/icons/rocket.png',
];

const _colorChoices = <int>[
  0xFFFFE4DA,
  0xFFDDF6EC,
  0xFFFFF1CF,
  0xFFEDE5FF,
  0xFFE3F0FF,
  0xFFFFF9F1,
  0xFFFFD6E8,
  0xFFDDF2FF,
];

Future<void> openAccountEditor(BuildContext context, {Account? account}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.ink.withValues(alpha: 0.28),
    builder: (_) => _AccountEditor(account: account),
  );
}

Future<void> openCategoryEditor(BuildContext context, {Category? category}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.ink.withValues(alpha: 0.28),
    builder: (_) => _CategoryEditor(category: category),
  );
}

Future<void> openProjectEditor(BuildContext context, {Project? project}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.ink.withValues(alpha: 0.28),
    builder: (_) => _ProjectEditor(project: project),
  );
}

class _AccountEditor extends StatefulWidget {
  const _AccountEditor({this.account});

  final Account? account;

  @override
  State<_AccountEditor> createState() => _AccountEditorState();
}

class _AccountEditorState extends State<_AccountEditor> {
  late final TextEditingController _nameController;
  late final TextEditingController _balanceController;
  late AccountKind _kind;
  late String _icon;
  late int _color;
  bool _saving = false;

  bool get _editing => widget.account != null;

  @override
  void initState() {
    super.initState();
    final account = widget.account;
    _nameController = TextEditingController(text: account?.name ?? '');
    _balanceController = TextEditingController(
      text: account == null || account.openingBalanceMinor == 0
          ? ''
          : formatAmountForInput(account.openingBalanceMinor),
    );
    _kind = account?.kind ?? AccountKind.card;
    _icon = account?.icon ?? 'assets/icons/credit_card.png';
    _color = account?.color ?? 0xFFEDE5FF;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty || _saving) return;
    setState(() => _saving = true);
    final controller = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final now = DateTime.now();
    final openingBalance = _balanceController.text.trim().isEmpty
        ? 0
        : (parseMoneyInput(_balanceController.text) ?? 0);
    try {
      final account = _editing
          ? widget.account!.copyWith(
              name: name,
              kind: _kind,
              openingBalanceMinor: openingBalance,
              icon: _icon,
              color: _color,
              updatedAt: now,
            )
          : Account(
              id: const Uuid().v4(),
              name: name,
              kind: _kind,
              openingBalanceMinor: openingBalance,
              color: _color,
              icon: _icon,
              createdAt: now,
              updatedAt: now,
            );
      await controller.saveAccount(account);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(_editing ? 'Счёт обновлён' : 'Счёт добавлен'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final controller = AppScope.of(context);
    if (controller.activeAccounts.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Нельзя удалить единственный счёт. Сначала добавь другой.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Удалить счёт?'),
        content: const Text(
          'Счёт скроется из списка. Старые операции сохранятся, но остаток этого счёта перестанет учитываться в общем балансе.',
        ),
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
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await controller.archiveAccount(widget.account!.id);
    if (!mounted) return;
    navigator.pop();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Счёт удалён'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final height = math.min(MediaQuery.sizeOf(context).height * 0.9, 680.0);
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Container(
          height: height,
          decoration: _sheetDecoration,
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                const _DragHandle(),
                _EditorHeader(
                  title: _editing ? 'Счёт' : 'Новый счёт',
                  onClose: () => Navigator.of(context).pop(),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Label('Название'),
                        const SizedBox(height: 6),
                        _TextField(
                          controller: _nameController,
                          hint: 'Например, Карта',
                          textCapitalization: TextCapitalization.sentences,
                        ),
                        const SizedBox(height: 16),
                        _Label('Тип'),
                        const SizedBox(height: 7),
                        _KindSelector<AccountKind>(
                          values: AccountKind.values,
                          selected: _kind,
                          label: (kind) => switch (kind) {
                            AccountKind.cash => 'Наличные',
                            AccountKind.card => 'Карта',
                            AccountKind.savings => 'Сбережения',
                            AccountKind.other => 'Другое',
                          },
                          onChanged: (kind) => setState(() => _kind = kind),
                        ),
                        const SizedBox(height: 16),
                        _Label('Стартовый остаток'),
                        const SizedBox(height: 6),
                        _TextField(
                          controller: _balanceController,
                          hint: '0',
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          prefix: '₽  ',
                        ),
                        const SizedBox(height: 16),
                        _Label('Иконка'),
                        const SizedBox(height: 8),
                        _IconPicker(
                          selected: _icon,
                          onSelected: (icon) => setState(() => _icon = icon),
                        ),
                        const SizedBox(height: 16),
                        _Label('Цвет'),
                        const SizedBox(height: 8),
                        _ColorPicker(
                          selected: _color,
                          onSelected: (color) => setState(() => _color = color),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_editing)
                  _DeleteTextButton(label: 'Удалить счёт', onTap: _delete),
                _SaveButton(
                  label: 'Сохранить счёт',
                  busy: _saving,
                  onTap: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryEditor extends StatefulWidget {
  const _CategoryEditor({this.category});

  final Category? category;

  @override
  State<_CategoryEditor> createState() => _CategoryEditorState();
}

class _CategoryEditorState extends State<_CategoryEditor> {
  late final TextEditingController _nameController;
  late CategoryKind _kind;
  late String _icon;
  late int _color;
  bool _saving = false;

  bool get _editing => widget.category != null;

  @override
  void initState() {
    super.initState();
    final category = widget.category;
    _nameController = TextEditingController(text: category?.name ?? '');
    _kind = category?.kind ?? CategoryKind.expense;
    _icon = category?.icon ?? 'assets/icons/shopping_cart.png';
    _color = category?.color ?? 0xFFFFE4DA;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty || _saving) return;
    setState(() => _saving = true);
    final controller = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final now = DateTime.now();
    try {
      final category = _editing
          ? widget.category!.copyWith(
              name: name,
              kind: _kind,
              icon: _icon,
              color: _color,
              updatedAt: now,
            )
          : Category(
              id: const Uuid().v4(),
              name: name,
              kind: _kind,
              icon: _icon,
              color: _color,
              createdAt: now,
              updatedAt: now,
            );
      await controller.saveCategory(category);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _editing ? 'Категория обновлена' : 'Категория добавлена',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Удалить категорию?'),
        content: const Text(
          'Категория скроется из выбора. Старые операции сохранят её название.',
        ),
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
    final controller = AppScope.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await controller.archiveCategory(widget.category!.id);
    if (!mounted) return;
    navigator.pop();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Категория удалена'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final height = math.min(MediaQuery.sizeOf(context).height * 0.9, 680.0);
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Container(
          height: height,
          decoration: _sheetDecoration,
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                const _DragHandle(),
                _EditorHeader(
                  title: _editing ? 'Категория' : 'Новая категория',
                  onClose: () => Navigator.of(context).pop(),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Label('Название'),
                        const SizedBox(height: 6),
                        _TextField(
                          controller: _nameController,
                          hint: 'Например, Продукты',
                          textCapitalization: TextCapitalization.sentences,
                        ),
                        const SizedBox(height: 16),
                        _Label('Тип'),
                        const SizedBox(height: 7),
                        _KindSelector<CategoryKind>(
                          values: CategoryKind.values,
                          selected: _kind,
                          label: (kind) =>
                              kind == CategoryKind.expense ? 'Расход' : 'Доход',
                          onChanged: (kind) => setState(() => _kind = kind),
                        ),
                        const SizedBox(height: 16),
                        _Label('Иконка'),
                        const SizedBox(height: 8),
                        _IconPicker(
                          selected: _icon,
                          onSelected: (icon) => setState(() => _icon = icon),
                        ),
                        const SizedBox(height: 16),
                        _Label('Цвет'),
                        const SizedBox(height: 8),
                        _ColorPicker(
                          selected: _color,
                          onSelected: (color) => setState(() => _color = color),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_editing)
                  _DeleteTextButton(label: 'Удалить категорию', onTap: _delete),
                _SaveButton(
                  label: 'Сохранить категорию',
                  busy: _saving,
                  onTap: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProjectEditor extends StatefulWidget {
  const _ProjectEditor({this.project});

  final Project? project;

  @override
  State<_ProjectEditor> createState() => _ProjectEditorState();
}

class _ProjectEditorState extends State<_ProjectEditor> {
  late final TextEditingController _nameController;
  late String _icon;
  late int _color;
  bool _saving = false;

  bool get _editing => widget.project != null;

  @override
  void initState() {
    super.initState();
    final project = widget.project;
    _nameController = TextEditingController(text: project?.name ?? '');
    _icon = project?.icon ?? 'assets/icons/heart.png';
    _color = project?.color ?? 0xFFFF8E7A;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty || _saving) return;
    setState(() => _saving = true);
    final controller = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final now = DateTime.now();
    try {
      final project = _editing
          ? widget.project!.copyWith(
              name: name,
              icon: _icon,
              color: _color,
              updatedAt: now,
            )
          : Project(
              id: const Uuid().v4(),
              name: name,
              color: _color,
              icon: _icon,
              createdAt: now,
              updatedAt: now,
            );
      await controller.saveProject(project);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(_editing ? 'Проект обновлён' : 'Проект добавлен'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Удалить проект?'),
        content: const Text(
          'Проект скроется из выбора. Задачи сохранят его название.',
        ),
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
    final controller = AppScope.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await controller.archiveProject(widget.project!.id);
    if (!mounted) return;
    navigator.pop();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Проект удалён'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final height = math.min(MediaQuery.sizeOf(context).height * 0.85, 620.0);
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Container(
          height: height,
          decoration: _sheetDecoration,
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                const _DragHandle(),
                _EditorHeader(
                  title: _editing ? 'Проект' : 'Новый проект',
                  onClose: () => Navigator.of(context).pop(),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Label('Название'),
                        const SizedBox(height: 6),
                        _TextField(
                          controller: _nameController,
                          hint: 'Например, Работа',
                          textCapitalization: TextCapitalization.sentences,
                        ),
                        const SizedBox(height: 16),
                        _Label('Иконка'),
                        const SizedBox(height: 8),
                        _IconPicker(
                          selected: _icon,
                          onSelected: (icon) => setState(() => _icon = icon),
                        ),
                        const SizedBox(height: 16),
                        _Label('Цвет'),
                        const SizedBox(height: 8),
                        _ColorPicker(
                          selected: _color,
                          onSelected: (color) => setState(() => _color = color),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_editing)
                  _DeleteTextButton(label: 'Удалить проект', onTap: _delete),
                _SaveButton(
                  label: 'Сохранить проект',
                  busy: _saving,
                  onTap: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DeleteTextButton extends StatelessWidget {
  const _DeleteTextButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.coralInk,
        ),
      ),
    );
  }
}

BoxDecoration get _sheetDecoration => BoxDecoration(
  gradient: const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFFCF7), Color(0xFFFFF2E8)],
  ),
  borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
  border: Border.all(color: AppColors.white.withValues(alpha: 0.8), width: 1.2),
  boxShadow: [
    BoxShadow(
      color: AppColors.ink.withValues(alpha: 0.2),
      blurRadius: 36,
      offset: const Offset(0, -8),
    ),
  ],
);

class _DragHandle extends StatelessWidget {
  const _DragHandle();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 6),
      child: Container(
        width: 42,
        height: 4,
        decoration: BoxDecoration(
          color: AppColors.inkMuted.withValues(alpha: 0.28),
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
  }
}

class _EditorHeader extends StatelessWidget {
  const _EditorHeader({required this.title, required this.onClose});

  final String title;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 4),
      child: Row(
        children: [
          GestureDetector(
            onTap: onClose,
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
              child: const Icon(
                Icons.close_rounded,
                size: 20,
                color: AppColors.inkSoft,
              ),
            ),
          ),
          const Spacer(),
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const Spacer(),
          const SizedBox(width: 40),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 10.5,
        fontWeight: FontWeight.w600,
        color: AppColors.inkSoft,
      ),
    );
  }
}

class _TextField extends StatelessWidget {
  const _TextField({
    required this.controller,
    required this.hint,
    this.keyboardType,
    this.prefix,
    this.textCapitalization = TextCapitalization.none,
  });

  final TextEditingController controller;
  final String hint;
  final TextInputType? keyboardType;
  final String? prefix;
  final TextCapitalization textCapitalization;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: AppColors.inkMuted,
        ),
        prefixText: prefix,
        prefixStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.inkSoft,
        ),
        filled: true,
        fillColor: AppColors.white.withValues(alpha: 0.58),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: AppColors.white.withValues(alpha: 0.72),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.violet, width: 1.2),
        ),
      ),
    );
  }
}

class _KindSelector<T> extends StatelessWidget {
  const _KindSelector({
    required this.values,
    required this.selected,
    required this.label,
    required this.onChanged,
  });

  final List<T> values;
  final T selected;
  final String Function(T value) label;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < values.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(values[i]),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: selected == values[i]
                      ? AppColors.violet.withValues(alpha: 0.11)
                      : AppColors.white.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selected == values[i]
                        ? AppColors.violet.withValues(alpha: 0.38)
                        : AppColors.white.withValues(alpha: 0.65),
                    width: 1,
                  ),
                ),
                child: Text(
                  label(values[i]),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: selected == values[i]
                        ? AppColors.violet
                        : AppColors.inkMuted,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _IconPicker extends StatelessWidget {
  const _IconPicker({required this.selected, required this.onSelected});

  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final icon in _iconChoices)
          GestureDetector(
            onTap: () => onSelected(icon),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 44,
              height: 44,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: selected == icon
                    ? AppColors.violet.withValues(alpha: 0.1)
                    : AppColors.white.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected == icon
                      ? AppColors.violet.withValues(alpha: 0.5)
                      : AppColors.white.withValues(alpha: 0.7),
                  width: selected == icon ? 1.5 : 1,
                ),
              ),
              child: Image.asset(icon, fit: BoxFit.contain),
            ),
          ),
      ],
    );
  }
}

class _ColorPicker extends StatelessWidget {
  const _ColorPicker({required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 9,
      runSpacing: 9,
      children: [
        for (final color in _colorChoices)
          GestureDetector(
            onTap: () => onSelected(color),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Color(color),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: selected == color
                      ? AppColors.violet
                      : AppColors.white.withValues(alpha: 0.8),
                  width: selected == color ? 2.5 : 1.2,
                ),
              ),
              child: selected == color
                  ? const Icon(
                      Icons.check_rounded,
                      size: 18,
                      color: AppColors.violet,
                    )
                  : null,
            ),
          ),
      ],
    );
  }
}

class _SaveButton extends StatelessWidget {
  const _SaveButton({
    required this.label,
    required this.busy,
    required this.onTap,
  });

  final String label;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
      child: GestureDetector(
        onTap: busy ? null : onTap,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 150),
          opacity: busy ? 0.55 : 1,
          child: Container(
            height: 52,
            decoration: BoxDecoration(
              gradient: AppGradients.primary,
              borderRadius: BorderRadius.circular(17),
              boxShadow: AppShadows.fab,
            ),
            child: Center(
              child: busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.white,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.check_rounded,
                          size: 19,
                          color: AppColors.white,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          label,
                          style: const TextStyle(
                            fontSize: 13,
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
    );
  }
}
