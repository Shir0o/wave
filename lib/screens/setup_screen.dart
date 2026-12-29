import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:wave/state/app_state.dart';
import 'package:wave/theme/app_theme.dart';
import 'package:wave/theme/wave_theme.dart';
import 'package:wave/utils/milestones.dart' as ms;

/// "How do you want to log?" — daily goal plus milestone size.
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

/// Checkpoints per day for each option; 0 means "Every drink".
const _options = <({int count, String title, String desc})>[
  (count: 4, title: 'Quarters', desc: '4 checkpoints a day (recommended)'),
  (count: 3, title: 'Thirds', desc: '3 checkpoints a day'),
  (count: 2, title: 'Halves', desc: 'Morning and evening'),
  (count: 0, title: 'Every drink', desc: 'Log each glass, like today'),
];

class _SetupScreenState extends State<SetupScreen> {
  late final TextEditingController _goalController;
  late int _picked;
  late final double _initialGoal;

  @override
  void initState() {
    super.initState();
    final state = Provider.of<AppState>(context, listen: false);
    _initialGoal = state.goalOz.roundToDouble();
    _goalController = TextEditingController(text: '${_initialGoal.round()}');
    _picked = state.loggingMode == ms.LoggingMode.everyDrink
        ? 0
        : state.milestoneCount;
  }

  @override
  void dispose() {
    _goalController.dispose();
    super.dispose();
  }

  double? get _goal {
    final v = double.tryParse(_goalController.text.trim());
    return (v == null || v < 32 || v > 200) ? null : v;
  }

  void _save(AppState state) {
    final goal = _goal;
    if (goal == null) return;
    if (goal != _initialGoal) state.setGoalOz(goal);
    if (_picked == 0) {
      state.setLoggingMode(ms.LoggingMode.everyDrink);
    } else {
      state.setMilestoneCount(_picked);
      state.setLoggingMode(ms.LoggingMode.milestones);
    }
    state.navigateTo('home');
    state.showToast('Saved');
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final theme = state.isDarkTheme
        ? AppThemeColors.dark
        : AppThemeColors.light;
    final goal = _goal;
    final tipCount = _picked == 0 ? 4 : _picked;
    final activityExtra = state.activityExtraLabel();
    final weightGoal = state.weightGoalOz;
    final suggested = weightGoal == goal?.round() ? null : weightGoal;

    return Scaffold(
      backgroundColor: theme.bg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextButton.icon(
                        onPressed: () => state.navigateTo('home'),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          foregroundColor: theme.accent2,
                        ),
                        icon: const Icon(Icons.chevron_left_rounded),
                        label: Text(
                          'Back to Today',
                          style: waveText(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'How do you want to log?',
                        style: waveText(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: theme.text,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Skip the small sips. Tap once each time you hit a checkpoint.',
                        style: waveText(
                          fontSize: 16,
                          color: theme.text2,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _goalCard(theme, goal),
                      if (activityExtra != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          '$activityExtra, on top of this goal.',
                          style: waveText(fontSize: 14, color: theme.text2),
                        ),
                      ],
                      if (suggested != null) ...[
                        const SizedBox(height: 8),
                        _weightSuggestion(theme, suggested),
                      ],
                      const SizedBox(height: 16),
                      Semantics(
                        container: true,
                        label: 'Milestone size',
                        child: Column(
                          children: [
                            for (final o in _options) ...[
                              _optionTile(theme, o, goal),
                              const SizedBox(height: 10),
                            ],
                          ],
                        ),
                      ),
                      const Spacer(),
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(top: 6, bottom: 16),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: theme.surfaceSoft,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Text(
                          goal == null
                              ? 'Tip: match a milestone to a bottle you already own.'
                              : 'Tip: match a milestone to a bottle you already own. A ${(goal / tipCount).round()} oz bottle refilled $tipCount times = ${goal.round()} oz.',
                          style: waveText(
                            fontSize: 14,
                            color: theme.text2,
                            height: 1.4,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: goal == null ? null : () => _save(state),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size.fromHeight(60),
                            backgroundColor: theme.accentDeep,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: theme.text3,
                            disabledForegroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(22),
                            ),
                          ),
                          child: Text(
                            'Save',
                            style: waveText(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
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
      ),
    );
  }

  Widget _goalCard(AppThemeColors theme, double? goal) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Daily goal',
              style: waveText(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: theme.text,
              ),
            ),
          ),
          SizedBox(
            width: 84,
            child: TextField(
              controller: _goalController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textAlign: TextAlign.center,
              onChanged: (_) => setState(() {}),
              style: waveText(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: theme.text,
              ),
              decoration: InputDecoration(
                isDense: true,
                labelText: 'Daily goal in oz',
                floatingLabelBehavior: FloatingLabelBehavior.never,
                errorText: goal == null ? '32–200' : null,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text('oz', style: waveText(fontSize: 16, color: theme.text2)),
        ],
      ),
    );
  }

  /// Offers the goal from the synced weight; only a tap fills it in.
  Widget _weightSuggestion(AppThemeColors theme, int oz) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Your weight suggests about $oz oz a day.',
            style: waveText(fontSize: 14, color: theme.text2),
          ),
        ),
        TextButton(
          onPressed: () => setState(() => _goalController.text = '$oz'),
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            foregroundColor: theme.accent2,
          ),
          child: Text(
            'Use $oz oz',
            style: waveText(fontSize: 15, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }

  Widget _optionTile(
    AppThemeColors theme,
    ({int count, String title, String desc}) o,
    double? goal,
  ) {
    final on = _picked == o.count;
    final size = o.count == 0
        ? 'Exact'
        : goal == null
        ? ''
        : '${(goal / o.count).round()} oz';
    return Semantics(
      button: true,
      checked: on,
      inMutuallyExclusiveGroup: true,
      label: '${o.title}, ${o.desc}${size.isEmpty ? '' : ', $size'}',
      excludeSemantics: true,
      child: Material(
        color: theme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: on ? theme.accent2 : theme.surfaceSoft,
            width: 2,
          ),
        ),
        child: InkWell(
          customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          onTap: () => setState(() => _picked = o.count),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: on ? theme.accent2 : theme.divider,
                        width: 2,
                      ),
                    ),
                    child: on
                        ? Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: theme.accent2,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          o.title,
                          style: waveText(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: theme.text,
                          ),
                        ),
                        Text(
                          o.desc,
                          style: waveText(fontSize: 14, color: theme.text2),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    size,
                    style: waveText(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: theme.accent2,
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
