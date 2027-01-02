import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wave/screens/privacy_screen.dart';
import 'package:wave/state/app_state.dart';
import 'package:wave/theme/app_theme.dart';
import 'package:wave/theme/wave_theme.dart';
import 'package:wave/widgets/ai_connector_card.dart';

class SyncScreen extends StatelessWidget {
  const SyncScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final theme = state.isDarkTheme
        ? AppThemeColors.dark
        : AppThemeColors.light;

    final connLabel = state.healthConnectConnected
        ? 'Connected & syncing'
        : 'Not connected';

    return Scaffold(
      backgroundColor: theme.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Text(
                'Settings',
                style: waveText(
                  fontSize: 26,
                  fontWeight: FontWeight.w600,
                  color: theme.text,
                ),
              ),
              const SizedBox(height: 16),
              // Health Connect status card
              Container(
                padding: const EdgeInsets.all(20.0),
                decoration: BoxDecoration(
                  color: theme.surface,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: theme.shadow,
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: theme.surfaceSoft,
                          ),
                          child: Icon(
                            Icons.favorite_rounded,
                            color: theme.accent2,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Health Connect',
                                style: waveText(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                  color: theme.text,
                                ),
                              ),
                              Text(
                                connLabel,
                                style: waveText(
                                  fontSize: 13,
                                  color: state.healthConnectConnected
                                      ? theme.accent2
                                      : theme.text2,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: state.healthConnectConnected,
                          onChanged: (val) => state.toggleHealthConnect(),
                          activeColor: Colors.white,
                          activeTrackColor: theme.accent,
                          inactiveThumbColor: Colors.white,
                          inactiveTrackColor: theme.trackOff,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Each milestone saves as one water entry. Exact logs '
                      'save as they are.',
                      style: waveText(
                        fontSize: 13,
                        color: theme.text2,
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Divider(color: theme.divider2, height: 1),
                    const SizedBox(height: 12),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Text(
                          'Last sync · ${state.lastSyncStr}',
                          style: waveText(
                            fontSize: 13,
                            color: theme.text2,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: state.healthConnectConnected
                              ? () => state.syncNow()
                              : null,
                          icon: const Icon(Icons.sync_rounded, size: 17),
                          label: const Text('Sync now'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.surfaceSoft,
                            foregroundColor: state.healthConnectConnected
                                ? theme.accent2
                                : theme.text3,
                            elevation: 0,
                            minimumSize: const Size(48, 44),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // Permissions Title
              Text(
                'PERMISSIONS',
                style: waveText(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: theme.text3,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 10),
              // Permissions box list
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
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
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: state.permissions.length,
                  separatorBuilder: (context, index) =>
                      Divider(color: theme.divider2, height: 1),
                  itemBuilder: (context, index) {
                    final perm = state.permissions[index];
                    final bool enabled = state.isPermissionOn(index);
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 13.0),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  perm['label'],
                                  style: waveText(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    color: theme.text,
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  perm['desc'],
                                  style: waveText(
                                    fontSize: 12,
                                    color: theme.text3,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: enabled,
                            onChanged: (val) => state.togglePermission(index),
                            activeColor: Colors.white,
                            activeTrackColor: theme.accent,
                            inactiveThumbColor: Colors.white,
                            inactiveTrackColor: theme.trackOff,
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),
              // AI connector header
              Text(
                'AI CONNECTOR',
                style: waveText(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: theme.text3,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 10),
              const AiConnectorCard(),
              const SizedBox(height: 20),
              // Data & Privacy header
              Text(
                'DATA & PRIVACY',
                style: waveText(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: theme.text3,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 10),
              _buildDataTile(
                context,
                theme: theme,
                icon: Icons.download_rounded,
                title: 'Export my data',
                subtitle:
                    'Copy an unencrypted JSON copy of your logs and settings',
                onTap: () => _showExportDialog(context, state, theme),
              ),
              const SizedBox(height: 8),
              _buildDataTile(
                context,
                theme: theme,
                icon: Icons.privacy_tip_rounded,
                title: 'Privacy Policy',
                subtitle: 'Notice at Collection',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PrivacyScreen()),
                ),
              ),
              const SizedBox(height: 8),
              _buildDataTile(
                context,
                theme: theme,
                icon: Icons.replay_rounded,
                title: 'Replay setup',
                subtitle: 'Change goal and checkpoints from the start',
                onTap: () => state.navigateTo('onboard'),
              ),
              const SizedBox(height: 8),
              _buildDataTile(
                context,
                theme: theme,
                icon: Icons.delete_forever_rounded,
                title: 'Delete all data',
                subtitle: 'Erase all logs, settings, and encryption key',
                onTap: () => _confirmDeleteAll(context, state, theme),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDataTile(
    BuildContext context, {
    required AppThemeColors theme,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: theme.shadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(icon, color: theme.accent, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: waveText(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: theme.text,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        subtitle,
                        style: waveText(
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: theme.text3,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: theme.text3, size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showExportDialog(
    BuildContext context,
    AppState state,
    AppThemeColors theme,
  ) async {
    final json = state.exportDataJson();
    final scrollController = ScrollController();
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          final previewMaxHeight =
              (MediaQuery.sizeOf(dialogContext).height * 0.22).clamp(
                96.0,
                176.0,
              );
          return AlertDialog(
            scrollable: false,
            backgroundColor: theme.surface,
            surfaceTintColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 20,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            contentPadding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            title: Text(
              'Export my data',
              style: waveText(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: theme.text,
              ),
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Export is plaintext JSON and is not encrypted. The clipboard copy is cleared after 60 seconds while Wave is open or when you next return to Wave; clear it manually if Wave is closed or background clipboard access is blocked.',
                      style: waveText(
                        fontSize: 12,
                        color: theme.text3,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      key: const ValueKey('export-json-preview'),
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: theme.surfaceSoft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: theme.divider),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: previewMaxHeight,
                          ),
                          child: Scrollbar(
                            controller: scrollController,
                            thumbVisibility: true,
                            child: SingleChildScrollView(
                              controller: scrollController,
                              padding: const EdgeInsets.all(12),
                              child: Text(
                                json,
                                style: waveText(
                                  fontSize: 12,
                                  color: theme.text2,
                                  height: 1.4,
                                ),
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
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                child: Text('Close', style: waveText(color: theme.text3)),
              ),
              ElevatedButton(
                onPressed: () async {
                  await state.copyExportToClipboard(json);
                  if (!dialogContext.mounted) return;
                  Navigator.of(dialogContext).pop();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.accentDeep,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(48, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text('Copy', style: waveText(color: Colors.white)),
              ),
            ],
          );
        },
      );
    } finally {
      scrollController.dispose();
    }
  }

  Future<void> _confirmDeleteAll(
    BuildContext context,
    AppState state,
    AppThemeColors theme,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: theme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text(
            'Delete all data?',
            style: waveText(fontWeight: FontWeight.w600, color: theme.text),
          ),
          content: Text(
            'This permanently removes all hydration logs, settings, reminders, '
            'and the local encryption key from this device. If the AI '
            'connector is on, its published copy and saved address and token '
            'are erased too. Records already written to Health Connect or '
            'Apple Health are managed by those platforms and are not removed '
            'here. This cannot be undone.',
            style: waveText(color: theme.text2, fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text('Cancel', style: waveText(color: theme.text3)),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.accentDeep,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text('Delete all', style: waveText(color: Colors.white)),
            ),
          ],
        );
      },
    );
    if (confirmed == true) {
      await state.deleteAllData();
    }
  }
}
