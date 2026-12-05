import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'config/app_theme.dart';
import 'config/theme_provider.dart';
import 'models/user_model.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/my_bookings_screen.dart';
import 'services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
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

  Future<void> _logout() async {
    await _authService.logout();
    if (mounted) setState(() => _session = null);
  }

  Future<void> _toggleTheme() async {
    final nextMode =
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    setState(() => _themeMode = nextMode);
    await _themeProvider.save(nextMode);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AYO Sewa Lapangan',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _themeMode,
      home: _restoring
          ? const _StartupScreen()
          : _session == null
          ? LoginScreen(onAuthenticated: _onAuthenticated)
          : MainNavigation(
              session: _session!,
              onLogout: _logout,
              themeMode: _themeMode,
              onToggleTheme: _toggleTheme,
            ),
    );
  }
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({
    required this.session,
    required this.onLogout,
    required this.themeMode,
    required this.onToggleTheme,
    super.key,
  });

  final AuthSession session;
  final Future<void> Function() onLogout;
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
      _ProfileScreen(
        user: widget.session.user,
        onLogout: widget.onLogout,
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
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.sports_soccer_outlined),
            selectedIcon: Icon(Icons.sports_soccer_rounded),
            label: 'Lapangan',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_note_outlined),
            selectedIcon: Icon(Icons.event_note_rounded),
            label: 'Booking',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

class _ProfileScreen extends StatelessWidget {
  const _ProfileScreen({
    required this.user,
    required this.onLogout,
    required this.themeMode,
    required this.onToggleTheme,
  });

  final UserModel user;
  final Future<void> Function() onLogout;
  final ThemeMode themeMode;
  final VoidCallback onToggleTheme;

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Kamu perlu masuk kembali untuk melihat booking.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed == true) await onLogout();
  }

  @override
  Widget build(BuildContext context) {
    final initials = user.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Profil',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: themeMode == ThemeMode.dark
                ? 'Aktifkan tema terang'
                : 'Aktifkan tema gelap',
            onPressed: onToggleTheme,
            icon: Icon(
              themeMode == ThemeMode.dark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 38,
                    backgroundColor: Theme.of(context)
                        .colorScheme
                        .primaryContainer,
                    child: Text(
                      initials.isEmpty ? 'A' : initials,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    user.name,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user.email,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (user.phone.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      user.phone,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                _ProfileRow(
                  icon: Icons.sports_tennis_rounded,
                  label: 'Olahraga tersedia',
                  value: 'Futsal, Padel, Minisoccer',
                ),
                const Divider(height: 1, indent: 18, endIndent: 18),
                _ProfileRow(
                  icon: Icons.verified_user_outlined,
                  label: 'Akun',
                  value: 'Aktif',
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => _confirmLogout(context),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Keluar dari akun'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
              side: BorderSide(
                color: Theme.of(context).colorScheme.error.withValues(
                  alpha: 0.45,
                ),
              ),
              minimumSize: const Size.fromHeight(52),
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: Text(
              'AYO SEWA • Main lebih mudah',
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    letterSpacing: 0.5,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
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
