import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:wave/services/mcp/ai_connector.dart';
import 'package:wave/state/app_state.dart';
import 'package:wave/theme/app_theme.dart';
import 'package:wave/theme/wave_theme.dart';

/// The optional AI connector card in Settings. Off by default.
class AiConnectorCard extends StatefulWidget {
  const AiConnectorCard({super.key});

  @override
  State<AiConnectorCard> createState() => _AiConnectorCardState();
}

class _AiConnectorCardState extends State<AiConnectorCard> {
  final _url = TextEditingController();
  final _token = TextEditingController();
  AppState? _state;
  bool _isOn = false;
  bool _busy = true;
  bool _refreshing = false;
  String? _error;
  AiConnectorPublication? _publication;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = Provider.of<AppState>(context, listen: false);
    if (!identical(_state, state)) {
      _state?.removeListener(_onStateChanged);
      _state = state;
      state.addListener(_onStateChanged);
      _refresh();
    }
  }

  @override
  void dispose() {
    _state?.removeListener(_onStateChanged);
    _url.dispose();
    _token.dispose();
    super.dispose();
  }

  void _onStateChanged() {
    if (!_busy) _refresh();
  }

  Future<void> _refresh() async {
    final state = _state;
    if (state == null || _refreshing) return;
    _refreshing = true;
    try {
      final settings = await state.aiConnector.settings();
      final publication = await state.aiConnector.lastPublication();
      if (!mounted) return;
      final on = settings != null;
      final changed =
          on != _isOn ||
          publication?.at != _publication?.at ||
          publication?.days != _publication?.days;
      if (changed || _busy) {
        setState(() {
          _isOn = on;
          _publication = publication;
          _busy = false;
        });
      }
    } on AiConnectorException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.message;
      });
    } finally {
      _refreshing = false;
    }
  }

  /// Runs [action] with the card busy, and shows what went wrong if it fails.
  Future<bool> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      await action();
    } on AiConnectorException catch (failure) {
      error = failure.message;
    } catch (_) {
      error = 'Something went wrong on this device. Try again.';
    }
    if (!mounted) return false;
    setState(() {
      _busy = false;
      _error = error;
    });
    return error == null;
  }

  Future<void> _turnOn() async {
    final state = _state!;
    final AiConnectorSettings settings;
    try {
      settings = AiConnectorSettings.parse(_url.text, _token.text);
    } on AiConnectorException catch (failure) {
      setState(() => _error = failure.message);
      return;
    }
    final worked = await _run(() async {
      final publication = await state.turnOnAiConnector(settings);
      _publication = publication;
      _isOn = true;
      _url.clear();
      _token.clear();
    });
    if (worked && mounted) state.showToast('AI connector is on.');
  }

  Future<void> _publishNow() async {
    final state = _state!;
    final worked = await _run(() async {
      _publication = await state.publishAiConnectorNow();
    });
    if (worked && mounted) state.showToast('Water totals published.');
  }

  Future<void> _turnOff() async {
    final state = _state!;
    final theme = state.isDarkTheme
        ? AppThemeColors.dark
        : AppThemeColors.light;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: theme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          'Turn off and erase?',
          style: waveText(fontWeight: FontWeight.w600, color: theme.text),
        ),
        content: Text(
          'This erases the published water totals and disconnects every AI '
          'app. Your logs in Wave stay on this device.',
          style: waveText(color: theme.text2, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            child: Text('Cancel', style: waveText(color: theme.text3)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.accentDeep,
              foregroundColor: Colors.white,
              minimumSize: const Size(48, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Text('Turn off', style: waveText(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final worked = await _run(() async {
      await state.turnOffAiConnector();
      _isOn = false;
      _publication = null;
    });
    if (worked && mounted) state.showToast('AI connector is off.');
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final theme = state.isDarkTheme
        ? AppThemeColors.dark
        : AppThemeColors.light;
    final error = _error ?? state.aiConnectorError;
    return Container(
      padding: const EdgeInsets.all(20),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: theme.surfaceSoft,
                ),
                child: Icon(Icons.hub_rounded, color: theme.accent2, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AI connector',
                      style: waveText(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: theme.text,
                      ),
                    ),
                    Text(
                      _isOn ? 'On' : 'Off',
                      style: waveText(
                        fontSize: 13,
                        color: theme.text2,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Let an AI app read your daily water totals from a connector you '
            'run. Off by default; only daily totals leave this phone.',
            style: waveText(
              fontSize: 13,
              color: theme.text2,
              fontWeight: FontWeight.w500,
              height: 1.4,
            ),
          ),
          if (error != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.surfaceSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                error,
                style: waveText(fontSize: 13, color: theme.text, height: 1.35),
              ),
            ),
          ],
          if (_busy) ...[
            const SizedBox(height: 12),
            LinearProgressIndicator(color: theme.accent),
          ],
          const SizedBox(height: 14),
          if (_isOn) ..._buildOn(theme) else ..._buildOff(theme),
        ],
      ),
    );
  }

  List<Widget> _buildOff(AppThemeColors theme) => [
    Text(
      'Sends each logged day’s date, total ounces, drink count, first and '
      'last drink time, and your current goal. Drink names, caffeine, steps, '
      'body weight, and Health Connect entries are never sent.',
      style: waveText(fontSize: 12.5, color: theme.text3, height: 1.4),
    ),
    const SizedBox(height: 14),
    TextField(
      controller: _url,
      enabled: !_busy,
      keyboardType: TextInputType.url,
      autocorrect: false,
      style: waveText(fontSize: 14, color: theme.text),
      decoration: const InputDecoration(
        labelText: 'Connector address',
        hintText: 'https://your-connector.example.com',
      ),
    ),
    const SizedBox(height: 12),
    TextField(
      controller: _token,
      enabled: !_busy,
      obscureText: true,
      autocorrect: false,
      enableSuggestions: false,
      style: waveText(fontSize: 14, color: theme.text),
      decoration: const InputDecoration(
        labelText: 'Sync token',
        helperText:
            'The WAVE_SYNC_TOKEN you set in Cloudflare, not the '
            'access password.',
        helperMaxLines: 2,
      ),
    ),
    const SizedBox(height: 16),
    SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _busy ? null : _turnOn,
        style: ElevatedButton.styleFrom(
          backgroundColor: theme.accentDeep,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Text(
          'Turn on and publish',
          style: waveText(
            color: Colors.white,
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
  ];

  List<Widget> _buildOn(AppThemeColors theme) {
    final publication = _publication;
    final lastPublished = publication == null
        ? 'Not published yet'
        : 'Last published · '
              '${DateFormat('MMM d, h:mm a').format(publication.at.toLocal())}';
    return [
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          Text(
            lastPublished,
            style: waveText(
              fontSize: 13,
              color: theme.text2,
              fontWeight: FontWeight.w500,
            ),
          ),
          ElevatedButton(
            onPressed: _busy ? null : _publishNow,
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.accentDeep,
              foregroundColor: Colors.white,
              elevation: 0,
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Text(
              'Publish now',
              style: waveText(
                color: Colors.white,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          onPressed: _busy ? null : _turnOff,
          style: OutlinedButton.styleFrom(
            foregroundColor: theme.accentDeep,
            side: BorderSide(color: theme.divider2),
            minimumSize: const Size(48, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          child: Text(
            'Turn off and erase',
            style: waveText(
              color: theme.accentDeep,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    ];
  }
}
