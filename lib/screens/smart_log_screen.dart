import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:wave/state/app_state.dart';
import 'package:wave/theme/app_theme.dart';
import 'package:wave/theme/wave_theme.dart';
import 'package:wave/utils/icon_helper.dart';
import 'package:wave/utils/milestones.dart';
import 'package:wave/widgets/wave_primary_button.dart';

class SmartLogScreen extends StatefulWidget {
  const SmartLogScreen({super.key});

  @override
  State<SmartLogScreen> createState() => _SmartLogScreenState();
}

class _SmartLogScreenState extends State<SmartLogScreen> {
  late TextEditingController _controller;
  final ScrollController _scrollController = ScrollController();

  final List<String> _chips = [
    'a venti oat latte',
    'two glasses of water',
    '500 ml sparkling water',
    '16 oz cold brew',
    'herbal tea mug',
  ];

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  /// Brings the header, input and the freshly parsed result card back into the
  /// viewport after a parse, so the result is never left below the fold.
  void _scrollToResult() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final theme = state.isDarkTheme
        ? AppThemeColors.dark
        : AppThemeColors.light;

    // Sync state text with controller
    if (state.aiText != _controller.text) {
      _controller.text = state.aiText;
    }

    final hasResult =
        state.aiResult != null && state.aiResult!.items.isNotEmpty;

