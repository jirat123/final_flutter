import 'package:flutter/foundation.dart';

class ActivityEntry {
  final String action;
  final DateTime time;
  ActivityEntry({required this.action, required this.time});
}

class AppState extends ChangeNotifier {
  static final AppState _inst = AppState._();
  factory AppState() => _inst;
  AppState._();

  bool isDatabaseReady = false;
  bool isSyncing = false;
  bool isSynced = false;
  bool isAiLoaded = false;
  bool isAiProcessing = false;
  bool isOnline = true;
  DateTime? lastSyncTime;
  bool isGlobalLoading = false;
  String globalLoadingText = '';
  final List<ActivityEntry> activityLog = [];

  void setDatabaseReady(bool v) {
    isDatabaseReady = v;
    notifyListeners();
  }

  void setSyncing() {
    isSyncing = true;
    isSynced = false;
    notifyListeners();
  }

  void setSynced() {
    isSyncing = false;
    isSynced = true;
    lastSyncTime = DateTime.now();
    notifyListeners();
  }

  void setSyncError() {
    isSyncing = false;
    isSynced = false;
    notifyListeners();
  }

  void setAiLoaded(bool v) {
    isAiLoaded = v;
    notifyListeners();
  }

  void setAiProcessing(bool v) {
    isAiProcessing = v;
    notifyListeners();
  }

  void setOnline(bool v) {
    if (isOnline == v) return;
    isOnline = v;
    if (!v) {
      isSyncing = false;
      isSynced = false;
    }
    notifyListeners();
  }

  void setGlobalLoading(bool v, [String text = '']) {
    isGlobalLoading = v;
    globalLoadingText = text;
    notifyListeners();
  }

  void addActivity(String action) {
    activityLog.insert(0, ActivityEntry(action: action, time: DateTime.now()));
    if (activityLog.length > 50) activityLog.removeLast();
    notifyListeners();
  }
}
