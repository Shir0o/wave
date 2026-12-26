import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wave/state/app_state.dart';
import 'package:wave/theme/app_theme.dart';
import 'package:wave/theme/wave_theme.dart';
import 'package:wave/utils/milestones.dart';

class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final theme = state.isDarkTheme
        ? AppThemeColors.dark
        : AppThemeColors.light;

    final thresholds = state.milestoneThresholdsOz;
    final labels = state.milestoneTargetLabels;

    return Scaffold(
      backgroundColor: theme.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Reminders',
                style: waveText(
                  fontSize: 26,
                  fontWeight: FontWeight.w600,
                  color: theme.text,
                ),
              ),
              const SizedBox(height: 12),
              // Honest banner: nothing is scheduled with the OS.
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.surfaceSoft,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline_rounded, color: theme.accent2),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        "Notifications aren't sent in this version. Target "
                        "times show on Today, so you can see when you're "
                        'behind.',
                        style: waveText(
                          fontSize: 13,
                          color: theme.text,
                          fontWeight: FontWeight.w500,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'CHECKPOINT TARGETS',
                style: waveText(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: theme.text3,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 10),
              _card(
                theme,
                child: Column(
                  children: [
                    for (var i = 0; i < thresholds.length; i++) ...[
                      if (i > 0) Divider(color: theme.divider2, height: 1),
                      Semantics(
                        container: true,
                        label:
                            'Checkpoint ${i + 1}: ${thresholds[i].round()} '
                            'ounces by ${labels[i]}',
                        child: ExcludeSemantics(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 52),
                            child: Row(
                              children: [
                                Text(
                                  '${thresholds[i].round()} oz',
                                  style: waveText(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: theme.text,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'by ${labels[i]}',
                                    textAlign: TextAlign.end,
                                    style: waveText(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: theme.accent2,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _card(
                theme,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Spread across my day',
                            style: waveText(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: theme.text,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Space targets evenly between wake and sleep',
                            style: waveText(
                              fontSize: 12.5,
                              color: theme.text2,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Semantics(
                      label: 'Spread across my day',
                      child: Switch(
                        value: state.spreadMilestones,
                        onChanged: state.setSpreadMilestones,
                        activeColor: Colors.white,
                        activeTrackColor: theme.accent,
                        inactiveThumbColor: Colors.white,
                        inactiveTrackColor: theme.trackOff,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  final scaledBody = MediaQuery.textScalerOf(context).scale(14);
                  final compact = constraints.maxWidth < 340 || scaledBody > 18;
                  final wakeTile = _timeTile(
                    context,
                    theme,
                    title: 'WAKE',
                    value: state.wakeTime,
                    fallback: const TimeOfDay(hour: 7, minute: 0),
                    onPicked: state.setWakeTime,
                  );
                  final sleepTile = _timeTile(
                    context,
                    theme,
                    title: 'SLEEP',
                    value: state.sleepTime,
                    fallback: const TimeOfDay(hour: 22, minute: 30),
                    onPicked: state.setSleepTime,
                  );
                  if (compact) {
                    return Column(
                      children: [
                        SizedBox(width: double.infinity, child: wakeTile),
                        const SizedBox(height: 12),
                        SizedBox(width: double.infinity, child: sleepTile),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: wakeTile),
                      const SizedBox(width: 12),
                      Expanded(child: sleepTile),
                    ],
                  );
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(AppThemeColors theme, {required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: theme.shadow,
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _timeTile(
    BuildContext context,
    AppThemeColors theme, {
    required String title,
    required String value,
    required TimeOfDay fallback,
    required void Function(String) onPicked,
  }) {
    final minutes = parseClockMinutes(value);
    final initial = minutes == null
        ? fallback
        : TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
    return Material(
      color: theme.surface,
      borderRadius: BorderRadius.circular(22),
      elevation: 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () async {
          final picked = await showTimePicker(
            context: context,
            initialTime: initial,
          );
          if (picked != null && context.mounted) {
            onPicked(picked.format(context));
          }
        },
        child: Semantics(
          button: true,
          label: 'Change ${title.toLowerCase()} time, now $value',
          child: ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 72),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: waveText(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: theme.text3,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      value,
                      style: waveText(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: theme.text,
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
