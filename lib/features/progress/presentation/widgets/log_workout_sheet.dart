import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:gym/core/constants/muscle_groups.dart';
import 'package:gym/core/theme/app_colors.dart';
import 'package:gym/features/progress/domain/entities/workout_log.dart';
import 'package:gym/features/progress/presentation/bloc/progress_bloc.dart';
import 'package:gym/features/progress/presentation/bloc/progress_event.dart';

/// Bottom sheet to log an exercise: pick the number of sets, then the reps
/// and weight of each one.
Future<bool?> showLogWorkoutSheet(
  BuildContext context, {
  required String exerciseName,
  required String target,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => BlocProvider.value(
      value: context.read<ProgressBloc>(),
      child: _LogWorkoutSheet(exerciseName: exerciseName, target: target),
    ),
  );
}

class _LogWorkoutSheet extends StatefulWidget {
  const _LogWorkoutSheet({required this.exerciseName, required this.target});

  final String exerciseName;
  final String target;

  @override
  State<_LogWorkoutSheet> createState() => _LogWorkoutSheetState();
}

/// Editable values of one set box.
class _SetInput {
  _SetInput({required this.reps, required String weight})
    : weight = TextEditingController(text: weight);

  int reps;
  final TextEditingController weight;

  /// Null while the field is empty or unfinished.
  double? get kg => double.tryParse(weight.text.replaceAll(',', '.'));
}

class _LogWorkoutSheetState extends State<_LogWorkoutSheet> {
  static const _maxSets = 20;
  static const _weightStep = 2.5;
  static const _maxWeight = 999.0;

  final List<_SetInput> _sets = [
    for (var i = 0; i < 3; i++) _SetInput(reps: 10, weight: '10'),
  ];

  /// The set whose reps and weight are being edited; the others are closed.
  _SetInput? _open;
  bool _bodyWeight = false;
  bool _showErrors = false;
  DateTime _date = DateTime.now();
  OverlayEntry? _message;
  Timer? _messageTimer;

  List<WorkoutSet> get _setList => [
    for (final s in _sets)
      WorkoutSet(reps: s.reps, weight: _bodyWeight ? 0 : s.kg ?? 0),
  ];

  @override
  void dispose() {
    _hideMessage();
    for (final s in _sets) {
      s.weight.dispose();
    }
    super.dispose();
  }

  /// New sets start with the values of the last one.
  void _addSet() => setState(
    () => _sets.add(
      _SetInput(reps: _sets.last.reps, weight: _sets.last.weight.text),
    ),
  );

