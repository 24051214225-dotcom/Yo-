import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'config/app_theme.dart';
import 'config/theme_provider.dart';
import 'models/user_model.dart';
import 'providers/language_provider.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/my_bookings_screen.dart';
import 'screens/profile_screen.dart';
import 'services/auth_service.dart';
import 'utils/app_strings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Future.wait([
    initializeDateFormatting('id_ID'),
    initializeDateFormatting('en_US'),
  ]);
  runApp(const AyoSewaApp());
}

class AyoSewaApp extends StatefulWidget {
  const AyoSewaApp({super.key});

  @override
  State<AyoSewaApp> createState() => _AyoSewaAppState();
}

class _AyoSewaAppState extends State<AyoSewaApp> {
  final _authService = AuthService();
  final _themeProvider = ThemeProvider();
  final _languageProvider = LanguageProvider();
  AuthSession? _session;
  ThemeMode _themeMode = ThemeMode.light;
  bool _restoring = true;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final session = await _authService.restoreSession();
    final themeMode = await _themeProvider.load();
    await _languageProvider.load();
    if (!mounted) return;
    setState(() {
      _session = session;
      _themeMode = themeMode;
      _restoring = false;
    });
  }

  void _onAuthenticated(AuthSession session) {
    setState(() => _session = session);
  }

  Future<void> _onProfileUpdated(UserModel user) async {
    final session = _session;
    if (session == null) return;
    final updatedSession = AuthSession(token: session.token, user: user);
    await _authService.persistSession(updatedSession);
    if (mounted) setState(() => _session = updatedSession);
  }

  Future<void> _logout() async {
    await _authService.logout();
    if (mounted) setState(() => _session = null);
  }

  Future<void> _toggleTheme() async {
    final nextMode = _themeMode == ThemeMode.dark
        ? ThemeMode.light
        : ThemeMode.dark;
    setState(() => _themeMode = nextMode);
    await _themeProvider.save(nextMode);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _languageProvider,
      builder: (context, _) => LanguageScope(
        notifier: _languageProvider,
        child: MaterialApp(
          title: 'AYO Sewa Lapangan',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: _themeMode,
          locale: _languageProvider.locale,
          supportedLocales: const [Locale('id'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: _restoring
              ? const _StartupScreen()
              : _session == null
              ? LoginScreen(
                  onAuthenticated: _onAuthenticated,
                  onToggleTheme: _toggleTheme,
                )
              : MainNavigation(
                  session: _session!,
                  onLogout: _logout,
                  onProfileUpdated: _onProfileUpdated,
                  themeMode: _themeMode,
                  onToggleTheme: _toggleTheme,
                ),
        ),
      ),
    );
  }
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({
    required this.session,
    required this.onLogout,
    required this.onProfileUpdated,
    required this.themeMode,
    required this.onToggleTheme,
    super.key,
  });

  final AuthSession session;
  final Future<void> Function() onLogout;
  final Future<void> Function(UserModel) onProfileUpdated;
  final ThemeMode themeMode;
  final VoidCallback onToggleTheme;

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;
  int _refreshKey = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(
        key: ValueKey('home-$_refreshKey'),
        onBookingCreated: () => setState(() => _refreshKey++),
        onPaymentCompleted: () => setState(() => _selectedIndex = 1),
        themeMode: widget.themeMode,
        onToggleTheme: widget.onToggleTheme,
      ),
      MyBookingsScreen(key: ValueKey('bookings-$_refreshKey')),
      ProfileScreen(
        user: widget.session.user,
        onLogout: widget.onLogout,
        onUserUpdated: widget.onProfileUpdated,
        themeMode: widget.themeMode,
        onToggleTheme: widget.onToggleTheme,
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.sports_soccer_outlined),
            selectedIcon: const Icon(Icons.sports_soccer_rounded),
            label: tr(context, 'Lapangan', 'Fields'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.event_note_outlined),
            selectedIcon: const Icon(Icons.event_note_rounded),
            label: tr(context, 'Booking', 'Bookings'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline_rounded),
            selectedIcon: const Icon(Icons.person_rounded),
            label: tr(context, 'Profil', 'Profile'),
          ),
        ],
      ),
    );
  }
}

class _StartupScreen extends StatelessWidget {
  const _StartupScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
