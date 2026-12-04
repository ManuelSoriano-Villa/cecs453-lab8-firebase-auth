import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/auth_repository.dart';
import '../widgets/auth_widgets.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  String _fmt(DateTime? t) {
    if (t == null) return '-';
    final l = t.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${l.year}-${two(l.month)}-${two(l.day)} '
        '${two(l.hour)}:${two(l.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final authRepo = context.watch<AuthRepository>();
    final user = authRepo.user;
    final name = user?.displayName;
    final email = user?.email ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        actions: [
          IconButton(
            tooltip: 'Log off',
            icon: const Icon(Icons.logout),
            onPressed: () => authRepo.signOut(),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            CircleAvatar(
              radius: 40,
              backgroundImage:
                  user?.photoURL != null ? NetworkImage(user!.photoURL!) : null,
              child: user?.photoURL == null
                  ? Text(
                      email.isNotEmpty ? email[0].toUpperCase() : '?',
                      style: const TextStyle(fontSize: 32),
                    )
                  : null,
            ),
            const SizedBox(height: 16),
            Text(
              'Welcome, ${name?.isNotEmpty == true ? name : email}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 24),
            Card(
              child: Column(children: [
                ListTile(
                    leading: const Icon(Icons.email),
                    title: const Text('Email'),
                    subtitle: Text(email)),
                ListTile(
                    leading: const Icon(Icons.verified_user),
                    title: const Text('Signed in with'),
                    subtitle: Text(authRepo.providerName)),
                ListTile(
                    leading: const Icon(Icons.badge),
                    title: const Text('User ID'),
                    subtitle: Text(user?.uid ?? '')),
                ListTile(
                    leading: const Icon(Icons.schedule),
                    title: const Text('Last sign-in'),
                    subtitle: Text(_fmt(user?.metadata.lastSignInTime))),
              ]),
            ),
            const SizedBox(height: 16),
            Card(
              color: Theme.of(context).colorScheme.secondaryContainer,
              child: const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Global login: this session is stored by Firebase. Close '
                  'and reopen the app and you stay logged in. If the '
                  'password is changed or reset, the old session is '
                  'rejected on the next launch and you must log in again.',
                ),
              ),
            ),
            const SizedBox(height: 24),
            if (authRepo.isEmailUser)
              OutlinedButton.icon(
                icon: const Icon(Icons.password),
                label: const Text('Change Password'),
                onPressed: () => showDialog(
                  context: context,
                  builder: (_) => const _ChangePasswordDialog(),
                ),
              ),
            const SizedBox(height: 12),
            FilledButton.icon(
              icon: const Icon(Icons.logout),
              label: const Text('Log off'),
              onPressed: () => authRepo.signOut(),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog();

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _error = null);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<AuthRepository>().changePassword(_current.text, _new.text);
      if (!mounted) return;
      Navigator.pop(context);
      messenger.showSnackBar(const SnackBar(
          content: Text('Password changed. Use the new password next time.')));
    } catch (e) {
      if (mounted) setState(() => _error = authErrorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final loading = context.watch<AuthRepository>().isLoading;
    return AlertDialog(
      title: const Text('Change Password'),
      content: Form(
        key: _formKey,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextFormField(
            controller: _current,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Current password'),
            validator: (v) =>
                (v == null || v.isEmpty) ? 'Enter current password' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _new,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'New password'),
            validator: validatePassword,
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
        ]),
      ),
      actions: [
        TextButton(
            onPressed: loading ? null : () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(
          onPressed: loading ? null : _submit,
          child: loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Update'),
        ),
      ],
    );
  }
}
