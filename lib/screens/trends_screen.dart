import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:wave/state/app_state.dart';
import 'package:wave/theme/app_theme.dart';
import 'package:wave/theme/wave_theme.dart';
import 'package:wave/utils/milestones.dart';

/// Minutes of slack before a usual hit time counts as early/late.
const int _onTimeSlackMinutes = 15;

class TrendsScreen extends StatelessWidget {
  const TrendsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final theme = state.isDarkTheme
        ? AppThemeColors.dark
        : AppThemeColors.light;

    final now = DateTime.now();
    final weekOz = state.weeklyHydrationData;
    final weekHits = state.weeklyMilestonesHit(now: now);
    final count = state.milestoneCount;
    final thresholds = state.milestoneThresholdsOz;
    final targets = state.milestoneTargetMinutes;
    final usual = state.usualMilestoneMinutes(now: now);

    final hitTotal = weekHits.fold<int>(0, (a, b) => a + b);
    final avg = weekOz.reduce((a, b) => a + b) / weekOz.length;
    final best = weekOz.reduce((a, b) => a > b ? a : b);

    // Minutes late per checkpoint (null when never hit).
    final late = [
      for (var i = 0; i < count; i++)
        usual[i] == null ? null : usual[i]! - targets[i],
    ];
    final range = _rangeLabel(now);

