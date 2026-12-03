import 'package:flutter/material.dart';

import 'data/api_client.dart';
import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';

class JobKeepApp extends StatefulWidget {
  const JobKeepApp({super.key});

  @override
  State<JobKeepApp> createState() => _JobKeepAppState();
}

class _JobKeepAppState extends State<JobKeepApp> {
  final ApiClient _api = ApiClient();
  Map<String, dynamic>? _bootstrap;
  bool _loading = true;
  bool _showProfileOnboarding = false;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    try {
      if (await _api.hasToken()) await _loadBootstrap();
    } on ApiException {
      await _api.clearToken();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadBootstrap() async {
    final result = await _api.get('/bootstrap');
    if (mounted) setState(() => _bootstrap = result);
  }

  Future<void> _onAuthenticated(bool newlyRegistered) async {
    final result = await _api.get('/bootstrap');
    if (mounted) {
      setState(() {
        _bootstrap = result;
        _showProfileOnboarding = newlyRegistered;
      });
    }
  }

  Future<void> _logout() async {
    await _api.clearToken();
    if (mounted) setState(() => _bootstrap = null);
  }

  @override
  Widget build(BuildContext context) {
    const blue = Color(0xFF2563EB);
    const violet = Color(0xFF7C3AED);

    return MaterialApp(
      title: 'JobKeep',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: blue,
        ).copyWith(primary: blue, secondary: violet, surface: Colors.white),
        scaffoldBackgroundColor: const Color(0xFFF6F7FB),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF17243A),
          surfaceTintColor: Colors.transparent,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE1E7F0)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE1E7F0)),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFFE7EBF2)),
          ),
        ),
      ),
      home: _loading
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _bootstrap == null
          ? AuthScreen(api: _api, onAuthenticated: _onAuthenticated)
          : HomeShell(
              api: _api,
              bootstrap: _bootstrap!,
              showProfileOnboarding: _showProfileOnboarding,
              onRefresh: _loadBootstrap,
              onLogout: _logout,
            ),
    );
  }
}
