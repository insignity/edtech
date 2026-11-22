import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:edtech/core/router/app_router.dart';
import 'package:edtech/core/theme/app_themes.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../shared/extensions/extensions.dart';
import 'bloc/auth_bloc.dart';

/// Shown after sign-up, and when sign-in is refused because the address was
/// never confirmed. The link in the email opens in the browser, so the learner
/// leaves the app and has to be told to come back and sign in.
@RoutePage()
class VerifyEmailPage extends StatefulWidget {
  final String email;

  /// True when the learner tried to sign in, rather than just signed up.
  final bool fromLogin;

  const VerifyEmailPage({
    super.key,
    required this.email,
    this.fromLogin = false,
  });

  /// Long enough that nobody hammers the backend's resend limit.
  static const Duration resendCooldown = Duration(seconds: 60);

  @override
  State<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends State<VerifyEmailPage> {
  Timer? _timer;
  int _secondsLeft = 0;
  bool _resending = false;

  @override
  void initState() {
    super.initState();
    // After sign-up the email has only just gone out; from a refused sign-in
    // nothing was sent, so resending is allowed straight away.
    if (!widget.fromLogin) _startCooldown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _secondsLeft = VerifyEmailPage.resendCooldown.inSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) timer.cancel();
    });
  }

  void _resend() {
    setState(() => _resending = true);
    context.read<AuthBloc>().add(ResendVerificationEmail(email: widget.email));
  }

  Future<void> _openMailApp() async {
    // iOS has a scheme that opens the Mail inbox itself; `mailto:` would open
    // a blank draft. Elsewhere `mailto:` is the only portable option.
    final uri = defaultTargetPlatform == TargetPlatform.iOS
        ? Uri.parse('message://')
        : Uri.parse('mailto:');
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      // No mail app to open — the rest of the screen still tells them what to do.
    }
  }

  void _snack(String text, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canResend = !_resending && _secondsLeft <= 0;

    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        // Only react to the answer to our own resend request.
        if (!_resending) return;
        if (state is AuthVerificationEmailSent) {
          setState(() => _resending = false);
          _startCooldown();
          _snack(
            'Email sent. Check your inbox — and the spam folder.',
            AppColors.success,
          );
        } else if (state is AuthError) {
          setState(() => _resending = false);
          _snack(state.message, AppColors.error);
        }
      },
      child: Scaffold(
        backgroundColor: context.palette.background,
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  children: [
                    const SizedBox(height: 56),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: context.palette.primaryLight,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Icon(
                          Icons.mark_email_unread_outlined,
                          color: context.palette.primary,
                          size: 40,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Check your email',
                      style: context.text.headlineMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.fromLogin
                          ? "Your email isn't confirmed yet. We sent a "
                                'confirmation link to'
                          : 'We sent a confirmation link to',
                      style: context.text.bodyMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.email,
                      style: context.text.titleMedium,
                      key: const Key('verify_email_address'),
                    ),
                    const SizedBox(height: 28),
                    const _Step(
                      number: 1,
                      text: 'Open the email from LingLoop and tap the link.',
                    ),
                    const _Step(
                      number: 2,
                      text: 'It opens in your browser and confirms your address.',
                    ),
                    const _Step(
                      number: 3,
                      text: 'Come back to this app and sign in.',
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'The link works for 24 hours.',
                      style: context.text.bodySmall,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ElevatedButton(
                      onPressed: () => context.router.replaceAll([
                        LoginRoute(email: widget.email),
                      ]),
                      child: const Text("I'VE CONFIRMED — SIGN IN"),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton.icon(
                            onPressed: _openMailApp,
                            icon: const Icon(Icons.mail_outline, size: 18),
                            label: const Text('Open mail app'),
                          ),
                        ),
                        Expanded(
                          child: TextButton(
                            onPressed: canResend ? _resend : null,
                            child: _resending
                                ? const SizedBox(
                                    height: 16,
                                    width: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    _secondsLeft > 0
                                        ? 'Resend in ${_secondsLeft}s'
                                        : 'Resend email',
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final int number;
  final String text;

  const _Step({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: context.palette.primaryLight,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: TextStyle(
                color: context.palette.primary,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(text, style: context.text.bodyMedium),
            ),
          ),
        ],
      ),
    );
  }
}
