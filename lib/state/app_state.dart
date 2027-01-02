import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:health/health.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wave/models/drink_entry.dart';
import 'package:wave/security/local_encryption.dart';
import 'package:wave/services/mcp/ai_connector.dart';
import 'package:wave/utils/milestones.dart' as ms;

class AppState extends ChangeNotifier {
  final LocalEncryption _encryption;
  final AiConnector _connector;

  String _currentScreen = 'home';
  bool _hasCompletedOnboarding = false;
  bool _didNavigate = false;
  double _goalOz = 100.0;
  bool _isDarkTheme = false;
  String _unit = 'oz';
  List<DrinkEntry> _entries = [];

  // Milestone logging settings
  int _milestoneCount = 4; // 2, 3 or 4 checkpoints per day
  ms.LoggingMode _loggingMode = ms.LoggingMode.milestones;
  bool _spreadMilestones = true; // space targets evenly between wake and sleep

  // Reminder settings
  bool _adaptiveReminders = true;
  String _wakeTime = '7:00 AM';
  String _sleepTime = '10:30 PM';
  int _reminderInterval = 90; // in minutes
  List<Map<String, dynamic>> _reminders = [];

  // Health Connect settings
  bool _healthConnectConnected = false;
  String _lastSyncStr = 'never';
  List<Map<String, dynamic>> _permissions = _defaultPermissions();
  static List<Map<String, dynamic>> _defaultPermissions() => [
    {
      'label': 'Read hydration',
      'desc': 'Pull water logged in other apps',
      'enabled': false,
    },
    {
      'label': 'Write hydration',
      'desc': 'Save your milestones to Health Connect',
      'enabled': false,
    },
    {
      'label': 'Nutrition',
      'desc': 'Caffeine & calories from drinks',
      'enabled': false,
    },
    {
      'label': 'Activity & workouts',
      'desc': 'Adds 4 oz per 1,000 steps, shown next to your goal',
      'enabled': false,
    },
    {
      'label': 'Body weight',
      'desc': 'Suggests a goal in goal setup, for you to accept',
      'enabled': false,
    },
  ];

  // Health Connect synced variables
  int _syncedSteps = 0;
  DateTime? _stepsSyncedAt;
  double _syncedWeightLbs = 0.0;

  // Onboarding temporary states
  double _onbGoal = 100.0;

  // Toast notifications
  String? _toastMessage;

  // Optional AI connector
  String? _aiConnectorError;
  bool _aiPublishInFlight = false;

  // Export clipboard auto-clear
  static const Duration exportClipboardClearDelay = Duration(seconds: 60);
  Timer? _exportClipboardTimer;
  DateTime? _exportClipboardClearAt;
  String? _pendingExportClipboard;

  // Getters
  String get currentScreen => _currentScreen;
  bool get hasCompletedOnboarding => _hasCompletedOnboarding;

  /// The goal the user set. Synced steps and weight never change it.
  double get goalOz => _goalOz;

  /// Extra water for today's steps, e.g. '+4 oz for 1,000 steps today', or
  /// null when there is none. Shown next to the goal, never added to it.
  String? activityExtraLabel({DateTime? now}) {
    now ??= DateTime.now();
    final synced = _stepsSyncedAt;
    if (!_healthConnectConnected ||
        _permissions[3]['enabled'] != true ||
        synced == null ||
        !DateUtils.isSameDay(synced, now)) {
      return null;
    }
    final thousands = _syncedSteps ~/ 1000;
    if (thousands == 0) return null;
    return '+${thousands * 4} oz for $thousands,000 steps today';
  }

  /// Goal suggested by the synced weight (half the pounds, in oz), or null.
  /// Only used when the user accepts it in goal setup.
  int? get weightGoalOz {
    if (!_healthConnectConnected ||
        _permissions[4]['enabled'] != true ||
        _syncedWeightLbs <= 0.0) {
      return null;
    }
    return (_syncedWeightLbs * 0.5).clamp(32.0, 200.0).round();
  }

  int get syncedSteps => _syncedSteps;
  double get syncedWeightLbs => _syncedWeightLbs;
  bool get isDarkTheme => _isDarkTheme;
  String get unit => _unit;
  List<DrinkEntry> get entries => _entries;
  int get milestoneCount => _milestoneCount;
  ms.LoggingMode get loggingMode => _loggingMode;
  bool get spreadMilestones => _spreadMilestones;
  bool get adaptiveReminders => _adaptiveReminders;
  String get wakeTime => _wakeTime;
  String get sleepTime => _sleepTime;
  int get reminderInterval => _reminderInterval;
  List<Map<String, dynamic>> get reminders => _reminders;
  bool get healthConnectConnected => _healthConnectConnected;
  String get lastSyncStr => _lastSyncStr;
  List<Map<String, dynamic>> get permissions => _permissions;
  double get onbGoal => _onbGoal;
  String? get toastMessage => _toastMessage;
  AiConnector get aiConnector => _connector;
  String? get aiConnectorError => _aiConnectorError;

