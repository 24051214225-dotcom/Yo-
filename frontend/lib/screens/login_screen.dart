import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../models/user_model.dart';
import '../services/api_exception.dart';
import '../services/auth_service.dart';
import '../utils/app_strings.dart';
import '../widgets/language_toggle_button.dart';
import 'register_screen.dart';

const _loginBackground = Color(0xFFFFF8F8);
const _loginInk = Color(0xFF1F1A1A);
const _loginFieldSurface = Color(0xFFFFF0F0);
const _loginFieldAccent = Color(0xFFE57373);

class LoginScreen extends StatefulWidget {
  const LoginScreen({required this.onAuthenticated, super.key});

  final ValueChanged<AuthSession> onAuthenticated;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authService = AuthService();
  bool _loading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final session = await _authService.login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      if (mounted) widget.onAuthenticated(session);
    } on ApiException catch (error) {
      _showError(error.message);
    } on FormatException catch (error) {
      _showError(error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  void _fillDemoAccount() {
    setState(() {
      _emailController.text = 'test@ayo-booking.local';
      _passwordController.text = 'AyoDemo#2026';
    });
  }

  Future<void> _openRegister() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RegisterScreen(onAuthenticated: widget.onAuthenticated),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _loginBackground,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned(
                top: -100,
                right: -85,
                child: Container(
                  width: 250,
                  height: 250,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFCDD2).withValues(alpha: 0.65),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Positioned(
                left: -110,
                bottom: -105,
                child: Container(
                  width: 285,
                  height: 285,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE0B2).withValues(alpha: 0.5),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Positioned(top: 2, right: 6, child: const LanguageToggleButton()),
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 58, 24, 24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _SportLoginIllustration(),
                        const SizedBox(height: 12),
                        Text(
                          'AYO[BOOKING]',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppTheme.deepRed.withValues(alpha: 0.82),
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 3.2,
                          ),
                        ),
                        const SizedBox(height: 17),
                        Text(
                          tr(
                            context,
                            'Main seru, jadwal pasti.',
                            'Great games, plans made easy.',
                          ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: _loginInk,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.7,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          tr(
                            context,
                            'Masuk untuk cari dan booking lapangan futsal, mini soccer, hingga padel favoritmu.',
                            'Sign in to find and book your favorite futsal, mini soccer, or padel court.',
                          ),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _loginInk.withValues(alpha: 0.68),
                            fontSize: 14,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 23),
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(30),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.deepRed.withValues(alpha: 0.07),
                                blurRadius: 34,
                                offset: const Offset(0, 16),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(24),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  tr(context, 'Selamat datang', 'Welcome'),
                                  style: const TextStyle(
                                    color: _loginInk,
                                    fontSize: 21,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  tr(
                                    context,
                                    'Masukkan email dan kata sandi akun Anda.',
                                    'Enter your account email and password.',
                                  ),
                                  style: TextStyle(
                                    color: _loginInk.withValues(alpha: 0.62),
                                    fontSize: 13,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 22),
                                TextFormField(
                                  controller: _emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  autofillHints: const [AutofillHints.email],
                                  decoration: _inputDecoration(
                                    context,
                                    label: tr(context, 'Email', 'Email'),
                                    icon: Icons.alternate_email_rounded,
                                  ),
                                  validator: (value) =>
                                      value == null || !value.contains('@')
                                      ? tr(
                                          context,
                                          'Masukkan email yang valid.',
                                          'Enter a valid email.',
                                        )
                                      : null,
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  controller: _passwordController,
                                  obscureText: _obscurePassword,
                                  autofillHints: const [AutofillHints.password],
                                  decoration:
                                      _inputDecoration(
                                        context,
                                        label: tr(
                                          context,
                                          'Password',
                                          'Password',
                                        ),
                                        icon: Icons.lock_outline_rounded,
                                      ).copyWith(
                                        suffixIcon: IconButton(
                                          tooltip: _obscurePassword
                                              ? tr(
                                                  context,
                                                  'Tampilkan password',
                                                  'Show password',
                                                )
                                              : tr(
                                                  context,
                                                  'Sembunyikan password',
                                                  'Hide password',
                                                ),
                                          onPressed: () => setState(
                                            () => _obscurePassword =
                                                !_obscurePassword,
                                          ),
                                          icon: Icon(
                                            _obscurePassword
                                                ? Icons.visibility_outlined
                                                : Icons.visibility_off_outlined,
                                            color: _loginInk.withValues(
                                              alpha: 0.55,
                                            ),
                                          ),
                                        ),
                                      ),
                                  validator: (value) =>
                                      value == null || value.isEmpty
                                      ? tr(
                                          context,
                                          'Password wajib diisi.',
                                          'Password is required.',
                                        )
                                      : null,
                                  onFieldSubmitted: (_) => _login(),
                                ),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton.icon(
                                    onPressed: _fillDemoAccount,
                                    icon: const Icon(
                                      Icons.bolt_rounded,
                                      size: 17,
                                    ),
                                    label: Text(
                                      tr(
                                        context,
                                        'Isi akun demo',
                                        'Use demo account',
                                      ),
                                    ),
                                    style: TextButton.styleFrom(
                                      foregroundColor: _loginInk.withValues(
                                        alpha: 0.7,
                                      ),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 7),
                                SizedBox(
                                  height: 52,
                                  child: FilledButton(
                                    onPressed: _loading ? null : _login,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppTheme.sportRed,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(18),
                                      ),
                                    ),
                                    child: _loading
                                        ? const SizedBox(
                                            width: 21,
                                            height: 21,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                tr(context, 'Masuk', 'Sign in'),
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              const SizedBox(width: 9),
                                              const Icon(
                                                Icons.arrow_forward_rounded,
                                                size: 19,
                                              ),
                                            ],
                                          ),
                                  ),
                                ),
                                const SizedBox(height: 15),
                                Wrap(
                                  alignment: WrapAlignment.center,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      tr(
                                        context,
                                        'Belum punya akun?',
                                        'Don’t have an account?',
                                      ),
                                      style: TextStyle(
                                        color: _loginInk.withValues(
                                          alpha: 0.72,
                                        ),
                                        fontSize: 13,
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: _openRegister,
                                      style: TextButton.styleFrom(
                                        foregroundColor: AppTheme.sportRed,
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      child: Text(
                                        tr(
                                          context,
                                          'Buat akun',
                                          'Create account',
                                        ),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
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
                        Text(
                          tr(
                            context,
                            'Ayo[Booking] · sewa lapangan jadi lebih mudah',
                            'Ayo[Booking] · booking a field made easy',
                          ),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _loginInk.withValues(alpha: 0.55),
                            fontSize: 11,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

InputDecoration _inputDecoration(
  BuildContext context, {
  required String label,
  required IconData icon,
}) {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(18),
    borderSide: const BorderSide(color: Color(0xFFF1DADA)),
  );
  return InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, color: AppTheme.deepRed.withValues(alpha: 0.72)),
    filled: true,
    fillColor: Colors.white,
    border: border,
    enabledBorder: border,
    focusedBorder: border.copyWith(
      borderSide: const BorderSide(color: AppTheme.sportRed, width: 1.5),
    ),
    errorBorder: border.copyWith(
      borderSide: BorderSide(color: Theme.of(context).colorScheme.error),
    ),
    focusedErrorBorder: border.copyWith(
      borderSide: BorderSide(
        color: Theme.of(context).colorScheme.error,
        width: 1.4,
      ),
    ),
  );
}

class _SportLoginIllustration extends StatelessWidget {
  const _SportLoginIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 154,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Positioned(
            left: 18,
            right: 18,
            bottom: 0,
            height: 91,
            child: CustomPaint(
              painter: _MiniFieldPainter(),
              child: const SizedBox.expand(),
            ),
          ),
          Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              color: AppTheme.sportRed,
              borderRadius: BorderRadius.circular(27),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.deepRed.withValues(alpha: 0.14),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(
              Icons.sports_soccer_rounded,
              color: Colors.white,
              size: 48,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniFieldPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final fieldRect = Rect.fromLTWH(3, 5, size.width - 6, size.height - 10);
    final fieldPaint = Paint()..color = _loginFieldSurface;
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.96)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final centerPaint = Paint()
      ..color = _loginFieldAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;

    canvas.drawRRect(
      RRect.fromRectAndRadius(fieldRect, const Radius.circular(22)),
      fieldPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(fieldRect.deflate(12), const Radius.circular(14)),
      linePaint,
    );
    canvas.drawLine(
      Offset(size.width / 2, fieldRect.top + 12),
      Offset(size.width / 2, fieldRect.bottom - 12),
      centerPaint,
    );
    canvas.drawCircle(Offset(size.width / 2, size.height / 2), 14, centerPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
