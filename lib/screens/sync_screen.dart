import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:wave/screens/privacy_screen.dart';
import 'package:wave/state/app_state.dart';
import 'package:wave/theme/app_theme.dart';
import 'package:wave/theme/wave_theme.dart';

class SyncScreen extends StatelessWidget {
  const SyncScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final theme = state.isDarkTheme
        ? AppThemeColors.dark
        : AppThemeColors.light;

    // Health Connect Card Colors
    final connCardBg = state.healthConnectConnected
        ? [theme.brandGradStart, theme.brandGradEnd]
        : [theme.gradMutedStart, theme.gradMutedEnd];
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
                'Health Connect',
                style: waveText(
                  fontSize: 26,
                  fontWeight: FontWeight.w600,
                  color: theme.text,
                ),
              ),
              const SizedBox(height: 16),
              // Health Connect status card
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: connCardBg,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: state.healthConnectConnected
                          ? const Color(0xFF1F8FD0).withOpacity(0.28)
                          : theme.shadow,
                      blurRadius: 30,
                      offset: const Offset(0, 14),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withOpacity(0.22),
                                ),
                                child: const Icon(
                                  Icons.favorite_rounded,
                                  color: Colors.white,
                                  size: 26,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Health Connect',
                                    style: waveText(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                  Text(
                                    connLabel,
                                    style: waveText(
                                      fontSize: 13,
                                      color: Colors.white.withOpacity(0.95),
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Switch(
                            value: state.healthConnectConnected,
                            onChanged: (val) => state.toggleHealthConnect(),
                            activeColor: Colors.white,
                            activeTrackColor: Colors.white.withOpacity(0.35),
                            inactiveThumbColor: Colors.white,
                            inactiveTrackColor: Colors.white.withOpacity(0.35),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Divider(color: Colors.white.withOpacity(0.2), height: 1),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Last sync · ${state.lastSyncStr}',
                            style: waveText(
                              fontSize: 13,
                              color: Colors.white.withOpacity(0.95),
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: state.healthConnectConnected
                                ? () => state.syncNow()
                                : null,
                            icon: const Icon(Icons.sync_rounded, size: 17),
                            label: const Text('Sync now'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: theme.surface,
                              foregroundColor: state.healthConnectConnected
                                  ? theme.accent2
                                  : theme.text3,
                              elevation: 0,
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
                    final bool enabled = perm['enabled'] == true;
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
              // Other Apps header
              Text(
                'OTHER APPS',
                style: waveText(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: theme.text3,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 10),
              // Other Apps list
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: state.otherApps.length,
                separatorBuilder: (context, index) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final app = state.otherApps[index];
                  final statusText =
                      app['status'] as String? ?? 'Not available';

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
                        onTap: () => _showOtherAppDialog(context, theme, index),
                        borderRadius: BorderRadius.circular(18),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                app['name'] as String,
                                style: waveText(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: theme.text,
                                ),
                              ),
                              Text(
                                statusText,
                                style: waveText(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: theme.text3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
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
                subtitle: 'Download a JSON copy of your logs and settings',
                onTap: () => _showExportDialog(context, state, theme),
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
              const SizedBox(height: 8),
              _buildDataTile(
                context,
                theme: theme,
                icon: Icons.privacy_tip_rounded,
                title: 'Privacy Policy',
                subtitle: 'Privacy Policy and Notice at Collection',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PrivacyScreen()),
                ),
              ),
              const SizedBox(height: 16),
              // Replay setup button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => state.navigateTo('onboard'),
                  icon: Icon(
                    Icons.replay_rounded,
                    color: theme.text2,
                    size: 19,
                  ),
                  label: const Text('Replay setup'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.surface,
                    foregroundColor: theme.text2,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    side: BorderSide.none,
                    shadowColor: theme.shadow,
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
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: theme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text(
            'Export my data',
            style: waveText(fontWeight: FontWeight.w600, color: theme.text),
          ),
          content: SizedBox(
            width: double.maxFinite,
            height: 260,
            child: SingleChildScrollView(
              child: SelectableText(
                json,
                style: waveText(fontSize: 12, color: theme.text2),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text('Close', style: waveText(color: theme.text3)),
            ),
            ElevatedButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: json));
                if (!dialogContext.mounted) return;
                Navigator.of(dialogContext).pop();
                state.showToast('Data copied to clipboard');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.accentDeep,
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
            'and the local encryption key from this device. Records already '
            'written to Health Connect or Apple Health are managed by those '
            'platforms and are not removed here. This cannot be undone.',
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

  void _showOtherAppDialog(
    BuildContext context,
    AppThemeColors theme,
    int index,
  ) {
    final state = Provider.of<AppState>(context, listen: false);
    final app = state.otherApps[index];
    final name = app['name'] as String;
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: theme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text(
            name,
            style: waveText(fontWeight: FontWeight.w600, color: theme.text),
          ),
          content: Text(
            'Not available yet. $name sync is not implemented in this '
            'version — this card is a placeholder only.',
            style: waveText(color: theme.text2, fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Close', style: waveText(color: theme.text3)),
            ),
          ],
        );
      },
    );
  }
}