    return Scaffold(
      backgroundColor: theme.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Trends',
                style: waveText(
                  fontSize: 26,
                  fontWeight: FontWeight.w600,
                  color: theme.text,
                ),
              ),
              Text(
                range,
                style: waveText(
                  fontSize: 14,
                  color: theme.text2,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final scaledBody = MediaQuery.textScalerOf(context).scale(14);
                  final compact = constraints.maxWidth < 340 || scaledBody > 18;
                  final tiles = [
                    _statTile(
                      theme,
                      'STREAK',
                      '${state.currentStreak}',
                      'days',
                    ),
                    _statTile(
                      theme,
                      'HIT',
                      '$hitTotal/${7 * count}',
                      'this week',
                    ),
                    _statTile(theme, 'AVG', '${avg.round()}', 'oz/day'),
                    _statTile(theme, 'BEST', '${best.round()}', 'oz'),
                  ];
                  if (compact) {
                    return Column(
                      children: [
                        Row(
                          children: [
                            Expanded(child: tiles[0]),
                            const SizedBox(width: 8),
                            Expanded(child: tiles[1]),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(child: tiles[2]),
                            const SizedBox(width: 8),
                            Expanded(child: tiles[3]),
                          ],
                        ),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: tiles[0]),
                      const SizedBox(width: 8),
                      Expanded(child: tiles[1]),
                      const SizedBox(width: 8),
                      Expanded(child: tiles[2]),
                      const SizedBox(width: 8),
                      Expanded(child: tiles[3]),
                    ],
                  );
                },
              ),
              const SizedBox(height: 20),
              _sectionLabel(theme, 'CHECKPOINTS HIT'),
              const SizedBox(height: 10),
              _card(
                theme,
                child: Column(
                  children: [
                    for (var i = 0; i < 7; i++)
                      _dayRow(
                        theme,
                        day: i == 6
                            ? 'Today'
                            : DateFormat(
                                'EEE',
                              ).format(now.subtract(Duration(days: 6 - i))),
                        isToday: i == 6,
                        hits: weekHits[i],
                        count: count,
                        oz: weekOz[i],
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _sectionLabel(theme, 'USUAL TIME YOU HIT EACH ONE'),
              const SizedBox(height: 10),
              _card(
                theme,
                child: Column(
                  children: [
                    for (var i = 0; i < count; i++) ...[
                      if (i > 0) Divider(color: theme.divider2, height: 1),
                      _timingRow(
                        theme,
                        isDark: state.isDarkTheme,
                        oz: thresholds[i],
                        usualMinutes: usual[i],
                        late: late[i],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _card(
                theme,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.insights_rounded,
                        color: theme.accent2,
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _insight(state, thresholds, late),
                          style: waveText(
                            fontSize: 13,
                            color: theme.text2,
                            fontWeight: FontWeight.w500,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  static String _rangeLabel(DateTime now) {
    final start = now.subtract(const Duration(days: 6));
    final fmt = DateFormat('MMM d');
    return start.month == now.month
        ? '${fmt.format(start)} – ${now.day}'
        : '${fmt.format(start)} – ${fmt.format(now)}';
  }

  /// Names the checkpoint that slips most, or falls back to the daily insight.
  static String _insight(
    AppState state,
    List<double> thresholds,
    List<int?> late,
  ) {
    int? worst;
    for (var i = 0; i < late.length; i++) {
      final l = late[i];
      if (l == null || l <= _onTimeSlackMinutes) continue;
      if (worst == null || l > late[worst]!) worst = i;
    }
    if (worst == null) return state.hydrationInsight;
    return 'The ${thresholds[worst].round()} oz checkpoint slips most — it '
        'usually lands ${late[worst]} min late.';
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

  Widget _sectionLabel(AppThemeColors theme, String text) => Text(
    text,
    style: waveText(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: theme.text3,
      letterSpacing: 0.5,
    ),
  );

  Widget _statTile(
    AppThemeColors theme,
    String label,
    String value,
    String caption,
  ) {
    return Semantics(
      container: true,
      label: '$label: $value $caption',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: theme.shadow,
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: waveText(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: theme.text3,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: waveText(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: theme.text,
                  ),
                ),
              ),
              Text(
                caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: waveText(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: theme.text2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dayRow(
    AppThemeColors theme, {
    required String day,
    required bool isToday,
    required int hits,
    required int count,
    required double oz,
  }) {
    final weight = isToday ? FontWeight.w700 : FontWeight.w500;
    return Semantics(
      container: true,
      label: '$day: $hits of $count checkpoints, ${oz.round()} ounces',
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 56),
                child: Text(
                  day,
                  style: waveText(
                    fontSize: 14,
                    fontWeight: weight,
                    color: isToday ? theme.accent2 : theme.text,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Row(
                  children: [
                    for (var i = 0; i < count; i++)
                      Expanded(
                        child: Container(
                          height: 14,
                          margin: EdgeInsets.only(
                            right: i == count - 1 ? 0 : 6,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(7),
                            color: i >= hits
                                ? theme.surfaceSoft
                                : (hits >= count ? theme.accent2 : theme.wave1),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '${oz.round()} oz',
                style: waveText(
                  fontSize: 13,
                  fontWeight: weight,
                  color: theme.text2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _timingRow(
    AppThemeColors theme, {
    required bool isDark,
    required double oz,
    required int? usualMinutes,
    required int? late,
  }) {
    String tag = '';
    var onTime = true;
    if (late != null) {
      if (late.abs() <= _onTimeSlackMinutes) {
        tag = 'On time';
      } else if (late > 0) {
        tag = '$late min late';
        onTime = false;
      } else {
        tag = '${-late} min early';
      }
    }
    final tagInk = onTime
        ? theme.accent2
        : (isDark ? const Color(0xFFFFD590) : const Color(0xFF7A4A00));
    final tagBg = onTime
        ? theme.surfaceSoft
        : (isDark ? const Color(0xFF4A3510) : const Color(0xFFFFE8C2));
    final time = usualMinutes == null ? '—' : formatClockMinutes(usualMinutes);
    return Semantics(
      container: true,
      label:
          '${oz.round()} ounce checkpoint, usual time '
          '${usualMinutes == null ? 'none yet' : time}${tag.isEmpty ? '' : ', $tag'}',
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: Text(
                  '${oz.round()} oz',
                  style: waveText(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: theme.text,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 3,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  runSpacing: 4,
                  children: [
                    Text(
                      time,
                      style: waveText(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: theme.text2,
                      ),
                    ),
                    if (tag.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: tagBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          tag,
                          style: waveText(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: tagInk,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
