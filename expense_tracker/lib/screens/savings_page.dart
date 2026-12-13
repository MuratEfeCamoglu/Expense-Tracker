import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/savings_goal.dart';
import '../providers/expense_provider.dart';
import '../utils/format.dart';
import '../utils/planning.dart';
import '../widgets/app_card.dart';
import '../widgets/expense_item.dart';
import '../widgets/motion.dart';
import 'settings_page.dart';

/// Savings goals and how much this month leaves over.
class SavingsPage extends StatelessWidget {
  const SavingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final goals = provider.savingsGoals;
    final now = DateTime.now();
    final income = provider.getIncomeForMonth(now.month, now.year);
    final spent = provider.getTotalForMonth(now.month, now.year);
    final rate = savingsRate(income, spent);
    final saved = goals.fold<double>(0, (sum, g) => sum + g.saved);
    final target = goals.fold<double>(0, (sum, g) => sum + g.target);
    var card = 0;
    Widget enter(Widget child) =>
        child.entrance(context, index: card++, style: EntranceStyle.pop);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasarruf'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Hedef ekle',
            onPressed: () => editGoal(context),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          enter(
            AppCard(
              tint: const Color(0xFF30D158),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: StatCell(
                          label: 'Biriken',
                          value: formatMoney(saved),
                          color: incomeColor(context),
                        ),
                      ),
                      Expanded(
                        child: StatCell(
                          label: 'Hedeflenen',
                          value: formatMoney(target),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 28),
                  Row(
                    children: [
                      Expanded(
                        child: StatCell(
                          label: 'Bu ay artan',
                          value: income > 0 ? formatMoney(income - spent) : '—',
                          color: income - spent < 0
                              ? Colors.red.shade400
                              : null,
                        ),
                      ),
                      Expanded(
                        child: StatCell(
                          label: 'Tasarruf oranı',
                          value: rate == null
                              ? '—'
                              : '%${(rate * 100).round()}',
                        ),
                      ),
                    ],
                  ),
                  if (rate == null) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Tasarruf oranı için bu aya gelir ekleyin',
                      style: TextStyle(
                        fontSize: 12,
                        color: mutedColor(context),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SectionTitle('Hedefler'),
          if (goals.isEmpty)
            EmptyState(
              icon: Icons.savings_outlined,
              title: 'Henüz tasarruf hedefi yok',
              message:
                  'Tatil, acil durum fonu ya da yeni bir telefon: '
                  'bir hedef ekleyip biriktirdikçe işaretleyin.',
              action: FilledButton.icon(
                onPressed: () => editGoal(context),
                icon: const Icon(Icons.add),
                label: const Text('Hedef ekle'),
              ),
            )
          else
            for (final goal in goals)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: enter(_GoalCard(goal: goal, now: now)),
              ),
        ],
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  final SavingsGoal goal;
  final DateTime now;

  const _GoalCard({required this.goal, required this.now});

  @override
  Widget build(BuildContext context) {
    final color = Color(goal.color);
    final needed = goal.monthlyNeeded(now);
    final provider = context.read<ExpenseProvider>();
    final still = reduceMotion(context);

    Future<void> move({required bool deposit}) async {
      final messenger = ScaffoldMessenger.of(context);
      final result = await showDialog<({double? value})>(
        context: context,
        builder: (_) => BudgetDialog(
          title: deposit ? '${goal.name}: para ekle' : '${goal.name}: para çek',
        ),
      );
      final value = result?.value;
      if (value == null) return;
      // Cannot take out more than was put in.
      final amount = deposit
          ? value
          : -(value > goal.saved ? goal.saved : value);
      await provider.depositToGoal(goal.id, amount);
      if (deposit && !goal.reached && goal.saved + amount >= goal.target) {
        HapticFeedback.heavyImpact();
        messenger.showSnackBar(
          SnackBar(
            content: Text('Tebrikler! "${goal.name}" hedefine ulaştınız'),
          ),
        );
      } else {
        HapticFeedback.lightImpact();
      }
    }

    return AppCard(
      onTap: () => editGoal(context, goal: goal),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox.square(
                dimension: 64,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: still ? null : 0, end: goal.progress),
                  duration: const Duration(milliseconds: 800),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: value,
                        strokeWidth: 7,
                        strokeCap: StrokeCap.round,
                        color: color,
                        backgroundColor: color.withValues(alpha: 0.15),
                        semanticsLabel: '${goal.name} ilerlemesi',
                      ),
                      Center(
                        child: goal.reached
                            ? Icon(Icons.check_rounded, color: color)
                                  .animate(target: still ? 1 : null)
                                  .scale(
                                    begin: const Offset(0.3, 0.3),
                                    duration: 600.ms,
                                    curve: Curves.elasticOut,
                                  )
                            : Text(
                                '%${(goal.progress * 100).floor()}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${formatMoney(goal.saved)} / ${formatMoney(goal.target)}',
                      style: const TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      goal.reached
                          ? 'Hedefe ulaşıldı'
                          : [
                              if (goal.deadline case final d?)
                                DateFormat('d MMMM yyyy').format(d),
                              if (needed != null) 'ayda ${formatMoney(needed)}',
                              if (goal.deadline == null)
                                '${formatMoney(goal.target - goal.saved)} kaldı',
                            ].join(' · '),
                      style: TextStyle(
                        fontSize: 12,
                        color: goal.reached ? color : mutedColor(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: goal.saved > 0 ? () => move(deposit: false) : null,
                  icon: const Icon(Icons.remove, size: 18),
                  label: const Text('Çek'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => move(deposit: true),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Para ekle'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

const goalColors = [
  0xFF2E7D32,
  0xFF1565C0,
  0xFF6A1B9A,
  0xFFEF6C00,
  0xFFC62828,
  0xFF00838F,
  0xFF5D4037,
];

/// Opens the editor for a new goal, or for [goal].
Future<void> editGoal(BuildContext context, {SavingsGoal? goal}) =>
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _GoalEditor(goal: goal),
    );

class _GoalEditor extends StatefulWidget {
  final SavingsGoal? goal;

  const _GoalEditor({this.goal});

  @override
  State<_GoalEditor> createState() => _GoalEditorState();
}

class _GoalEditorState extends State<_GoalEditor> {
  late final _name = TextEditingController(text: widget.goal?.name);
  late final _target = TextEditingController(
    text: widget.goal?.target.toStringAsFixed(2).replaceAll('.', ','),
  );
  late DateTime? _deadline = widget.goal?.deadline;
  late int _color = widget.goal?.color ?? goalColors.first;
  String? _nameError;
  String? _targetError;

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _deadline ?? DateTime(now.year + 1, now.month, now.day),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 30),
    );
    if (picked != null) setState(() => _deadline = picked);
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final target = parseAmount(_target.text);
    setState(() {
      _nameError = name.isEmpty ? 'Bir ad girin' : null;
      _targetError = target == null || target <= 0
          ? 'Sıfırdan büyük bir tutar girin'
          : null;
    });
    if (_nameError != null || _targetError != null) return;
    final provider = context.read<ExpenseProvider>();
    final old = widget.goal;
    await provider.saveGoal(
      old == null
          ? SavingsGoal(
              id: DateTime.now().microsecondsSinceEpoch.toString(),
              name: name,
              target: target!,
              color: _color,
              deadline: _deadline,
            )
          : old.copyWith(
              name: name,
              target: target,
              color: _color,
              deadline: () => _deadline,
            ),
    );
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final goal = widget.goal!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hedef silinsin mi?'),
        content: Text(
          '"${goal.name}" ve ${formatMoney(goal.saved)} birikim kaydı silinecek.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await context.read<ExpenseProvider>().deleteGoal(goal.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.goal != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            editing ? 'Hedefi düzenle' : 'Yeni hedef',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _name,
            autofocus: !editing,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: 'Hedef adı',
              hintText: 'Örn. Tatil',
              errorText: _nameError,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _target,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Hedef tutar',
              prefixText: '₺ ',
              errorText: _targetError,
            ),
          ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_outlined),
            title: const Text('Son tarih'),
            subtitle: Text(
              _deadline == null
                  ? 'Yok'
                  : DateFormat('d MMMM yyyy').format(_deadline!),
            ),
            trailing: _deadline == null
                ? null
                : IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: 'Son tarihi kaldır',
                    onPressed: () => setState(() => _deadline = null),
                  ),
            onTap: _pickDeadline,
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 12,
            children: [
              for (final c in goalColors)
                Semantics(
                  label: 'Renk',
                  selected: c == _color,
                  button: true,
                  child: GestureDetector(
                    onTap: () => setState(() => _color = c),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Color(c),
                        shape: BoxShape.circle,
                        border: Border.all(
                          width: 3,
                          color: c == _color
                              ? Theme.of(context).colorScheme.primary
                              : Colors.transparent,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              if (editing)
                TextButton(
                  onPressed: _delete,
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red.shade400,
                  ),
                  child: const Text('Sil'),
                ),
              const Spacer(),
              FilledButton(onPressed: _save, child: const Text('Kaydet')),
            ],
          ),
        ],
      ),
    );
  }
}