  // Constructor loads persisted settings
  AppState({LocalEncryption? encryption, AiConnector? connector})
    : _encryption = encryption ?? LocalEncryption(),
      _connector = connector ?? AiConnector() {
    _loadFromPrefs().then((_) {
      _initHealth();
    });
  }

  void _initHealth() async {
    await Health().configure();
    if (_healthConnectConnected) {
      bool available = await Health().isHealthConnectAvailable();
      if (available) {
        syncNow(silent: true);
      }
    }
  }

  // Load from local storage
  Future<void> _loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _goalOz = prefs.getDouble('goalOz') ?? 100.0;
      _isDarkTheme = prefs.getBool('isDarkTheme') ?? false;
      _unit = prefs.getString('unit') ?? 'oz';
      _adaptiveReminders = prefs.getBool('adaptiveReminders') ?? true;
      _wakeTime = prefs.getString('wakeTime') ?? '7:00 AM';
      _sleepTime = prefs.getString('sleepTime') ?? '10:30 PM';
      _reminderInterval = prefs.getInt('reminderInterval') ?? 90;
      final storedCount = prefs.getInt('milestoneCount');
      _milestoneCount = _validMilestoneCounts.contains(storedCount)
          ? storedCount!
          : 4;
      _loggingMode = prefs.getString('loggingMode') == 'everyDrink'
          ? ms.LoggingMode.everyDrink
          : ms.LoggingMode.milestones;
      _spreadMilestones = prefs.getBool('spreadMilestones') ?? true;
      _healthConnectConnected =
          prefs.getBool('healthConnectConnected') ?? false;
      _hasCompletedOnboarding =
          prefs.getBool('hasCompletedOnboarding') ?? false;
      if (!_hasCompletedOnboarding && !_didNavigate) {
        _currentScreen = 'onboard';
      }
      // Health Connect metrics are refreshed on launch instead of persisted.
      await prefs.remove('syncedSteps');
      await prefs.remove('syncedWeightLbs');

      // Load entries from encrypted storage, migrating legacy plaintext data.
      final encryptedEntries = prefs.getString('entriesEncrypted');
      String? entriesJson;
      if (encryptedEntries != null) {
        entriesJson = await _encryption.decrypt(encryptedEntries);
      }
      if (encryptedEntries == null) {
        entriesJson = prefs.getString('entries');
        if (entriesJson != null) {
          final migrated = await _encryption.encrypt(entriesJson);
          await prefs.setString('entriesEncrypted', migrated);
          await prefs.remove('entries');
        }
      }
      if (encryptedEntries != null &&
          entriesJson != null &&
          _encryption.isLegacyPayload(encryptedEntries)) {
        final migrated = await _encryption.encrypt(entriesJson);
        await prefs.setString('entriesEncrypted', migrated);
      }
      if (entriesJson != null) {
        final List<dynamic> decoded = jsonDecode(entriesJson);
        _entries = decoded.map((e) => DrinkEntry.fromJson(e)).toList();
      }

      // Load reminders
      final remindersJson = prefs.getString('reminders');
      if (remindersJson != null) {
        final List<dynamic> decoded = jsonDecode(remindersJson);
        _reminders = decoded.map((r) => Map<String, dynamic>.from(r)).toList();
      }

