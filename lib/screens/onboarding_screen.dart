import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wave/screens/privacy_screen.dart';
import 'package:wave/state/app_state.dart';
import 'package:wave/theme/app_theme.dart';
import 'package:wave/theme/wave_theme.dart';
import 'package:wave/widgets/wave_primary_button.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final theme = state.isDarkTheme
        ? AppThemeColors.dark
        : AppThemeColors.light;

    return Scaffold(
      backgroundColor: theme.bg,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [theme.heroBot, theme.bg],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 26.0,
              vertical: 20.0,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 64,
                          height: 64,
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
                            Icons.water_drop_rounded,
                            size: 34,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Ride your hydration wave.',
                          style: waveText(
                            fontSize: 34,
                            fontWeight: FontWeight.w700,
                            color: theme.text,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Tap once at each big checkpoint. No need to log every sip.',
                          style: waveText(
                            fontSize: 16,
                            color: theme.text2,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _card(
                          theme,
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _label(theme, 'DAILY GOAL'),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  IconButton(
                                    tooltip: 'Decrease daily goal',
                                    onPressed: () => state.adjustOnbGoal(-4),
                                    icon: const Icon(Icons.remove, size: 24),
                                    style: IconButton.styleFrom(
                                      backgroundColor: theme.surfaceSoft,
                                      foregroundColor: theme.accent2,
                                      fixedSize: const Size(48, 48),
                                    ),
                                  ),
                                  Flexible(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Column(
                                        children: [
                                          Text(
                                            '${state.onbGoal.round()} oz',
                                            style: waveText(
                                              fontSize: 40,
                                              fontWeight: FontWeight.w700,
                                              color: theme.text,
                                              height: 1.0,
                                            ),
                                          ),
                                          Text(
                                            '≈ ${(state.onbGoal / 8.0).round()} cups a day',
                                            style: waveText(
                                              fontSize: 14,
                                              color: theme.text3,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Increase daily goal',
                                    onPressed: () => state.adjustOnbGoal(4),
                                    icon: const Icon(Icons.add, size: 24),
                                    style: IconButton.styleFrom(
                                      backgroundColor: theme.surfaceSoft,
                                      foregroundColor: theme.accent2,
                                      fixedSize: const Size(48, 48),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                "Most adults land between 75 and 125 oz. Go higher if you're active or it's hot.",
                                style: waveText(
                                  fontSize: 13,
                                  color: theme.text3,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        _card(
                          theme,
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  _label(theme, 'CHECKPOINTS'),
                                  Text(
                                    '${state.milestoneCount} × ${(state.onbGoal / state.milestoneCount).round()} oz',
                                    style: waveText(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: theme.accent2,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Semantics(
                                container: true,
                                label: 'Checkpoints per day',
                                child: Row(
                                  children: [
                                    for (final n in const [2, 3, 4]) ...[
                                      if (n != 2) const SizedBox(width: 8),
                                      Expanded(
                                        child: _splitButton(theme, state, n),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        // Health Connect Consent Tile
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 16,
                          ),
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
                          child: Row(
                            children: [
                              Icon(
                                Icons.favorite_rounded,
                                color: theme.accent,
                                size: 24,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Sync to Health Connect',
                                      style: waveText(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: theme.text,
                                      ),
                                    ),
                                    Text(
                                      'Optional · Encrypted on-device',
                                      style: waveText(
                                        fontSize: 12,
                                        color: theme.text3,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Semantics(
                                label: 'Sync to Health Connect',
                                child: Switch(
                                  value: state.healthConnectConnected,
                                  onChanged: (val) =>
                                      state.toggleHealthConnect(),
                                  activeColor: Colors.white,
                                  activeTrackColor: theme.accent,
                                  inactiveThumbColor: Colors.white,
                                  inactiveTrackColor: theme.trackOff,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const PrivacyScreen(),
                              ),
                            ),
                            style: TextButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              foregroundColor: theme.accent2,
                            ),
                            child: Text(
                              'Privacy Policy & Notice at Collection',
                              style: waveText(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: theme.accent2,
                              ),
                            ),
                          ),
                        ),
                        const Spacer(),
                        // Start Button
                        SizedBox(
                          width: double.infinity,
                          child: WavePrimaryButton(
                            label: 'Dive in',
                            onPressed: () => state.finishOnboarding(),
                            gradientColors: [
                              theme.brandGradStart,
                              theme.brandGradEnd,
                            ],
                            borderRadius: BorderRadius.circular(24),
                            padding: const EdgeInsets.symmetric(
                              vertical: 17,
                              horizontal: 16,
                            ),
                            fontSize: 17,
                            shadow: BoxShadow(
                              color: const Color(0xFF1F8FD0).withOpacity(0.4),
                              blurRadius: 30,
                              offset: const Offset(0, 14),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(AppThemeColors theme, Widget child) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: theme.shadow,
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _label(AppThemeColors theme, String text) {
    return Text(
      text,
      style: waveText(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.8,
        color: theme.text3,
      ),
    );
  }

  Widget _splitButton(AppThemeColors theme, AppState state, int n) {
    final on = state.milestoneCount == n;
    return Semantics(
      button: true,
      checked: on,
      inMutuallyExclusiveGroup: true,
      label: '$n checkpoints a day',
      excludeSemantics: true,
      child: Material(
        color: on ? theme.accentDeep : theme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: on ? theme.accentDeep : theme.surfaceSoft,
            width: 2,
          ),
        ),
        child: InkWell(
          customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          onTap: () => state.setMilestoneCount(n),
          child: SizedBox(
            height: 48,
            child: Center(
              child: Text(
                '$n×',
                style: waveText(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: on ? Colors.white : theme.text,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