    return Scaffold(
      backgroundColor: theme.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 18.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
              Row(
                children: [
                  IconButton(
                    tooltip: 'Back',
                    onPressed: () {
                      state.clearAi();
                      state.navigateTo('home');
                    },
                    icon: const Icon(Icons.arrow_back_rounded),
                    style: IconButton.styleFrom(
                      backgroundColor: theme.surface,
                      foregroundColor: theme.text,
                      shadowColor: theme.shadow,
                      elevation: 4,
                      fixedSize: const Size(44, 44),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Log an exact amount',
                          style: waveText(
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                            color: theme.text,
                          ),
                        ),
                        Text(
                          'For anything off-plan. It counts toward your next checkpoint.',
                          style: waveText(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: theme.text2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              // Search/Input Box
              Container(
                padding: const EdgeInsets.all(18.0),
                decoration: BoxDecoration(
                  color: theme.surface,
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: [
                    BoxShadow(
                      color: theme.shadow,
                      blurRadius: 28,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _controller,
                      onChanged: (text) => state.setAiText(text),
                      decoration: InputDecoration(
                        hintText: 'a venti latte and two glasses of water',
                        hintStyle: waveText(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: theme.text3,
                        ),
                        border: InputBorder.none,
                      ),
                      style: waveText(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: theme.text,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Spacer(),
                        // Send/Parse Action
                        Semantics(
                          button: true,
                          label: 'Parse entry',
                          child: GestureDetector(
                            onTap: () {
                              state.setAiText(_controller.text);
                              _scrollToResult();
                            },
                            child: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    theme.brandGradStart,
                                    theme.brandGradEnd,
                                  ],
                                ),
                              ),
                              child: const Icon(
                                Icons.arrow_upward_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Results Display Box — rendered directly under the input card so
              // a parsed result is visible without scrolling past history/chips.
              if (hasResult) ...[
                _buildResultCard(state, theme),
                const SizedBox(height: 16),
              ],
              // Last Session Card (Smart Add)
              if (state.lastBatchEntries().isNotEmpty) ...[
                _buildLastSessionCard(context, state, theme),
                const SizedBox(height: 16),
              ],
              // Chips Trigger Header
              Text(
                'TRY',
                style: waveText(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: theme.text3,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 10),
              // Suggestions Row Wrap
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _chips.map((label) {
                  return InkWell(
                    onTap: () {
                      state.setAiText(label);
                      _scrollToResult();
                    },
                    borderRadius: BorderRadius.circular(22),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: theme.surface,
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: theme.shadow,
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Center(
                          widthFactor: 1,
                          heightFactor: 1,
                          child: Text(
                            label,
                            style: waveText(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: theme.accent2,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 96),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResultCard(AppState state, AppThemeColors theme) {
    final added = state.aiResult!.hydration.round();
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(18.0),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: theme.shadow,
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.auto_awesome_rounded,
                    color: theme.accent2,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'WE FOUND',
                    maxLines: 1,
                    style: waveText(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: theme.text,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: theme.surfaceSoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${(state.aiResult!.confidence * 100).round()}% match',
                  maxLines: 1,
                  style: waveText(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: theme.accent2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // List parsed items
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: state.aiResult!.items.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final it = state.aiResult!.items[index];
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: theme.surfaceTint,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: theme.surfaceSoft,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        getIconData(it.icon),
                        color: theme.accent2,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            it.name,
                            style: waveText(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: theme.text,
                            ),
                          ),
                          Text(
                            '${it.oz.round()} oz · ${(it.factor * 100).round()}% hydration',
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
                      '+${it.hydration.round()}',
                      style: waveText(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: theme.accent2,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          // Total sum label
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total',
                style: waveText(
                  fontSize: 14,
                  color: theme.text2,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '+$added oz',
                style: waveText(
                  fontSize: 18,
                  color: theme.text,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          if (state.aiResult!.oz.round() != added)
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${state.aiResult!.oz.round()} oz poured · counts as +$added oz water',
                style: waveText(
                  fontSize: 12,
                  color: theme.text3,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          if (_showCheckpoint(state)) ...[
            const SizedBox(height: 12),
            _buildCheckpointCard(state, theme, state.aiResult!.hydration),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () => state.clearAi(),
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: theme.divider,
                    foregroundColor: theme.text2,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Clear',
                      maxLines: 1,
                      style: waveText(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: WavePrimaryButton(
                  label: 'Log $added oz',
                  onPressed: () => state.confirmAiLog(),
                  gradientColors: [theme.brandGradStart, theme.brandGradEnd],
                  borderRadius: BorderRadius.circular(20),
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 12,
                  ),
                  fontSize: 15,
                  shadow: BoxShadow(
                    color: const Color(0xFF1F8FD0).withOpacity(0.35),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  bool _showCheckpoint(AppState state) =>
      state.loggingMode == LoggingMode.milestones && !state.milestonesComplete;

  /// Shows how the parsed amount moves the next checkpoint.
  Widget _buildCheckpointCard(
    AppState state,
    AppThemeColors theme,
    double addedOz,
  ) {
    final index = state.nextMilestoneIndex;
    final threshold = state.milestoneThresholdsOz[index];
    final soFar = state.totalConsumedToday;
    final total = soFar + addedOz;
    final toGo = (threshold - total).ceil();
    final reached = toGo <= 0;
    final progress = (total / threshold).clamp(0.0, 1.0);
    final detail =
        '${soFar.round()} oz so far + ${addedOz.round()} oz = ${total.round()} oz. '
        '${reached ? 'This reaches the checkpoint.' : 'Finish $toGo oz more to hit it.'}';
    return Semantics(
      container: true,
      label: 'Checkpoint ${index + 1}, ${threshold.round()} ounces. $detail',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.surfaceTint,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Text(
                    'Checkpoint ${index + 1} · ${threshold.round()} oz',
                    style: waveText(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: theme.text,
                    ),
                  ),
                  Text(
                    reached ? 'Reached' : '$toGo oz to go',
                    style: waveText(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: theme.accent2,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 10,
                  backgroundColor: theme.divider,
                  valueColor: AlwaysStoppedAnimation(theme.accent),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                detail,
                style: waveText(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: theme.text2,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLastSessionCard(
    BuildContext context,
    AppState state,
    AppThemeColors theme,
  ) {
    final lastBatch = state.lastBatchEntries();
    if (lastBatch.isEmpty) return const SizedBox.shrink();

    final lastTimeStr = DateFormat('h:mm a').format(lastBatch.first.time);
    final lastTotalOz = lastBatch.fold(0.0, (sum, e) => sum + e.oz).round();

    return Container(
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: theme.shadow,
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(Icons.history_rounded, color: theme.accent2, size: 20),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Last session',
                        style: waveText(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: theme.text,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                lastTimeStr,
                style: waveText(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: theme.text3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: lastBatch.map((entry) {
              return InkWell(
                onTap: () => state.repeatOne(entry),
                borderRadius: BorderRadius.circular(20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: theme.surfaceTint,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          getIconData(entry.icon),
                          color: theme.accent2,
                          size: 19,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            entry.name,
                            style: waveText(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: theme.text,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${entry.oz.round()} oz',
                          style: waveText(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: theme.text3,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(Icons.add_rounded, color: theme.accent, size: 17),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => state.repeatLast(),
              icon: const Icon(Icons.replay_rounded, size: 19),
              label: Text('Add the same again · $lastTotalOz oz'),
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.surfaceSoft,
                foregroundColor: theme.accent2,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                textStyle: waveText(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