      // Load permissions
      final permsJson = prefs.getString('permissions');
      if (permsJson != null) {
        final List<dynamic> decoded = jsonDecode(permsJson);
        _permissions = decoded
            .map((p) => Map<String, dynamic>.from(p))
            .toList();
        // Descriptions are saved with the switches, so refresh old wording.
        for (final current in _defaultPermissions()) {
          for (final p in _permissions) {
            if (p['label'] == current['label']) p['desc'] = current['desc'];
          }
        }
      }
      notifyListeners();
    } catch (_) {
      if (kDebugMode) {
        debugPrint('Error loading preferences');
      }
    }
  }

  // Save changes to local storage
  Future<void> _saveToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('goalOz', _goalOz);
      await prefs.setBool('isDarkTheme', _isDarkTheme);
      await prefs.setString('unit', _unit);
      await prefs.setBool('adaptiveReminders', _adaptiveReminders);
      await prefs.setString('wakeTime', _wakeTime);
      await prefs.setString('sleepTime', _sleepTime);
      await prefs.setInt('reminderInterval', _reminderInterval);
      await prefs.setInt('milestoneCount', _milestoneCount);
      await prefs.setString('loggingMode', _loggingMode.name);
      await prefs.setBool('spreadMilestones', _spreadMilestones);
      await prefs.setBool('healthConnectConnected', _healthConnectConnected);
      await prefs.setBool('hasCompletedOnboarding', _hasCompletedOnboarding);
      await prefs.remove('syncedSteps');
      await prefs.remove('syncedWeightLbs');
      await prefs.remove('otherApps');

      final entriesJson = jsonEncode(_entries.map((e) => e.toJson()).toList());
      await prefs.setString(
        'entriesEncrypted',
        await _encryption.encrypt(entriesJson),
      );
      await prefs.remove('entries');

      final remindersJson = jsonEncode(_reminders);
      await prefs.setString('reminders', remindersJson);

      final permsJson = jsonEncode(_permissions);
      await prefs.setString('permissions', permsJson);
    } catch (_) {
      if (kDebugMode) {
        debugPrint('Error saving preferences');
      }
    }
  }

  // Active hours setters
  void setWakeTime(String time) {
    _wakeTime = time;
    _saveToPrefs();
    notifyListeners();
  }

  void setSleepTime(String time) {
    _sleepTime = time;
    _saveToPrefs();
    notifyListeners();
  }

  // Data rights: user-initiated export of locally stored data.
  Map<String, dynamic> exportData() => {
    'app': 'Wave',
    'schemaVersion': 1,
    'exportedAt': DateTime.now().toUtc().toIso8601String(),
    'settings': {
      'goalOz': _goalOz,
      'unit': _unit,
      'isDarkTheme': _isDarkTheme,
      'adaptiveReminders': _adaptiveReminders,
      'wakeTime': _wakeTime,
      'sleepTime': _sleepTime,
      'reminderInterval': _reminderInterval,
      'milestoneCount': _milestoneCount,
      'loggingMode': _loggingMode.name,
      'spreadMilestones': _spreadMilestones,
      'healthConnectConnected': _healthConnectConnected,
      'reminders': _reminders,
      'permissions': _permissions,
      'syncedSteps': _syncedSteps,
      'syncedWeightLbs': _syncedWeightLbs,
    },
    'entries': _entries.map((e) => e.toJson()).toList(),
  };

  String exportDataJson() =>
      const JsonEncoder.withIndent('  ').convert(exportData());

  /// Copies plaintext export JSON to the clipboard and clears it after
  /// [exportClipboardClearDelay] while Wave is open, or on the next resume
  /// once the deadline has passed, when the clipboard still holds that export.
  Future<void> copyExportToClipboard(String json) async {
    await Clipboard.setData(ClipboardData(text: json));
    _pendingExportClipboard = json;
    final clearAt = DateTime.now().add(exportClipboardClearDelay);
    _exportClipboardClearAt = clearAt;
    _exportClipboardTimer?.cancel();
    _exportClipboardTimer = Timer(exportClipboardClearDelay, () async {
      if (_exportClipboardClearAt == clearAt) {
        await _clearPendingExportClipboard();
      }
    });
    showToast(
      'Data copied; clipboard clears in 60s while Wave is open or when you '
      'return',
    );
  }

  /// Clears the pending export if its 60-second deadline has passed.
  /// Call this when the app resumes from the background.
  Future<void> checkPendingExportClipboard() async {
    final clearAt = _exportClipboardClearAt;
    if (_pendingExportClipboard == null || clearAt == null) return;
    if (!DateTime.now().isAfter(clearAt)) return;
    await _clearPendingExportClipboard();
  }

  /// Cancels the auto-clear timer and clears the clipboard if it still holds
  /// the pending plaintext export.
  Future<void> _clearPendingExportClipboard() async {
    _exportClipboardTimer?.cancel();
    _exportClipboardTimer = null;
    _exportClipboardClearAt = null;
    final expected = _pendingExportClipboard;
    _pendingExportClipboard = null;
    if (expected == null) return;
    final current = await Clipboard.getData(Clipboard.kTextPlain);
    if (current?.text == expected) {
      await Clipboard.setData(const ClipboardData(text: ''));
    }
  }

  @override
  void dispose() {
    unawaited(_clearPendingExportClipboard());
    super.dispose();
  }

  void _setAiConnectorError(String? message) {
    if (_aiConnectorError == message) return;
    _aiConnectorError = message;
    notifyListeners();
  }

  /// Publishes daily totals when the app goes to the background, only if they
  /// changed. At most one request is in flight, and a failure never holds up
  /// logging; the card shows it.
  Future<void> publishAiConnectorOnBackground() async {
    if (_aiPublishInFlight) return;
    _aiPublishInFlight = true;
    try {
      final publication = await _connector.publishIfChanged(
        goalOz: _goalOz,
        entries: _entries,
      );
      if (publication != null) _setAiConnectorError(null);
    } on AiConnectorException catch (error) {
      _setAiConnectorError(error.message);
    } catch (_) {
      _setAiConnectorError('Something went wrong on this device. Try again.');
    } finally {
      _aiPublishInFlight = false;
    }
  }

  Future<AiConnectorPublication> turnOnAiConnector(
    AiConnectorSettings settings,
  ) async {
    try {
      final publication = await _connector.turnOn(
        settings,
        goalOz: _goalOz,
        entries: _entries,
      );
      _setAiConnectorError(null);
      return publication;
    } on AiConnectorException catch (error) {
      _setAiConnectorError(error.message);
      rethrow;
    }
  }

  Future<AiConnectorPublication> publishAiConnectorNow() async {
    try {
      final publication = await _connector.publish(
        goalOz: _goalOz,
        entries: _entries,
      );
      _setAiConnectorError(null);
      return publication;
    } on AiConnectorException catch (error) {
      _setAiConnectorError(error.message);
      rethrow;
    }
  }

  Future<bool> turnOffAiConnector({bool evenIfUnreachable = false}) async {
    try {
      final erased = await _connector.turnOff(
        evenIfUnreachable: evenIfUnreachable,
      );
      _setAiConnectorError(null);
      return erased;
    } on AiConnectorException catch (error) {
      _setAiConnectorError(error.message);
      rethrow;
    }
  }

  /// Deletes all locally stored logs, settings, and the encryption key.
  Future<void> deleteAllData() async {
    await _clearPendingExportClipboard();
    var connectorErased = true;
    try {
      connectorErased = await _connector.turnOff(evenIfUnreachable: true);
    } catch (_) {
      connectorErased = false;
    }
    _aiConnectorError = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await _encryption.deleteKey();

    _entries = [];
    _goalOz = 100.0;
    _isDarkTheme = false;
    _unit = 'oz';
    _adaptiveReminders = true;
    _wakeTime = '7:00 AM';
    _sleepTime = '10:30 PM';
    _reminderInterval = 90;
    _milestoneCount = 4;
    _loggingMode = ms.LoggingMode.milestones;
    _spreadMilestones = true;
    _reminders = [];
    _healthConnectConnected = false;
    _hasCompletedOnboarding = false;
    _lastSyncStr = 'never';
    _permissions = _defaultPermissions();
    _syncedSteps = 0;
    _stepsSyncedAt = null;
    _syncedWeightLbs = 0.0;

    showToast(
      connectorErased
          ? 'All data deleted'
          : 'All data deleted. The AI connector could not be reached; its '
                'published copy may remain.',
    );
    notifyListeners();
  }

  // Navigation
  void navigateTo(String screenName) {
    _didNavigate = true;
    _currentScreen = screenName;
    if (screenName == 'onboard') {
      _onbGoal = _goalOz;
    }
    notifyListeners();
  }

  // Toast helper
  void showToast(String message) {
    _toastMessage = message;
    notifyListeners();
    Future.delayed(const Duration(milliseconds: 1900), () {
      if (_toastMessage == message) {
        _toastMessage = null;
        notifyListeners();
      }
    });
  }

  // Toggle Theme
  void toggleTheme() {
    _isDarkTheme = !_isDarkTheme;
    _saveToPrefs();
    notifyListeners();
  }

  // Set daily goal (oz), clamped to the same range as onboarding.
  void setGoalOz(double oz) {
    final clamped = oz.clamp(32.0, 200.0);
    if (clamped == _goalOz) return;
    _goalOz = clamped;
    _saveToPrefs();
    notifyListeners();
  }

  // Set Unit Preference
  void setUnit(String unit) {
    if (_unit != unit) {
      _unit = unit;
      _saveToPrefs();
      notifyListeners();
    }
  }

  // Add Log Entry
  void addDrinkEntry(DrinkEntry entry) {
    _entries.add(entry);
    showToast('+${entry.oz.round()} oz ${entry.name}');
    _saveToPrefs();
    notifyListeners();
    _postLogToHealthConnect(entry);
  }

  // Health Connect upload helpers
  void _postLogToHealthConnect(DrinkEntry entry) {
    if (_healthConnectConnected) {
      if (_permissions[1]['enabled'] == true) {
        _writeHydrationToHealthConnect(entry);
      }
      if (_permissions[2]['enabled'] == true) {
        _writeNutritionToHealthConnect(entry);
      }
    }
  }

  Future<void> _writeHydrationToHealthConnect(DrinkEntry entry) async {
    try {
      final double liters = entry.hydration / 33.814;
      bool success = await Health().writeHealthData(
        value: liters,
        type: HealthDataType.WATER,
        startTime: entry.time,
        endTime: entry.time,
      );
      if (success) {
        if (kDebugMode) {
          debugPrint('Successfully wrote hydration to Health Connect');
        }
      } else {
        if (kDebugMode) {
          debugPrint('Failed to write hydration to Health Connect');
        }
      }
    } catch (_) {
      if (kDebugMode) {
        debugPrint('Error writing hydration to Health Connect');
      }
    }
  }

  Future<void> _writeNutritionToHealthConnect(DrinkEntry entry) async {
    try {
      if (entry.name.toLowerCase() == 'coffee') {
        final double caffeineMg = entry.oz * 12.5;
        if (Platform.isAndroid) {
          await Health().writeMeal(
            mealType: MealType.SNACK,
            startTime: entry.time,
            endTime: entry.time,
            name: 'Coffee',
            caffeine: caffeineMg,
          );
        } else {
          await Health().writeHealthData(
            value: caffeineMg,
            type: HealthDataType.DIETARY_CAFFEINE,
            startTime: entry.time,
            endTime: entry.time,
          );
        }
      }
    } catch (_) {
      if (kDebugMode) {
        debugPrint('Error writing nutrition to Health Connect');
      }
    }
  }

  // Quick Add convenience methods
  void quickAddGlass() {
    addDrinkEntry(
      DrinkEntry(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: 'Water',
        icon: 'water_drop',
        oz: 8.0,
        hydration: 8.0,
        time: DateTime.now(),
        source: 'Quick add',
      ),
    );
  }

  void quickAddBottle() {
    addDrinkEntry(
      DrinkEntry(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: 'Water',
        icon: 'water_drop',
        oz: 16.0,
        hydration: 16.0,
        time: DateTime.now(),
        source: 'Quick add',
      ),
    );
  }

  void quickAddCoffee() {
    addDrinkEntry(
      DrinkEntry(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: 'Coffee',
        icon: 'local_cafe',
        oz: 12.0,
        hydration: 10.0,
        time: DateTime.now(),
        source: 'Quick add',
      ),
    );
  }

  /// Logs [oz] of water for a drink that isn't a full checkpoint.
  void logExactAmount(double oz) {
    addDrinkEntry(
      DrinkEntry(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: 'Water',
        icon: 'water_drop',
        oz: oz,
        hydration: oz,
        time: DateTime.now(),
        source: 'Exact amount',
      ),
    );
  }

  // Remove Entry
  void removeEntry(String id) {
    _entries.removeWhere((e) => e.id == id);
    _saveToPrefs();
    notifyListeners();
  }

  // Correct an entry in place.
  void updateEntry(
    String id, {
    required String name,
    required double oz,
    required double hydration,
  }) {
    final index = _entries.indexWhere((e) => e.id == id);
    if (index == -1) return;
    _entries[index] = _entries[index].copyWith(
      name: name,
      oz: oz,
      hydration: hydration,
    );
    _saveToPrefs();
    notifyListeners();
  }

  // Reminders configurations
  void toggleAdaptiveReminders() {
    _adaptiveReminders = !_adaptiveReminders;
    _saveToPrefs();
    notifyListeners();
  }

  void incrementInterval() {
    if (_reminderInterval < 240) {
      _reminderInterval += 15;
      _saveToPrefs();
      notifyListeners();
    }
  }

  void decrementInterval() {
    if (_reminderInterval > 30) {
      _reminderInterval -= 15;
      _saveToPrefs();
      notifyListeners();
    }
  }

  void toggleReminderRow(int index) {
    _reminders[index]['enabled'] = !_reminders[index]['enabled'];
    _saveToPrefs();
    notifyListeners();
  }

  // Health Connect real operations
  List<HealthDataType> _mapPermissionToTypes(int index) {
    switch (index) {
      case 0: // Read hydration
        return [HealthDataType.WATER];
      case 1: // Write hydration
        return [HealthDataType.WATER];
      case 2: // Nutrition
        if (Platform.isAndroid) {
          return [HealthDataType.NUTRITION];
        }
        return [HealthDataType.DIETARY_CAFFEINE];
      case 3: // Activity & workouts
        return [HealthDataType.STEPS];
      case 4: // Body weight
        return [HealthDataType.WEIGHT];
      default:
        return [];
    }
  }

  List<HealthDataAccess> _mapPermissionToAccess(int index) {
    switch (index) {
      case 0:
        return [HealthDataAccess.READ];
      case 1:
        return [HealthDataAccess.WRITE];
      case 2:
        if (Platform.isAndroid) {
          return [HealthDataAccess.WRITE];
        }
        return [HealthDataAccess.WRITE];
      case 3:
        return [HealthDataAccess.READ];
      case 4:
        return [HealthDataAccess.READ];
      default:
        return [];
    }
  }

  /// The access Wave has for each permission, without asking for any: true,
  /// false, or null for read access on iOS, which Apple does not disclose.
  Future<List<bool?>> _healthAccess() async => [
    for (int i = 0; i < _permissions.length; i++)
      await Health().hasPermissions(
        _mapPermissionToTypes(i),
        permissions: _mapPermissionToAccess(i),
      ),
  ];

  /// Whether the permission at [index] is in use: connected and switched on.
  bool isPermissionOn(int index) =>
      _healthConnectConnected && _permissions[index]['enabled'] == true;

  bool _isAskingForHealthAccess = false;

  /// Turns on the permission at [index], or Health Connect as a whole when
  /// [index] is null. Opens at most one request, and none for access that was
  /// already granted. The first request covers every permission, so the user
  /// picks what to share on Health Connect's own screen; the switches then
  /// follow what was granted.
  Future<void> _turnOnHealth([int? index]) async {
    if (_isAskingForHealthAccess) return;
    _isAskingForHealthAccess = true;
    try {
      if (!await Health().isHealthConnectAvailable()) {
        showToast('Health Connect unavailable');
        return;
      }

      final all = Iterable<int>.generate(_permissions.length);
      final before = await _healthAccess();
      final onlyOne =
          index != null && (_healthConnectConnected || before.contains(true));
      final wanted = onlyOne ? [index] : all;

      var access = before;
      var answered = false;
      if (!wanted.any((i) => before[i] == true) ||
          wanted.any((i) => before[i] == null)) {
        answered = await Health().requestAuthorization(
          wanted.expand(_mapPermissionToTypes).toList(),
          permissions: wanted.expand(_mapPermissionToAccess).toList(),
        );
        access = await _healthAccess();
      }
      // iOS never says whether read access was granted, so once the request has
      // been answered an undisclosed one counts as allowed, not as denied.
      final allowed = wanted.where((i) => access[i] ?? answered).toSet();
      if (allowed.isEmpty) {
        showToast('Not allowed. You can change this in Health Connect');
        return;
      }

      // Reconnecting keeps a permission off if it was switched off in Wave.
      bool wasOn(int i) => i == index || _permissions[i]['enabled'] == true;
      final kept = allowed.where(wasOn).toSet();
      final isFirstRequest = before.every((a) => a == false);
      final on = isFirstRequest || kept.isEmpty ? allowed : kept;
      for (final i in all) {
        if (onlyOne && _healthConnectConnected && i != index) continue;
        _permissions[i]['enabled'] = on.contains(i);
      }
      showToast(
        _healthConnectConnected
            ? 'Permission granted'
            : 'Connected to Health Connect',
      );
      _healthConnectConnected = true;
      _saveToPrefs();
      notifyListeners();
      syncNow();
    } catch (_) {
      if (kDebugMode) {
        debugPrint('Error requesting health permissions');
      }
      showToast('Health Connect unavailable');
    } finally {
      _isAskingForHealthAccess = false;
    }
  }

  /// Switches off every permission whose access is gone, for example after it
  /// was removed in Health Connect, and disconnects when none is left.
  Future<void> _dropRevokedPermissions() async {
    final access = await _healthAccess();
    for (int i = 0; i < _permissions.length; i++) {
      if (access[i] == false) _permissions[i]['enabled'] = false;
    }
    _disconnectIfNothingIsOn();
    _saveToPrefs();
    notifyListeners();
  }

  void _disconnectIfNothingIsOn() {
    if (!_permissions.any((p) => p['enabled'] == true)) {
      _healthConnectConnected = false;
    }
  }

  Future<void> toggleHealthConnect() async {
    if (!_healthConnectConnected) return _turnOnHealth();
    _healthConnectConnected = false;
    showToast('Disconnected');
    _saveToPrefs();
    notifyListeners();
  }

  Future<void> syncNow({bool silent = false}) async {
    if (!_healthConnectConnected) return;

    try {
      if (Platform.isAndroid) {
        bool available = await Health().isHealthConnectAvailable();
        if (!available) {
          if (!silent) {
            showToast('Health Connect unavailable');
          }
          return;
        }
      }
      await _dropRevokedPermissions();
      if (!_healthConnectConnected) {
        if (!silent) {
          showToast('Health Connect access is off');
        }
        return;
      }
      final now = DateTime.now();
      final midnight = DateTime(now.year, now.month, now.day);

      // 1. Sync Hydration logs (Read Hydration)
      if (_permissions[0]['enabled'] == true) {
        List<HealthDataPoint> waterPoints = await Health()
            .getHealthDataFromTypes(
              startTime: midnight,
              endTime: now,
              types: [HealthDataType.WATER],
            );
        for (var point in waterPoints) {
          if (point.value is NumericHealthValue) {
            if (point.sourceId == 'com.twang.wave' ||
                point.sourceName == 'com.twang.wave' ||
                point.sourceId == 'com.twang.wave.wave' ||
                point.sourceName == 'com.twang.wave.wave') {
              continue;
            }
            if (_entries.any((e) => e.id == point.uuid)) {
              continue;
            }

            final double liters = (point.value as NumericHealthValue)
                .numericValue
                .toDouble();
            final double oz = liters * 33.814;

            _entries.add(
              DrinkEntry(
                id: point.uuid,
                name: 'Water',
                icon: 'water_drop',
                oz: oz.roundToDouble(),
                hydration: oz.roundToDouble(),
                time: point.dateFrom,
                source: 'Health Connect',
              ),
            );
          }
        }
      }

      // 2. Sync Steps / Activity
      if (_permissions[3]['enabled'] == true) {
        _syncedSteps = await Health().getTotalStepsInInterval(midnight, now);
        _stepsSyncedAt = now;
      }

      // 3. Sync Body Weight
      if (_permissions[4]['enabled'] == true) {
        List<HealthDataPoint> weightPoints = await Health()
            .getHealthDataFromTypes(
              startTime: now.subtract(const Duration(days: 30)),
              endTime: now,
              types: [HealthDataType.WEIGHT],
            );
        if (weightPoints.isNotEmpty) {
          weightPoints.sort((a, b) => b.dateFrom.compareTo(a.dateFrom));
          var newestWeight = weightPoints.first;
          if (newestWeight.value is NumericHealthValue) {
            double weightKg = (newestWeight.value as NumericHealthValue)
                .numericValue
                .toDouble();
            _syncedWeightLbs = weightKg * 2.20462;
          }
        }
      }

      _lastSyncStr = 'just now';
      if (!silent) {
        showToast('Synced with Health Connect');
      }
      _saveToPrefs();
      notifyListeners();
    } catch (_) {
      if (kDebugMode) {
        debugPrint('Error syncing with Health Connect');
      }
      if (!silent) {
        showToast('Sync failed');
      }
    }
  }

  Future<void> togglePermission(int index) async {
    if (!isPermissionOn(index)) return _turnOnHealth(index);
    _permissions[index]['enabled'] = false;
    _disconnectIfNothingIsOn();
    _saveToPrefs();
    notifyListeners();
  }

  // Onboarding controls
  void adjustOnbGoal(double delta) {
    _onbGoal = (onbGoal + delta).clamp(48.0, 200.0);
    notifyListeners();
  }

  Future<void> finishOnboarding() async {
    _goalOz = _onbGoal;
    _hasCompletedOnboarding = true;
    _currentScreen = 'home';
    showToast("You're all set");
    await _saveToPrefs();
    notifyListeners();
  }

  // Milestone logging
  static const _validMilestoneCounts = [2, 3, 4];

  void setMilestoneCount(int count) {
    if (!_validMilestoneCounts.contains(count) || count == _milestoneCount) {
      return;
    }
    _milestoneCount = count;
    _saveToPrefs();
    notifyListeners();
  }

  void setLoggingMode(ms.LoggingMode mode) {
    if (mode == _loggingMode) return;
    _loggingMode = mode;
    _saveToPrefs();
    notifyListeners();
  }

  void setSpreadMilestones(bool spread) {
    if (spread == _spreadMilestones) return;
    _spreadMilestones = spread;
    _saveToPrefs();
    notifyListeners();
  }

  /// Size of the next milestone (the last one once all are hit), e.g. 32 oz at
  /// 128 / 4. When the goal doesn't divide evenly, the last one makes up the
  /// difference: 100 / 3 is 33, 33, 34.
  double get milestoneSizeOz =>
      _milestoneOz(milestonesComplete ? _milestoneCount - 1 : milestonesDone);

  double _milestoneOz(int index) {
    final thresholds = milestoneThresholdsOz;
    return thresholds[index] - (index == 0 ? 0.0 : thresholds[index - 1]);
  }

  /// Cumulative oz at which each milestone is reached; the last equals goalOz.
  List<double> get milestoneThresholdsOz =>
      ms.milestoneThresholds(goalOz, _milestoneCount);

  /// Milestones reached today. Derived from total intake, so exact logs count.
  int get milestonesDone =>
      ms.milestonesReached(totalConsumedToday, milestoneThresholdsOz);

  bool get milestonesComplete => milestonesDone >= _milestoneCount;

  /// Zero-based index of the next milestone; equals milestoneCount when done.
  int get nextMilestoneIndex => milestonesDone;

  /// Oz drunk since the last reached milestone (0 when none reached yet).
  double get ozIntoNextMilestone {
    final done = milestonesDone;
    final base = done == 0 ? 0.0 : milestoneThresholdsOz[done - 1];
    return (totalConsumedToday - base).clamp(0.0, double.infinity);
  }

  /// When each milestone reached today was hit, in order.
  List<DateTime> get milestoneHitTimesToday =>
      ms.milestoneHitTimes(_entriesOn(DateTime.now()), milestoneThresholdsOz);

  /// Target time per milestone in minutes after midnight (can exceed 1440 if
  /// the sleep time is after midnight). Evenly spread between wake and sleep
  /// when [spreadMilestones] is on, otherwise fixed defaults.
  List<int> get milestoneTargetMinutes => ms.milestoneTargetMinutes(
    count: _milestoneCount,
    spread: _spreadMilestones,
    wake: _wakeTime,
    sleep: _sleepTime,
  );

  /// [milestoneTargetMinutes] formatted like '10:00 AM'.
  List<String> get milestoneTargetLabels =>
      milestoneTargetMinutes.map(ms.formatClockMinutes).toList();

  /// True when the next milestone's target time has passed at [now].
  bool isBehindNextTarget({DateTime? now}) {
    now ??= DateTime.now();
    final next = _milestoneIndexAt(now);
    if (next >= _milestoneCount) return false;
    final midnight = DateTime(now.year, now.month, now.day);
    final target = midnight.add(
      Duration(minutes: milestoneTargetMinutes[next]),
    );
    return now.isAfter(target);
  }

  /// Logs one milestone (milestone-sized water entry), no-op when all reached.
  /// Saves to Health Connect through the normal write path.
  void logMilestone({DateTime? now}) {
    now ??= DateTime.now();
    final index = _milestoneIndexAt(now);
    if (index >= _milestoneCount) return;
    final oz = _milestoneOz(index);
    addDrinkEntry(
      DrinkEntry(
        id: now.microsecondsSinceEpoch.toString(),
        name: 'Water',
        icon: 'water_drop',
        oz: oz,
        hydration: oz,
        time: now,
        source: ms.milestoneSource,
      ),
    );
  }

  /// Removes today's most recent milestone entry; exact logs are untouched.
  void undoLastMilestone({DateTime? now}) {
    final today = _entriesOn(now ?? DateTime.now());
    final milestones =
        today.where((e) => e.source == ms.milestoneSource).toList()
          ..sort((a, b) => a.time.compareTo(b.time));
    if (milestones.isEmpty) return;
    removeEntry(milestones.last.id);
  }

  Iterable<DrinkEntry> _entriesOn(DateTime day) => _entries.where(
    (e) =>
        e.time.year == day.year &&
        e.time.month == day.month &&
        e.time.day == day.day,
  );

  int _milestoneIndexAt(DateTime day) => ms.milestonesReached(
    _entriesOn(day).fold(0.0, (sum, e) => sum + e.hydration),
    milestoneThresholdsOz,
  );

  /// Milestones hit on each of the last 7 days (oldest first, today last),
  /// matching the order of [weeklyHydrationData]. Uses the current goal and
  /// milestone count for every day (past goals aren't stored).
  List<int> weeklyMilestonesHit({DateTime? now}) {
    now ??= DateTime.now();
    return [
      for (var i = 6; i >= 0; i--)
        _milestoneIndexAt(DateTime(now.year, now.month, now.day - i)),
    ];
  }

  /// Average time of day (minutes after midnight) each milestone was hit over
  /// the last 7 days; null for a milestone no day reached.
  List<int?> usualMilestoneMinutes({DateTime? now}) {
    now ??= DateTime.now();
    final sums = List<int>.filled(_milestoneCount, 0);
    final counts = List<int>.filled(_milestoneCount, 0);
    for (var i = 0; i < 7; i++) {
      final day = DateTime(now.year, now.month, now.day - i);
      final hits = ms.milestoneHitTimes(_entriesOn(day), milestoneThresholdsOz);
      for (var j = 0; j < hits.length; j++) {
        sums[j] += hits[j].hour * 60 + hits[j].minute;
        counts[j]++;
      }
    }
    return [
      for (var j = 0; j < _milestoneCount; j++)
        counts[j] == 0 ? null : (sums[j] / counts[j]).round(),
    ];
  }

  // Statistics calculation helpers
  double get totalConsumedToday {
    final today = DateTime.now();
    return _entries
        .where(
          (e) =>
              e.time.year == today.year &&
              e.time.month == today.month &&
              e.time.day == today.day,
        )
        .fold(0.0, (sum, e) => sum + e.hydration);
  }

  /// Consecutive days (today optional) with total intake >= goalOz. Because the
  /// last milestone threshold is exactly goalOz, this is also "every milestone
  /// hit", so one streak definition covers both logging modes.
  int get currentStreak {
    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);
    int streak = 0;
    for (int i = 0; i < 365; i++) {
      final targetDate = todayDate.subtract(Duration(days: i));
      final dayTotal = _entries
          .where(
            (e) =>
                e.time.year == targetDate.year &&
                e.time.month == targetDate.month &&
                e.time.day == targetDate.day,
          )
          .fold(0.0, (sum, e) => sum + e.hydration);

      if (dayTotal >= goalOz) {
        streak++;
      } else {
        if (i == 0) continue;
        break;
      }
    }
    return streak;
  }

  List<double> get weeklyHydrationData {
    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);
    List<double> result = [];
    for (int i = 6; i >= 0; i--) {
      final targetDate = todayDate.subtract(Duration(days: i));
      final dayTotal = _entries
          .where(
            (e) =>
                e.time.year == targetDate.year &&
                e.time.month == targetDate.month &&
                e.time.day == targetDate.day,
          )
          .fold(0.0, (sum, e) => sum + e.hydration);
      result.add(dayTotal);
    }
    return result;
  }

  String get hydrationInsight {
    final today = DateTime.now();
    final todayEntries = _entries
        .where(
          (e) =>
              e.time.year == today.year &&
              e.time.month == today.month &&
              e.time.day == today.day,
        )
        .toList();
    if (todayEntries.isEmpty) {
      return 'Start your day with a fresh glass of water to kickstart hydration!';
    }
    double morningTotal = 0.0;
    double afternoonTotal = 0.0;
    for (var e in todayEntries) {
      if (e.time.hour < 12) {
        morningTotal += e.hydration;
      } else {
        afternoonTotal += e.hydration;
      }
    }
    if (morningTotal > afternoonTotal) {
      return 'Great morning momentum! Keep steady intake through the afternoon wave.';
    } else if (afternoonTotal > morningTotal) {
      return 'Strong afternoon recovery! Try starting with a larger morning glass tomorrow.';
    } else {
      return 'Balanced hydration flow! You ride a steady wave across your day.';
    }
  }
}
