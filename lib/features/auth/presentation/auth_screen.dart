import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../application/auth_notifier.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _signUp = false;
  DateTime? _dob;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: now,
      initialDate: DateTime(now.year - 18, now.month, now.day),
    );
    if (picked != null) setState(() => _dob = picked);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final horizontalPadding = (media.size.width * .055)
        .clamp(16.0, 28.0)
        .toDouble();
    final cardWidth = (media.size.width - horizontalPadding * 2).clamp(
      0.0,
      430.0,
    );
    final verticalPadding = (media.size.height * .035)
        .clamp(20.0, 28.0)
        .toDouble();
    final auth = ref.watch(authNotifierProvider);
    final notifier = ref.read(authNotifierProvider.notifier);
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFFFFF), Color(0xFFF7F1F3)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                verticalPadding,
                horizontalPadding,
                verticalPadding,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints.tightFor(width: cardWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'MINE..',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineLarge
                          ?.copyWith(
                            fontFamily: 'MinePlaywrite',
                            fontWeight: FontWeight.bold,
                            fontSize: 38,
                            color: AppTheme.maroon,
                          ),
                    ),
                    // Container(
                    //   width: 72,
                    //   height: 72,
                    //   alignment: Alignment.center,
                    //   decoration: BoxDecoration(
                    //     gradient: const LinearGradient(
                    //       colors: [AppTheme.maroon, AppTheme.maroonDark],
                    //     ),
                    //     borderRadius: BorderRadius.circular(24),
                    //     boxShadow: [
                    //       BoxShadow(
                    //         color: AppTheme.maroon.withValues(alpha: .22),
                    //         blurRadius: 24,
                    //         offset: const Offset(0, 10),
                    //       ),
                    //     ],
                    //   ),
                    //   child: const Icon(
                    //     Icons.favorite_rounded,
                    //     color: Colors.white,
                    //     size: 34,
                    //   ),
                    // ),
                    SizedBox(height: 45),
                    Text(
                      _signUp ? 'Create your account' : 'Welcome back',
                      textAlign: TextAlign.center,

                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.ink.withValues(alpha: .87),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _signUp
                          ? 'Start your next meaningful connection.'
                          : 'Sign in to continue.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppTheme.ink.withValues(alpha: .58),
                      ),
                    ),
                    const SizedBox(height: 28),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: AppTheme.maroon.withValues(alpha: .08),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.maroon.withValues(alpha: .08),
                            blurRadius: 30,
                            offset: const Offset(0, 14),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            controller: _email,
                            keyboardType: TextInputType.emailAddress,
                            decoration: InputDecoration(
                              labelText: 'Email',
                              prefixIcon: const Icon(Icons.mail_outline),
                              errorText: auth.fieldErrors['email'],
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _password,
                            obscureText: true,
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon: const Icon(Icons.lock_outline),
                              errorText: auth.fieldErrors['password'],
                            ),
                          ),
                          if (_signUp) ...[
                            const SizedBox(height: 14),
                            OutlinedButton.icon(
                              onPressed: _pickDob,
                              icon: const Icon(Icons.calendar_month_outlined),
                              label: Text(
                                _dob == null
                                    ? 'Date of birth'
                                    : '${_dob!.day}/${_dob!.month}/${_dob!.year}',
                              ),
                            ),
                            if (auth.fieldErrors['dob'] != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  auth.fieldErrors['dob']!,
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                          ],
                          if (auth.error != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              auth.error!,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                                fontSize: 13,
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),
                          FilledButton(
                            onPressed: auth.isLoading
                                ? null
                                : () => _signUp
                                      ? notifier.signUp(
                                          email: _email.text,
                                          password: _password.text,
                                          dob: _dob,
                                        )
                                      : notifier.login(
                                          email: _email.text,
                                          password: _password.text,
                                        ),
                            child: auth.isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(_signUp ? 'Create account' : 'Log in'),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: auth.isLoading
                                ? null
                                : () => setState(() {
                                    _signUp = !_signUp;
                                  }),
                            child: Text(
                              _signUp
                                  ? 'Already have an account? Log in'
                                  : 'New here? Create an account',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
