import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/models/task_item.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';

Future<void> openTaskSheet(
  BuildContext context, {
  TaskItem? task,
  DateTime? initialDate,
  String? initialProjectId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.ink.withValues(alpha: 0.28),
    builder: (_) => _TaskSheet(
      task: task,
      initialDate: initialDate,
      initialProjectId: initialProjectId,
    ),
  );
}

class _TaskSheet extends StatefulWidget {
  const _TaskSheet({this.task, this.initialDate, this.initialProjectId});

  final TaskItem? task;
  final DateTime? initialDate;
  final String? initialProjectId;

  @override
  State<_TaskSheet> createState() => _TaskSheetState();
}

class _TaskSheetState extends State<_TaskSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;
  late final TextEditingController _amountController;
  String? _dueDate;
  String? _dueTime;
  String? _projectId;
  TaskPriority _priority = TaskPriority.normal;
  bool _saving = false;

  bool get _isEditing => widget.task != null;

  @override
  void initState() {
    super.initState();
    final task = widget.task;
    _titleController = TextEditingController(text: task?.title ?? '');
    _notesController = TextEditingController(text: task?.notes ?? '');
    _amountController = TextEditingController(
      text: task?.amountMinor == null
          ? ''
          : formatAmountForInput(task!.amountMinor!),
    );
    _dueDate =
        task?.dueDate ??
        (widget.initialDate == null ? null : dateKey(widget.initialDate!));
    _dueTime = task?.dueTime;
    _projectId = task?.projectId ?? widget.initialProjectId;
    _priority = task?.priority ?? TaskPriority.normal;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final initial = parseDateKey(_dueDate) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
      helpText: 'Срок задачи',
    );
    if (picked == null) return;
    setState(() => _dueDate = dateKey(picked));
  }

  Future<void> _pickTime() async {
    final current = _dueTime == null ? TimeOfDay.now() : _parseTime(_dueTime!);
    final picked = await showTimePicker(
      context: context,
      initialTime: current,
      helpText: 'Время задачи',
    );
    if (picked == null) return;
    setState(() {
      _dueDate ??= todayKey();
      _dueTime =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    });
  }

  TimeOfDay _parseTime(String value) {
    final parts = value.split(':');
    return TimeOfDay(
      hour: int.tryParse(parts.first) ?? 9,
      minute: parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0,
    );
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty || _saving) return;
    final amount = _amountController.text.trim().isEmpty
        ? null
        : parseMoneyInput(_amountController.text);
    if (_amountController.text.trim().isNotEmpty && amount == null) return;

    setState(() => _saving = true);
    final controller = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      if (_isEditing) {
        final old = widget.task!;
        await controller.updateTask(
          old.copyWith(
            title: title,
            notes: _notesController.text.trim(),
            projectId: _projectId,
            clearProject: _projectId == null,
            dueDate: _dueDate,
            clearDueDate: _dueDate == null,
            dueTime: _dueTime,
            clearDueTime: _dueTime == null,
            priority: _priority,
            amountMinor: amount,
            clearAmount: amount == null,
            updatedAt: DateTime.now(),
          ),
        );
        if (!mounted) return;
        navigator.pop();
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Задача обновлена'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        final created = await controller.addTask(
          title: title,
          notes: _notesController.text,
          projectId: _projectId,
          dueDate: _dueDate,
          dueTime: _dueTime,
          priority: _priority,
          amountMinor: amount,
        );
        if (!mounted) return;
        navigator.pop();
        messenger.showSnackBar(
          SnackBar(
            content: const Text('Задача добавлена'),
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(
              label: 'Отменить',
              onPressed: () => controller.deleteTask(created.id),
            ),
          ),
        );
      }
      HapticFeedback.mediumImpact();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Удалить задачу?'),
        content: const Text('Задача исчезнет из списка.'),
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
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    await controller.deleteTask(widget.task!.id);
    if (!mounted) return;
    navigator.pop();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Задача удалена'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final projects = controller.activeProjects;
    final insets = MediaQuery.viewInsetsOf(context).bottom;
    final available = MediaQuery.sizeOf(context).height - insets;
    final height = math.min(available * 0.96, 780.0);

    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      padding: EdgeInsets.only(bottom: insets),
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
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.white.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: AppColors.white.withValues(alpha: 0.75),
                                width: 1,
                              ),
                            ),
                            child: TextField(
                              controller: _titleController,
                              autofocus: !_isEditing,
                              textCapitalization: TextCapitalization.sentences,
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: AppColors.ink,
                              ),
                              decoration: const InputDecoration(
                                hintText: 'Что нужно сделать?',
                                hintStyle: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.inkMuted,
                                ),
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(
                                  vertical: 11,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.white.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: TextField(
                              controller: _notesController,
                              maxLines: 3,
                              minLines: 2,
                              textCapitalization: TextCapitalization.sentences,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.4,
                                color: AppColors.inkSoft,
                              ),
                              decoration: const InputDecoration(
                                hintText: 'Заметка — детали, ссылки, шаги',
                                hintStyle: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.inkMuted,
                                ),
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          const _Label('Срок'),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: _SelectChip(
                                  icon: Icons.calendar_today_rounded,
                                  label: _dueDate == null
                                      ? 'Без даты'
                                      : shortDateWithWeekday(_dueDate),
                                  onTap: _pickDate,
                                  onClear: _dueDate == null
                                      ? null
                                      : () => setState(() {
                                          _dueDate = null;
                                          _dueTime = null;
                                        }),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _SelectChip(
                                  icon: Icons.schedule_rounded,
                                  label: _dueTime ?? 'Время',
                                  onTap: _pickTime,
                                  onClear: _dueTime == null
                                      ? null
                                      : () => setState(() => _dueTime = null),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          const _Label('Проект'),
                          const SizedBox(height: 8),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _ProjectChip(
                                  name: 'Без проекта',
                                  icon: 'assets/icons/light_bulb.png',
                                  color: AppColors.white,
                                  selected: _projectId == null,
                                  onTap: () =>
                                      setState(() => _projectId = null),
                                ),
                                for (final project in projects) ...[
                                  const SizedBox(width: 8),
                                  _ProjectChip(
                                    name: project.name,
                                    icon: project.icon,
                                    color: Color(project.color),
                                    selected: _projectId == project.id,
                                    onTap: () =>
                                        setState(() => _projectId = project.id),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          const _Label('Приоритет'),
                          const SizedBox(height: 8),
                          _PrioritySelector(
                            value: _priority,
                            onChanged: (value) =>
                                setState(() => _priority = value),
                          ),
                          const SizedBox(height: 18),
                          const _Label('Сумма, если задача связана с платежом'),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: AppColors.white.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppColors.white.withValues(alpha: 0.72),
                                width: 1,
                              ),
                            ),
                            child: TextField(
                              controller: _amountController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                              decoration: const InputDecoration(
                                hintText: 'Необязательно',
                                hintStyle: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.inkMuted,
                                ),
                                prefixText: '₽  ',
                                prefixStyle: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.inkSoft,
                                ),
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(
                                  vertical: 13,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                    child: GestureDetector(
                      onTap: _saving ? null : _save,
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 150),
                        opacity: _saving ? 0.55 : 1,
                        child: Container(
                          height: 54,
                          decoration: BoxDecoration(
                            gradient: AppGradients.primary,
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: AppShadows.fab,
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
                                        'Сохранить задачу',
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
                  ),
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
            _isEditing ? 'Задача' : 'Новая задача',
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
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: AppColors.inkSoft,
      ),
    );
  }
}

class _SelectChip extends StatelessWidget {
  const _SelectChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.onClear,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.white.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(14),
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
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkSoft,
                ),
              ),
            ),
            if (onClear != null)
              GestureDetector(
                onTap: onClear,
                child: const Icon(
                  Icons.close_rounded,
                  size: 14,
                  color: AppColors.inkMuted,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ProjectChip extends StatelessWidget {
  const _ProjectChip({
    required this.name,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final String icon;
  final Color color;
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
              ? color.withValues(alpha: 0.2)
              : AppColors.white.withValues(alpha: 0.52),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: selected
                ? color.withValues(alpha: 0.55)
                : AppColors.white.withValues(alpha: 0.7),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: Image.asset(icon, fit: BoxFit.contain),
            ),
            const SizedBox(width: 5),
            Text(
              name,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? AppColors.ink : AppColors.inkSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrioritySelector extends StatelessWidget {
  const _PrioritySelector({required this.value, required this.onChanged});

  final TaskPriority value;
  final ValueChanged<TaskPriority> onChanged;

  @override
  Widget build(BuildContext context) {
    const options = [
      (TaskPriority.low, 'Низкий', AppColors.skyTile, Color(0xFF3E79B5)),
      (TaskPriority.normal, 'Обычный', AppColors.butterTile, Color(0xFFAE7418)),
      (TaskPriority.high, 'Важный', AppColors.peach, AppColors.coralInk),
    ];
    return Row(
      children: [
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(width: 7),
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(options[i].$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: value == options[i].$1
                      ? options[i].$3
                      : AppColors.white.withValues(alpha: 0.42),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: value == options[i].$1
                        ? options[i].$4.withValues(alpha: 0.35)
                        : AppColors.white.withValues(alpha: 0.65),
                    width: 1,
                  ),
                ),
                child: Text(
                  options[i].$2,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: value == options[i].$1
                        ? options[i].$4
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
