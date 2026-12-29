import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:wave/models/drink_entry.dart';
import 'package:wave/state/app_state.dart';
import 'package:wave/theme/app_theme.dart';
import 'package:wave/theme/wave_theme.dart';
import 'package:wave/utils/icon_helper.dart';
import 'package:wave/utils/milestones.dart' as ms;
import 'package:wave/widgets/wave_painter.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  double _prevConsumed = 0.0;

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final theme = state.isDarkTheme
        ? AppThemeColors.dark
        : AppThemeColors.light;

    if (state.loggingMode == ms.LoggingMode.milestones) {
      return _MilestoneToday(
        state: state,
        theme: theme,
        buildDrinkItem: (entry) => _buildDrinkItem(context, entry, theme),
      );
    }
    return _buildEveryDrink(context, state, theme);
  }

  Widget _buildEveryDrink(
    BuildContext context,
    AppState state,
    AppThemeColors theme,
  ) {
    final todayConsumed = state.totalConsumedToday;
    final fillPercentage = (todayConsumed / state.goalOz).clamp(0.0, 1.0);
    final activityExtra = state.activityExtraLabel();
    final beginVal = _prevConsumed;

    final now = DateTime.now();
    final hour = now.hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 18
        ? 'Good afternoon'
        : 'Good evening';
    final dateStr = DateFormat('EEEE, MMM d').format(now);

    final todayEntries = state.entries
        .where((e) {
          final t = e.time;
          return t.year == now.year && t.month == now.month && t.day == now.day;
        })
        .toList()
        .reversed
        .toList();

    return Scaffold(
      backgroundColor: theme.bg,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Wave & Stats Header
            Stack(
              children: [
                // Animated Wave Container
                SizedBox(
                  width: double.infinity,
                  height: 398,
                  child: WaveContainer(
                    fillPercentage: fillPercentage,
                    fillTopColor: theme.fillTop,
                    fillBottomColor: theme.fillBot,
                    waveColor1: theme.wave1,
                    waveColor2: theme.wave2,
                  ),
                ),
                // Center Percentage Metrics
                Positioned.fill(
                  child: IgnorePointer(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: beginVal, end: todayConsumed),
                      duration: const Duration(milliseconds: 900),
                      curve: const Cubic(0.34, 0.02, 0.16, 1.0),
                      onEnd: () {
                        _prevConsumed = todayConsumed;
                      },
                      builder: (context, animConsumed, child) {
                        final animPct = (animConsumed / state.goalOz * 100)
                            .clamp(0.0, 100.0)
                            .round();
                        return Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(height: 40),
                            Text(
                              'TODAY',
                              style: waveText(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: theme.onWave,
                                letterSpacing: 2,
                                shadows: [
                                  Shadow(
                                    color: theme.onWaveSh,
                                    offset: const Offset(0, 2),
                                    blurRadius: 12,
                                  ),
                                ],
                              ),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    '$animPct',
                                    style: waveText(
                                      fontSize: 82,
                                      fontWeight: FontWeight.w600,
                                      color: theme.onWave,
                                      height: 1.0,
                                      shadows: [
                                        Shadow(
                                          color: theme.onWaveSh,
                                          offset: const Offset(0, 4),
                                          blurRadius: 20,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '%',
                                    style: waveText(
                                      fontSize: 36,
                                      fontWeight: FontWeight.w600,
                                      color: theme.onWave,
                                      shadows: [
                                        Shadow(
                                          color: theme.onWaveSh,
                                          offset: const Offset(0, 4),
                                          blurRadius: 20,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${animConsumed.round()} of ${state.goalOz.round()} fl oz',
                              style: waveText(
                                fontSize: 17,
                                fontWeight: FontWeight.w500,
                                color: theme.onWave,
                                shadows: [
                                  Shadow(
                                    color: theme.onWaveSh,
                                    offset: const Offset(0, 2),
                                    blurRadius: 12,
                                  ),
                                ],
                              ),
                            ),
                            if (activityExtra != null)
                              Text(
                                activityExtra,
                                textAlign: TextAlign.center,
                                style: waveText(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: theme.onWave,
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
                // Header Top Bar overlays
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20.0,
                        vertical: 10.0,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    dateStr,
                                    maxLines: 1,
                                    style: waveText(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: theme.text2,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    greeting,
                                    maxLines: 1,
                                    style: waveText(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w600,
                                      color: theme.text,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Row(
                            children: [
                              // Theme Toggle
                              IconButton(
                                tooltip: state.isDarkTheme
                                    ? 'Switch to light mode'
                                    : 'Switch to dark mode',
                                onPressed: () => state.toggleTheme(),
                                icon: Icon(
                                  state.isDarkTheme
                                      ? Icons.light_mode_rounded
                                      : Icons.dark_mode_rounded,
                                  color: theme.accent,
                                  size: 22,
                                ),
                                style: IconButton.styleFrom(
                                  backgroundColor: theme.surface,
                                  shadowColor: theme.shadow,
                                  elevation: 4,
                                  fixedSize: const Size(48, 48),
                                ),
                              ),
                              const SizedBox(width: 9),
                              // Health Connect Navigate
                              IconButton(
                                tooltip: 'Sync with Health Connect',
                                onPressed: () => state.navigateTo('sync'),
                                icon: Icon(
                                  Icons.favorite_rounded,
                                  color: theme.accent,
                                  size: 22,
                                ),
                                style: IconButton.styleFrom(
                                  backgroundColor: theme.surface,
                                  shadowColor: theme.shadow,
                                  elevation: 4,
                                  fixedSize: const Size(48, 48),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            // Lower Content Overlay (Quick Adds and Drinks List)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18.0),
              child: Column(
                children: [
                  // Quick Add Buttons with negative margin overlap
                  Transform.translate(
                    offset: const Offset(0, -26),
                    child: Row(
                      children: [
                        _buildQuickAddBtn(
                          context,
                          theme: theme,
                          icon: Icons.local_drink_rounded,
                          title: 'Glass',
                          vol: '8 oz',
                          onTap: () => state.quickAddGlass(),
                        ),
                        const SizedBox(width: 9),
                        _buildQuickAddBtn(
                          context,
                          theme: theme,
                          icon: Icons.water_drop_rounded,
                          title: 'Bottle',
                          vol: '16 oz',
                          onTap: () => state.quickAddBottle(),
                        ),
                        const SizedBox(width: 9),
                        _buildQuickAddBtn(
                          context,
                          theme: theme,
                          icon: Icons.local_cafe_rounded,
                          title: 'Coffee',
                          vol: '12 oz',
                          onTap: () => state.quickAddCoffee(),
                        ),
                      ],
                    ),
                  ),
                  // Smart Log Banner
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [theme.brandGradStart, theme.brandGradEnd],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF1F8FD0).withOpacity(0.35),
                          blurRadius: 26,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => state.navigateTo('log'),
                        borderRadius: BorderRadius.circular(24),
                        child: Padding(
                          padding: const EdgeInsets.all(18.0),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.auto_awesome_rounded,
                                size: 26,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Smart log',
                                      style: waveText(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                    Text(
                                      '"a large latte and two waters"',
                                      style: waveText(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w400,
                                        color: Colors.white.withOpacity(0.95),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.arrow_forward_rounded,
                                size: 24,
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  // Today's list header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          "Today's drinks",
                          style: waveText(
                            fontSize: 19,
                            fontWeight: FontWeight.w600,
                            color: theme.text,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${(todayConsumed / 8.0).toStringAsFixed(1)} cups',
                        style: waveText(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: theme.text2,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Today's list entries
                  if (todayEntries.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40.0),
                      child: Text(
                        'No drinks logged yet.',
                        style: waveText(color: theme.text3, fontSize: 14),
                      ),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: todayEntries.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final entry = todayEntries[index];
                        return _buildDrinkItem(context, entry, theme);
                      },
                    ),
                  const SizedBox(height: 96),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickAddBtn(
    BuildContext context, {
    required AppThemeColors theme,
    required IconData icon,
    required String title,
    required String vol,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Container(
        decoration: BoxDecoration(
          color: theme.surface,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: theme.shadow,
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(22),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 14.0,
                horizontal: 4,
              ),
              child: Column(
                children: [
                  Icon(icon, color: theme.accent, size: 24),
                  const SizedBox(height: 4),
                  Text(
                    title,
                    style: waveText(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: theme.text,
                    ),
                  ),
                  Text(
                    vol,
                    style: waveText(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: theme.text3,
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

  Widget _buildDrinkItem(
    BuildContext context,
    DrinkEntry entry,
    AppThemeColors theme,
  ) {
    final state = Provider.of<AppState>(context, listen: false);
    final timeStr = DateFormat('h:mm a').format(entry.time);

    return Dismissible(
      key: Key(entry.id),
      direction: DismissDirection.endToStart,
      onDismissed: (direction) {
        state.removeEntry(entry.id);
        state.showToast('Removed ${entry.name}');
      },
      background: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: Colors.redAccent.withOpacity(0.8),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(Icons.delete_rounded, color: Colors.white),
      ),
      child: Semantics(
        button: true,
        label: 'Edit ${entry.name}',
        child: GestureDetector(
          onTap: () => _showEditDialog(context, state, entry, theme),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: theme.surface,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: theme.shadow,
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: theme.surfaceSoft,
                  ),
                  child: Icon(
                    getIconData(entry.icon),
                    color: theme.accent,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.name,
                        style: waveText(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: theme.text,
                        ),
                      ),
                      Text(
                        '$timeStr · ${entry.source}',
                        style: waveText(
                          fontSize: 12,
                          color: theme.text3,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${entry.oz.round()} oz',
                  style: waveText(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: theme.text,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showEditDialog(
    BuildContext context,
    AppState state,
    DrinkEntry entry,
    AppThemeColors theme,
  ) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: entry.name);
    final ozController = TextEditingController(text: entry.oz.toString());
    final hydrationController = TextEditingController(
      text: entry.hydration.toString(),
    );
    try {
      final saved = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: theme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            title: Text(
              'Edit drink',
              style: waveText(fontWeight: FontWeight.w600, color: theme.text),
            ),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameController,
                      style: waveText(color: theme.text),
                      decoration: const InputDecoration(labelText: 'Name'),
                      validator: (value) =>
                          (value == null || value.trim().isEmpty)
                          ? 'Enter a name'
                          : null,
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: ozController,
                      style: waveText(color: theme.text),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Volume (oz)',
                      ),
                      validator: (value) {
                        final parsed = double.tryParse(value?.trim() ?? '');
                        return (parsed == null || parsed <= 0)
                            ? 'Enter a volume above 0'
                            : null;
                      },
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: hydrationController,
                      style: waveText(color: theme.text),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Hydration (oz)',
                      ),
                      validator: (value) {
                        final parsed = double.tryParse(value?.trim() ?? '');
                        return (parsed == null || parsed < 0)
                            ? 'Enter hydration 0 or more'
                            : null;
                      },
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text('Cancel', style: waveText(color: theme.text3)),
              ),
              ElevatedButton(
                onPressed: () {
                  if (formKey.currentState!.validate()) {
                    Navigator.of(dialogContext).pop(true);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.accentDeep,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text('Save', style: waveText(color: Colors.white)),
              ),
            ],
          );
        },
      );
      if (saved == true) {
        final correctedName = nameController.text.trim();
        state.updateEntry(
          entry.id,
          name: correctedName,
          oz: double.parse(ozController.text.trim()),
          hydration: double.parse(hydrationController.text.trim()),
        );
        state.showToast('Updated $correctedName');
      }
    } finally {
      nameController.dispose();
      ozController.dispose();
      hydrationController.dispose();
    }
  }
}

/// Milestone-mode Today screen: one tap per checkpoint instead of per drink.
class _MilestoneToday extends StatelessWidget {
  const _MilestoneToday({
    required this.state,
    required this.theme,
    required this.buildDrinkItem,
  });

  final AppState state;
  final AppThemeColors theme;
  final Widget Function(DrinkEntry entry) buildDrinkItem;

  @override
  Widget build(BuildContext context) {
    final total = state.milestoneCount;
    final done = state.milestonesDone;
    final complete = state.milestonesComplete;
    final goal = state.goalOz.round();
    final drank = state.totalConsumedToday.round();
    final size = state.milestoneSizeOz.round();
    final thresholds = state.milestoneThresholdsOz;
    final hits = state.milestoneHitTimesToday;
    final targets = state.milestoneTargetLabels;
    final todayEntries = state.entries
        .where((e) => _isToday(e.time))
        .toList()
        .reversed
        .toList();
    final hasMilestoneEntry = todayEntries.any(
      (e) => e.source == ms.milestoneSource,
    );
    final compact =
        MediaQuery.sizeOf(context).width < 340 ||
        MediaQuery.textScalerOf(context).scale(14) > 18;
    final gap = compact ? 10.0 : 14.0;

    return Scaffold(
      backgroundColor: theme.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, compact ? 16 : 24, 20, 96),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _header(context),
              SizedBox(height: gap),
              _summaryCard(total, done, complete, goal, drank, size),
              SizedBox(height: gap),
              _logButton(complete, size),
              SizedBox(height: gap),
              Text(
                'CHECKPOINTS',
                style: waveText(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                  color: theme.text3,
                ),
              ),
              const SizedBox(height: 6),
              for (var i = 0; i < total; i++) ...[
                _checkpointRow(
                  i,
                  done,
                  thresholds[i].round(),
                  i < hits.length ? ms.formatClock(hits[i]) : null,
                  targets[i],
                ),
                const SizedBox(height: 6),
              ],
              const SizedBox(height: 6),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TextButton(
                    onPressed: hasMilestoneEntry
                        ? () => state.undoLastMilestone()
                        : null,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      foregroundColor: theme.accent2,
                    ),
                    child: Text(
                      'Undo last',
                      style: waveText(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => state.navigateTo('log'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      foregroundColor: theme.accent2,
                    ),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(
                      'Log an exact amount',
                      style: waveText(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              if (todayEntries.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  "Today's drinks",
                  style: waveText(
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                    color: theme.text,
                  ),
                ),
                const SizedBox(height: 10),
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: todayEntries.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 8),
                  itemBuilder: (context, index) =>
                      buildDrinkItem(todayEntries[index]),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static bool _isToday(DateTime t) {
    final n = DateTime.now();
    return t.year == n.year && t.month == n.month && t.day == n.day;
  }

  Widget _header(BuildContext context) {
    final date = Text(
      DateFormat('EEEE, MMM d').format(DateTime.now()),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: waveText(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: theme.text3,
      ),
    );
    final title = Text(
      'Today',
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      style: waveText(
        fontSize: 30,
        fontWeight: FontWeight.w700,
        color: theme.text,
      ),
    );
    final themeToggle = IconButton(
      tooltip: state.isDarkTheme
          ? 'Switch to light mode'
          : 'Switch to dark mode',
      onPressed: () => state.toggleTheme(),
      icon: Icon(
        state.isDarkTheme ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
        color: theme.accent2,
        size: 22,
      ),
      style: IconButton.styleFrom(
        backgroundColor: theme.surface,
        fixedSize: const Size(44, 44),
      ),
    );
    final goalPill = Semantics(
      button: true,
      label: 'Daily goal ${state.goalOz.round()} oz, change',
      excludeSemantics: true,
      child: Material(
        color: theme.surface,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => state.navigateTo('setup'),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.only(left: 14, right: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Goal ${state.goalOz.round()} oz',
                    style: waveText(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: theme.text2,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: theme.text2,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final scaledBody = MediaQuery.textScalerOf(context).scale(14);
        final compact = constraints.maxWidth < 340 || scaledBody > 18;
        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              date,
              title,
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [themeToggle, goalPill],
              ),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [date, title],
              ),
            ),
            themeToggle,
            const SizedBox(width: 8),
            goalPill,
          ],
        );
      },
    );
  }

  Widget _summaryCard(
    int total,
    int done,
    bool complete,
    int goal,
    int drank,
    int size,
  ) {
    final nextLabel = complete
        ? 'Goal reached. Nice work.'
        : 'Next: finish $size oz, then tap once.';
    final activityExtra = state.activityExtraLabel();

    return LayoutBuilder(
      builder: (context, constraints) {
        final scaledBody = MediaQuery.textScalerOf(context).scale(16);
        final compact = constraints.maxWidth < 340 || scaledBody > 20;

        if (compact) {
          return Container(
            key: const ValueKey('milestone-summary-card'),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: BoxDecoration(
              color: theme.surface,
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: theme.shadow,
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text.rich(
                      TextSpan(
                        text: '$drank',
                        style: waveText(
                          fontSize: 44,
                          fontWeight: FontWeight.w700,
                          color: theme.text,
                          height: 1.0,
                        ),
                        children: [
                          TextSpan(
                            text: ' oz',
                            style: waveText(
                              fontSize: 20,
                              fontWeight: FontWeight.w500,
                              color: theme.text2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.bottomLeft,
                          child: Text(
                            'of $goal oz',
                            style: waveText(fontSize: 15, color: theme.text2),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (activityExtra != null)
                  Text(
                    activityExtra,
                    style: waveText(fontSize: 14, color: theme.text2),
                  ),
                const SizedBox(height: 6),
                Semantics(
                  image: true,
                  label: '$drank of $goal ounces',
                  child: ExcludeSemantics(
                    child: Container(
                      height: 22,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        border: Border.all(color: theme.accent2, width: 2),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Row(
                        children: [
                          for (var i = 0; i < total; i++) ...[
                            if (i > 0) const SizedBox(width: 4),
                            Expanded(
                              child: DecoratedBox(
                                key: ValueKey(
                                  i < done ? 'segment-filled' : 'segment-empty',
                                ),
                                decoration: BoxDecoration(
                                  color: i < done
                                      ? theme.accent
                                      : theme.surfaceSoft,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const SizedBox.expand(),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$done of $total milestones',
                  style: waveText(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: theme.accent2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  nextLabel,
                  style: waveText(
                    fontSize: 14,
                    color: theme.text3,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          );
        }

        final bottle = Semantics(
          image: true,
          label: '$drank of $goal ounces',
          child: ExcludeSemantics(
            child: Container(
              width: 88,
              height: 156,
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                border: Border.all(color: theme.accent2, width: 3),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                verticalDirection: VerticalDirection.up,
                children: [
                  for (var i = 0; i < total; i++) ...[
                    if (i > 0) const SizedBox(height: 4),
                    Expanded(
                      child: DecoratedBox(
                        key: ValueKey(
                          i < done ? 'segment-filled' : 'segment-empty',
                        ),
                        decoration: BoxDecoration(
                          color: i < done ? theme.accent : theme.surfaceSoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
        final details = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text.rich(
              TextSpan(
                text: '$drank',
                style: waveText(
                  fontSize: 44,
                  fontWeight: FontWeight.w700,
                  color: theme.text,
                  height: 1.0,
                ),
                children: [
                  TextSpan(
                    text: ' oz',
                    style: waveText(
                      fontSize: 20,
                      fontWeight: FontWeight.w500,
                      color: theme.text2,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'of $goal oz',
              style: waveText(fontSize: 15, color: theme.text2),
            ),
            if (activityExtra != null)
              Text(
                activityExtra,
                style: waveText(fontSize: 14, color: theme.text2),
              ),
            const SizedBox(height: 8),
            Text(
              '$done of $total milestones',
              style: waveText(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: theme.accent2,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              nextLabel,
              style: waveText(fontSize: 14, color: theme.text3, height: 1.35),
            ),
          ],
        );

        return Container(
          key: const ValueKey('milestone-summary-card'),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: theme.shadow,
                blurRadius: 30,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            children: [
              bottle,
              const SizedBox(width: 22),
              Expanded(child: details),
            ],
          ),
        );
      },
    );
  }

  Widget _logButton(bool complete, int size) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: complete ? null : () => state.logMilestone(),
        icon: const Icon(Icons.water_drop_rounded, size: 26),
        label: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            complete ? 'All milestones hit' : 'I finished $size oz',
            maxLines: 1,
            style: waveText(fontSize: 20, fontWeight: FontWeight.w600),
          ),
        ),
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(68),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          backgroundColor: theme.accentDeep,
          foregroundColor: Colors.white,
          disabledBackgroundColor: theme.text3,
          disabledForegroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
        ),
      ),
    );
  }

  Widget _checkpointRow(
    int i,
    int done,
    int thresholdOz,
    String? hitTime,
    String target,
  ) {
    final hit = i < done;
    final next = i == done;
    final ring = hit || next ? theme.accent2 : theme.text3;
    final meta = hit
        ? (hitTime ?? 'Done')
        : next
        ? 'Up next · by $target'
        : 'by $target';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: next
            ? theme.surface
            : hit
            ? theme.surfaceSoft
            : theme.surfaceTint,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: hit ? theme.accent2 : theme.surface,
              border: Border.all(color: ring, width: 2),
            ),
            child: hit
                ? Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: theme.surface,
                    semanticLabel: 'Done',
                  )
                : Text(
                    '${i + 1}',
                    style: waveText(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: next ? theme.accent2 : theme.text3,
                    ),
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              '$thresholdOz oz',
              style: waveText(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: theme.text,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              meta,
              textAlign: TextAlign.end,
              style: waveText(fontSize: 14, color: theme.text2),
            ),
          ),
        ],
      ),
    );
  }
}
