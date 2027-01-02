import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wave/state/app_state.dart';
import 'package:wave/theme/app_theme.dart';
import 'package:wave/theme/wave_theme.dart';

class PolicySection {
  final String heading;
  final String body;

  const PolicySection(this.heading, this.body);
}

const List<PolicySection> privacyPolicySections = [
  PolicySection(
    'Notice at Collection',
    'Wave collects the hydration and health logs you enter in the app '
        '(drink name, volume, hydration value, caffeine estimate, timestamps, '
        'and source), your app settings, and — only if you opt in — Health '
        'Connect or Apple Health data such as water logs, steps, and weight. '
        'If you turn on the optional AI connector, Wave sends daily water '
        'totals (date, total hydration in ounces, drink count, and first and '
        'last drink times) plus your current goal to a connector you run in '
        'your own Cloudflare account. Wave does not require an account and '
        'does not collect your name, email, contacts, location, or '
        'advertising identifiers.',
  ),
  PolicySection(
    'How we use data',
    'Your data is used on-device to show hydration progress, history, trends, '
        'and streaks, to store your reminder schedule, to sync with Health '
        'Connect or Apple Health when you grant permission, and — if you turn '
        'it on — to send daily water totals to your optional AI connector. '
        'Wave does not sell or share personal information and includes no '
        'advertising or analytics SDKs.',
  ),
  PolicySection(
    'Storage and retention',
    'Hydration logs are encrypted at rest on your device with a key held in '
        'the platform secure keystore. Android Auto Backup is disabled. Data '
        'is kept until you delete it in Settings → Data & Privacy or '
        'uninstall the app. Deleting Wave data does not remove records '
        'already written to Health Connect or Apple Health; those are managed '
        'by their platforms. Data exports are plaintext JSON and are not encrypted; '
        'clipboard copies are cleared after 60 seconds while Wave is open, or '
        'when you next return to Wave if 60 seconds have passed. If the OS '
        'closes Wave or blocks background clipboard access, clear the clipboard '
        'manually if needed.',
  ),
  PolicySection(
    'Your rights',
    'California residents may request to know, access, correct, or delete '
        'their personal information under the CCPA/CPRA and CalOPPA, and may '
        'limit the use and disclosure of sensitive personal information. '
        'Hydration, weight, and steps data are used only to provide the app '
        'features on your device and are never sold, shared, or used for '
        'advertising or profiling. You can export or delete all locally stored '
        'data directly from Settings → Data & Privacy, and correct any logged '
        'drink in place by tapping it on Home. Wave does not sell or share '
        'personal information and does not discriminate against users who '
        'exercise these rights. Wave has no ads, analytics, or third-party '
        'tracking scripts and performs no cross-site tracking regardless of Do '
        'Not Track or Global Privacy Control (Sec-GPC: 1) signals. For other '
        'requests, use the contact details below.',
  ),
  PolicySection(
    'Third-party integrations',
    'Wave does not send data to third-party integrations except the optional '
        'AI connector you turn on. When enabled, daily water totals go to the '
        'Cloudflare Worker you run and to the AI apps you authorize, which '
        'may send them to their own model providers; Wave cannot control what '
        'those apps do with them. Health Connect and Apple Health are used '
        'only when you opt in.',
  ),
  PolicySection(
    'Contact',
    'Wave is developed and operated by Tony Wang (Shir0o). For privacy '
        'requests or questions, email yilongwang05@gmail.com. You can also '
        'submit a private report via '
        'https://github.com/Shir0o/wave/security/advisories/new (do not '
        'open a public issue).',
  ),
  PolicySection(
    'Children and changes',
    'Wave is not directed to children under 13 and does not knowingly collect '
        'their personal information. Updates to this policy will appear in '
        'this screen and in PRIVACY.md in the project repository.',
  ),
  PolicySection(
    'Optional AI connector',
    'The AI connector is off by default. When you turn it on, Wave publishes '
        'daily water totals to a server you run in your own Cloudflare account: '
        'each logged day contains only the date, total hydration in ounces, '
        'drink count, and first and last drink times, plus your current goal. '
        'Drink names, caffeine, steps, body weight, and Health Connect entries '
        'are never sent. The published copy is stored encrypted with a key '
        'derived from your sync token, and AI apps you authorize can read it. '
        'Turn off and erase in Settings, or Delete all data, also removes the '
        'saved address and token from your phone; Delete all data still '
        'deletes local data if the connector cannot be reached.',
  ),
];

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final theme = state.isDarkTheme
        ? AppThemeColors.dark
        : AppThemeColors.light;

    return Scaffold(
      backgroundColor: theme.bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 18, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                    style: IconButton.styleFrom(
                      backgroundColor: theme.surface,
                      foregroundColor: theme.text,
                      shadowColor: theme.shadow,
                      elevation: 4,
                      fixedSize: const Size(44, 44),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Privacy Policy',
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
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
                children: [
                  Text(
                    'Notice at Collection · Effective January 2, 2027',
                    style: waveText(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: theme.text3,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final section in privacyPolicySections) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: theme.surface,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: theme.shadow,
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            section.heading,
                            style: waveText(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: theme.text,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            section.body,
                            style: waveText(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w400,
                              color: theme.text2,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