  void _removeSet() {
    final removed = _sets.last;
    setState(() {
      _sets.removeLast();
      if (_open == removed) _open = null;
    });
    // Its text field is still mounted until the next frame.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => removed.weight.dispose(),
    );
  }

  void _toggle(_SetInput input) {
    if (_open == input) {
      setState(() => _open = null);
    } else {
      _openSet(input);
    }
  }

  void _openSet(_SetInput input) {
    setState(() => _open = input);
    // Scroll the opened box out from under the save button.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final box = GlobalObjectKey(input).currentContext;
      if (box == null) return;
      Scrollable.ensureVisible(
        box,
        duration: const Duration(milliseconds: 250),
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }

  /// Copies the reps and weight of [source] to every other set.
  void _applyToAll(_SetInput source) {
    HapticFeedback.mediumImpact();
    setState(() {
      for (final s in _sets) {
        if (s == source) continue;
        s.reps = source.reps;
        s.weight.text = source.weight.text;
      }
    });
    final weight = formatWeight(_bodyWeight ? 0 : source.kg ?? 0);
    _showMessage('Applied to all sets: ${source.reps} reps · $weight');
  }

  /// Short message that goes away by itself. A SnackBar would be hidden
  /// behind this sheet, so it is drawn in the overlay above it.
  void _showMessage(String text) {
    _hideMessage();
    final message = OverlayEntry(builder: (_) => _PopupMessage(text));
    _message = message;
    Overlay.of(context).insert(message);
    _messageTimer = Timer(const Duration(seconds: 2), _hideMessage);
  }

  void _hideMessage() {
    _messageTimer?.cancel();
    _message?.remove();
    _message?.dispose();
    _message = null;
  }

  void _changeWeight(_SetInput input, double delta) {
    final kg = ((input.kg ?? 0) + delta).clamp(0, _maxWeight).toDouble();
    final text = formatKg(kg);
    setState(
      () => input.weight.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      ),
    );
  }

  void _save() {
    final missing = _bodyWeight
        ? null
        : _sets.where((s) => s.kg == null).firstOrNull;
    if (missing != null) {
      _showErrors = true;
      _openSet(missing);
      return;
    }
    HapticFeedback.mediumImpact();
    final log = WorkoutLog(
      id: '',
      exerciseName: widget.exerciseName,
      muscleGroup: MuscleGroups.groupFor(widget.target),
      target: widget.target,
      setList: _setList,
      date: _date,
    );
    context.read<ProgressBloc>().add(WorkoutLogRequested(log));
    Navigator.pop(context, true);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now,
    );
    if (picked != null) {
      setState(() {
        _date = DateTime(
          picked.year,
          picked.month,
          picked.day,
          now.hour,
          now.minute,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final isToday = DateUtils.isSameDay(_date, DateTime.now());
    final setList = _setList;
    final totalReps = setList.fold(0, (sum, s) => sum + s.reps);
    final volume = setList.fold(0.0, (sum, s) => sum + s.volume);

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.black12,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Log workout',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                widget.exerciseName,
                style: const TextStyle(color: AppColors.textMuted),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 16),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      _Stepper(
                        label: 'Sets',
                        value: '${_sets.length}',
                        onMinus: _sets.length > 1 ? _removeSet : null,
                        onPlus: _sets.length < _maxSets ? _addSet : null,
                      ),
                      Row(
                        children: [
                          const Expanded(child: Text('Body weight (no kg)')),
                          Switch(
                            value: _bodyWeight,
                            activeThumbColor: AppColors.primary,
                            onChanged: (v) => setState(() => _bodyWeight = v),
                          ),
                        ],
                      ),
                      for (final (i, input) in _sets.indexed)
                        _setBox(i + 1, input),
                      InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: _pickDate,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              const Icon(Icons.event, color: AppColors.primary),
                              const SizedBox(width: 8),
                              Text(
                                isToday
                                    ? 'Today'
                                    : MaterialLocalizations.of(
                                        context,
                                      ).formatMediumDate(_date),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Spacer(),
                              const Text(
                                'Change',
                                style: TextStyle(color: AppColors.primary),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _Summary('Total reps', '$totalReps'),
                  _Summary(
                    'Volume',
                    '${volume.toStringAsFixed(0)}${_bodyWeight ? '' : ' kg'}',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.check),
                  label: const Text(
                    'Save workout',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _setBox(int number, _SetInput input) {
    final open = _open == input;
    final kg = _bodyWeight ? 0.0 : input.kg;
    return Container(
      key: GlobalObjectKey(input),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: open ? 1 : 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            button: true,
            expanded: open,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _toggle(input),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Text(
                      'Set $number',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '${input.reps} reps · '
                        '${kg == null ? 'no weight' : formatWeight(kg)}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                        textAlign: TextAlign.end,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      open ? Icons.expand_less : Icons.expand_more,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (open)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _Stepper(
                          label: 'Reps',
                          value: '${input.reps}',
                          onMinus: input.reps > 1
                              ? () => setState(() => input.reps--)
                              : null,
                          onPlus: input.reps < 100
                              ? () => setState(() => input.reps++)
                              : null,
                        ),
                      ),
                      if (!_bodyWeight) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: _Stepper(
                            label: 'Weight (kg)',
                            onMinus: (input.kg ?? 0) > 0
                                ? () => _changeWeight(input, -_weightStep)
                                : null,
                            onPlus: (input.kg ?? 0) < _maxWeight
                                ? () => _changeWeight(input, _weightStep)
                                : null,
                            field: TextField(
                              controller: input.weight,
                              onChanged: (_) => setState(() {}),
                              onTap: () =>
                                  input.weight.selection = TextSelection(
                                    baseOffset: 0,
                                    extentOffset: input.weight.text.length,
                                  ),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              // Up to 3 digits and 2 decimals.
                              inputFormatters: [
                                TextInputFormatter.withFunction(
                                  (old, value) =>
                                      RegExp(
                                        r'^\d{0,3}([.,]\d{0,2})?$',
                                      ).hasMatch(value.text)
                                      ? value
                                      : old,
                                ),
                              ],
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                              decoration: InputDecoration(
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                errorText: _showErrors && input.kg == null
                                    ? 'Enter kg'
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (_sets.length > 1)
                    TextButton.icon(
                      onPressed: _bodyWeight || input.kg != null
                          ? () => _applyToAll(input)
                          : null,
                      icon: const Icon(Icons.copy_all),
                      label: const Text('Apply to all sets'),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Orange message just above the save button (and the keyboard, if open).
class _PopupMessage extends StatelessWidget {
  const _PopupMessage(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return IgnorePointer(
      child: SafeArea(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: EdgeInsets.fromLTRB(22, 0, 22, keyboard + 82),
            child: Material(
              type: MaterialType.transparency,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.35),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: Colors.white),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          text,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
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
      ),
    );
  }
}

/// Minus and plus buttons around a [value], or around an editable [field].
class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    this.value = '',
    this.field,
    required this.onMinus,
    required this.onPlus,
  });

  final String label;
  final String value;
  final Widget? field;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  Widget _button(String tooltip, IconData icon, VoidCallback? onPressed) {
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      onPressed: onPressed == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              onPressed();
            },
      icon: Icon(icon),
      color: AppColors.primary,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(label, style: const TextStyle(color: AppColors.textMuted)),
          Row(
            children: [
              _button('Less $label', Icons.remove_circle_outline, onMinus),
              Expanded(
                child:
                    field ??
                    Text(
                      value,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
              ),
              _button('More $label', Icons.add_circle_outline, onPlus),
            ],
          ),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
        ),
      ],
    );
  }
}
