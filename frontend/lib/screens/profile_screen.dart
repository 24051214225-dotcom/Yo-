import 'package:flutter/material.dart';

import '../models/user_model.dart';
import '../utils/app_strings.dart';
import '../services/api_exception.dart';
import '../services/user_service.dart';
import '../widgets/faq_accordion.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    required this.user,
    required this.onLogout,
    required this.onUserUpdated,
    required this.themeMode,
    required this.onToggleTheme,
    super.key,
  });

  final UserModel user;
  final Future<void> Function() onLogout;
  final Future<void> Function(UserModel) onUserUpdated;
  final ThemeMode themeMode;
  final VoidCallback onToggleTheme;

  Future<void> _editProfile(BuildContext context) async {
    final nameController = TextEditingController(text: user.name);
    final phoneController = TextEditingController(text: user.phone);
    final formKey = GlobalKey<FormState>();
    var saving = false;
    String? error;

    final updatedUser = await showDialog<UserModel>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr(context, 'Edit Profil', 'Edit profile')),
          content: SizedBox(
            width: 420,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: tr(context, 'Nama Lengkap', 'Full name'),
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? tr(
                              context,
                              'Nama lengkap wajib diisi.',
                              'Full name is required.',
                            )
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: tr(
                          context,
                          'Nomor WhatsApp / HP',
                          'WhatsApp / phone number',
                        ),
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? tr(
                              context,
                              'Nomor WhatsApp / HP wajib diisi.',
                              'Phone number is required.',
                            )
                          : value.trim().length > 20
                          ? tr(
                              context,
                              'Maksimal 20 karakter.',
                              'Maximum 20 characters.',
                            )
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: user.email,
                      readOnly: true,
                      decoration: InputDecoration(
                        labelText: tr(context, 'Email', 'Email'),
                        prefixIcon: Icon(Icons.email_outlined),
                        suffixIcon: Icon(Icons.lock_outline_rounded),
                      ),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: Text(tr(context, 'Batal', 'Cancel')),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      setDialogState(() {
                        saving = true;
                        error = null;
                      });
                      try {
                        final updated = await UserService().updateProfile(
                          userId: user.id,
                          name: nameController.text.trim(),
                          phone: phoneController.text.trim(),
                        );
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext, updated);
                        }
                      } on ApiException catch (exception) {
                        if (dialogContext.mounted) {
                          setDialogState(() => error = exception.message);
                        }
                      } on FormatException catch (exception) {
                        if (dialogContext.mounted) {
                          setDialogState(() => error = exception.message);
                        }
                      } finally {
                        if (dialogContext.mounted) {
                          setDialogState(() => saving = false);
                        }
                      }
                    },
              child: saving
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(tr(context, 'Simpan Perubahan', 'Save changes')),
            ),
          ],
        ),
      ),
    );
    nameController.dispose();
    phoneController.dispose();

    if (updatedUser == null || !context.mounted) return;
    await onUserUpdated(updatedUser);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(context, 'Profil berhasil diperbarui', 'Profile updated'),
          ),
        ),
      );
    }
  }

  Future<void> _changePassword(BuildContext context) async {
    final oldPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmationController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    var saving = false;
    var showOldPassword = false;
    var showNewPassword = false;
    var showConfirmation = false;
    String? error;

    final changed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr(context, 'Ganti Password', 'Change password')),
          content: SizedBox(
            width: 420,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _PasswordInput(
                      controller: oldPasswordController,
                      label: tr(context, 'Password Lama', 'Current password'),
                      obscureText: !showOldPassword,
                      onToggleVisibility: () => setDialogState(
                        () => showOldPassword = !showOldPassword,
                      ),
                      validator: (value) => value == null || value.isEmpty
                          ? tr(
                              context,
                              'Password lama wajib diisi.',
                              'Current password is required.',
                            )
                          : null,
                    ),
                    const SizedBox(height: 12),
                    _PasswordInput(
                      controller: newPasswordController,
                      label: tr(context, 'Password Baru', 'New password'),
                      obscureText: !showNewPassword,
                      onToggleVisibility: () => setDialogState(
                        () => showNewPassword = !showNewPassword,
                      ),
                      validator: (value) => value == null || value.length < 6
                          ? tr(
                              context,
                              'Password baru minimal 6 karakter.',
                              'New password must be at least 6 characters.',
                            )
                          : null,
                    ),
                    const SizedBox(height: 12),
                    _PasswordInput(
                      controller: confirmationController,
                      label: tr(
                        context,
                        'Konfirmasi Password Baru',
                        'Confirm new password',
                      ),
                      obscureText: !showConfirmation,
                      onToggleVisibility: () => setDialogState(
                        () => showConfirmation = !showConfirmation,
                      ),
                      validator: (value) => value != newPasswordController.text
                          ? tr(
                              context,
                              'Konfirmasi password tidak cocok.',
                              'Passwords do not match.',
                            )
                          : null,
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: Text(tr(context, 'Batal', 'Cancel')),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      setDialogState(() {
                        saving = true;
                        error = null;
                      });
                      try {
                        await UserService().changePassword(
                          userId: user.id,
                          oldPassword: oldPasswordController.text,
                          newPassword: newPasswordController.text,
                        );
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext, true);
                        }
                      } on ApiException catch (exception) {
                        if (dialogContext.mounted) {
                          setDialogState(() => error = exception.message);
                        }
                      } on FormatException catch (exception) {
                        if (dialogContext.mounted) {
                          setDialogState(() => error = exception.message);
                        }
                      } finally {
                        if (dialogContext.mounted) {
                          setDialogState(() => saving = false);
                        }
                      }
                    },
              child: saving
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(tr(context, 'Ubah Password', 'Update password')),
            ),
          ],
        ),
      ),
    );
    oldPasswordController.dispose();
    newPasswordController.dispose();
    confirmationController.dispose();

    if (changed == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(context, 'Password berhasil diubah', 'Password updated'),
          ),
        ),
      );
    }
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr(context, 'Keluar dari akun?', 'Log out?')),
        content: Text(
          tr(
            context,
            'Kamu perlu masuk kembali untuk melihat booking.',
            'You will need to sign in again to view your bookings.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr(context, 'Batal', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr(context, 'Keluar', 'Log out')),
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
        title: Text(
          tr(context, 'Profil', 'Profile'),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: themeMode == ThemeMode.dark
                ? tr(context, 'Aktifkan tema terang', 'Switch to light mode')
                : tr(context, 'Aktifkan tema gelap', 'Switch to dark mode'),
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
                ListTile(
                  leading: Icon(
                    Icons.edit_outlined,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  title: Text(tr(context, 'Edit Profil', 'Edit profile')),
                  subtitle: Text(
                    tr(
                      context,
                      'Ubah nama dan nomor WhatsApp / HP',
                      'Update your name and phone number',
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _editProfile(context),
                ),
                const Divider(height: 1, indent: 18, endIndent: 18),
                ListTile(
                  leading: Icon(
                    Icons.lock_reset_rounded,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  title: Text(tr(context, 'Ganti Password', 'Change password')),
                  subtitle: Text(
                    tr(
                      context,
                      'Perbarui password akun',
                      'Update your account password',
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _changePassword(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                _ProfileRow(
                  icon: Icons.sports_tennis_rounded,
                  label: tr(context, 'Olahraga tersedia', 'Available sports'),
                  value: 'Futsal, Padel, Mini Soccer',
                ),
                const Divider(height: 1, indent: 18, endIndent: 18),
                _ProfileRow(
                  icon: Icons.verified_user_outlined,
                  label: tr(context, 'Akun', 'Account'),
                  value: tr(context, 'Aktif', 'Active'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const FaqAccordion(),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => _confirmLogout(context),
            icon: const Icon(Icons.logout_rounded),
            label: Text(tr(context, 'Keluar dari akun', 'Log out')),
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
              side: BorderSide(
                color: Theme.of(context).colorScheme.error
                    .withValues(alpha: 0.45),
              ),
              minimumSize: const Size.fromHeight(52),
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: Text(
              tr(
                context,
                'AYO SEWA • Main lebih mudah',
                'AYO SEWA • Play with ease',
              ),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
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

class _PasswordInput extends StatelessWidget {
  const _PasswordInput({
    required this.controller,
    required this.label,
    required this.obscureText,
    required this.onToggleVisibility,
    required this.validator,
  });

  final TextEditingController controller;
  final String label;
  final bool obscureText;
  final VoidCallback onToggleVisibility;
  final String? Function(String?) validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      validator: validator,
      autofillHints: const [AutofillHints.password],
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.lock_outline_rounded),
        suffixIcon: IconButton(
          tooltip: obscureText
              ? tr(context, 'Tampilkan password', 'Show password')
              : tr(context, 'Sembunyikan password', 'Hide password'),
          onPressed: onToggleVisibility,
          icon: Icon(
            obscureText
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
          ),
        ),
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
