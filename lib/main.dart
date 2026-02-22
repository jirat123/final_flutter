import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'helpers/database_helper.dart';
import 'helpers/firebase_helper.dart';
import 'helpers/tflite_helper.dart';
import 'providers/app_state.dart';
import 'widgets/loading_overlay.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  final state = AppState();

  var db = DatabaseHelper();
  await db.database;
  state.setDatabaseReady(true);
  state.addActivity('Database (SQLite) initialized');

  var tfl = TfliteHelper();
  await tfl.loadModel();
  state.addActivity('AI Model loaded');

  try {
    var conn = await Connectivity().checkConnectivity();
    if (!conn.contains(ConnectivityResult.none)) {
      FirebaseHelper().syncAllUnsynced();
    }
  } catch (_) {}

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  StreamSubscription? _connSub;

  @override
  void initState() {
    super.initState();
    _initConnectivity();
  }

  Future<void> _initConnectivity() async {
    final conn = Connectivity();
    try {
      var result = await conn.checkConnectivity();
      AppState().setOnline(!result.contains(ConnectivityResult.none));
    } catch (_) {}
    _connSub = conn.onConnectivityChanged.listen((results) {
      final isOnline = !results.contains(ConnectivityResult.none);
      AppState().setOnline(isOnline);
      if (isOnline) {
        FirebaseHelper().syncAllUnsynced();
      }
    });
  }

  @override
  void dispose() {
    _connSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext ctx) {
    return MaterialApp(
      title: 'Election Watch',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.indigo, useMaterial3: true),
      builder: (ctx, child) {
        return Stack(
          children: [
            child ?? const SizedBox(),
            const LoadingOverlay(),
          ],
        );
      },
      home: const HomeScreen(),
    );
  }
}
