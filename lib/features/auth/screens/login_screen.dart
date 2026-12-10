import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_links.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/services/auth_repository.dart';
import '../../../core/theme/house_text.dart';
import '../../../core/theme/house_tokens.dart';
import '../../../core/widgets/house_logo.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/undo_toast.dart';

enum _Method { apple, google, email }

/// Sign in: Apple and Google up front, email one tap away.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _useEmail = false;
  bool _isLogin = true;
  _Method? _busy;

  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  )..forward();
  late final Animation<double> _fade = CurvedAnimation(
    parent: _entrance,
    curve: const Interval(0.2, 1, curve: Motion.curve),
  );
  late final Animation<Offset> _rise = Tween(
    begin: const Offset(0, 0.12),
    end: Offset.zero,
  ).animate(_fade);

  bool get _showApple => !kIsWeb && Platform.isIOS;

  @override
  void dispose() {
    _entrance.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _say(String message) {
    if (mounted) showUndoToast(context, message);
  }

  Future<void> _run(_Method method, Future<void> Function() action) async {
    if (_busy != null) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = method);
    try {
      await action();
    } catch (e) {
      _say(friendlyAuthError(e));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final password = _password.text;
    if (email.isEmpty || password.isEmpty) {
      _say('Enter your email and password.');
      return;
    }
    final repo = ref.read(authRepositoryProvider);
    await _run(_Method.email, () async {
      if (_isLogin) {
        await repo.signInWithEmailAndPassword(email, password);
      } else {
        await repo.createUserWithEmailAndPassword(email, password);
      }
    });
  }

  Future<void> _forgotPassword() async {
    final email = _email.text.trim();
    if (email.isEmpty) {
      _say('Type your email above, then tap Forgot password.');
      return;
    }
    await _run(_Method.email, () async {
      await ref.read(authRepositoryProvider).sendPasswordResetEmail(email);
      _say('Password reset email sent to $email');
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: c.hero,
        body: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Column(
                children: [
                  Expanded(
                    child: SafeArea(
                      bottom: false,
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Padding(
                            padding: const EdgeInsets.all(Space.xxl),
                            child: SizedBox(
                              width: 300,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const HouseLogo(size: 84),
                                  const SizedBox(height: Space.l),
                                  Text(
                                    'House',
                                    style: HouseText.largeTitle.copyWith(
                                      color: c.onHero,
                                    ),
                                  ),
                                  const SizedBox(height: Space.s),
                                  FadeTransition(
                                    opacity: _fade,
                                    child: Text(
                                      'Chores, the shopping list and notes for '
                                      'everyone at home.',
                                      textAlign: TextAlign.center,
                                      style: HouseText.body.copyWith(
                                        color: c.onHero.withValues(alpha: 0.72),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SlideTransition(
                    position: _rise,
                    child: FadeTransition(opacity: _fade, child: _panel(c)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _panel(HouseColors c) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(Radii.sheet),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.xxl,
            Space.xxl,
            Space.xxl,
            Space.m,
          ),
          child: AnimatedSize(
            duration: Motion.sheet,
            curve: Motion.curve,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: Motion.standard,
              child: _useEmail ? _emailForm(c) : _buttons(c),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buttons(HouseColors c) {
    final auth = ref.read(authRepositoryProvider);
    return Column(
      key: const ValueKey('buttons'),
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_showApple) ...[
          PillButton(
            label: 'Continue with Apple',
            icon: Icons.apple,
            expand: true,
            background: Colors.black,
            foreground: Colors.white,
            busy: _busy == _Method.apple,
            onPressed: () => _run(_Method.apple, auth.signInWithApple),
          ),
          const SizedBox(height: Space.m),
        ],
        _GoogleButton(
          busy: _busy == _Method.google,
          onPressed: () => _run(_Method.google, auth.signInWithGoogle),
        ),
        const SizedBox(height: Space.xs),
        PillButton(
          label: 'Use email instead',
          style: PillStyle.plain,
          expand: true,
          onPressed: () => setState(() => _useEmail = true),
        ),
        _privacy(c),
      ],
    );
  }

  Widget _emailForm(HouseColors c) {
    return AutofillGroup(
      key: const ValueKey('email'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _isLogin ? 'Sign in with email' : 'Create your account',
            style: HouseText.title2.copyWith(color: c.ink),
          ),
          const SizedBox(height: Space.l),
          TextField(
            key: const ValueKey('email-field'),
            controller: _email,
            decoration: const InputDecoration(hintText: 'Email'),
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autocorrect: false,
            autofillHints: const [AutofillHints.email],
            style: HouseText.body.copyWith(color: c.ink),
          ),
          const SizedBox(height: Space.m),
          TextField(
            key: const ValueKey('password-field'),
            controller: _password,
            decoration: const InputDecoration(hintText: 'Password'),
            obscureText: true,
            textInputAction: TextInputAction.go,
            autofillHints: [
              _isLogin ? AutofillHints.password : AutofillHints.newPassword,
            ],
            onSubmitted: (_) => _submit(),
            style: HouseText.body.copyWith(color: c.ink),
          ),
          const SizedBox(height: Space.l),
          PillButton(
            label: _isLogin ? 'Sign in' : 'Create account',
            expand: true,
            busy: _busy == _Method.email,
            onPressed: _submit,
          ),
          const SizedBox(height: Space.xs),
          Row(
            children: [
              TextButton(
                onPressed: () => setState(() => _isLogin = !_isLogin),
                child: Text(
                  _isLogin ? 'Create an account' : 'I have an account',
                  style: HouseText.subhead.copyWith(color: c.accent),
                ),
              ),
              const Spacer(),
              if (_isLogin)
                TextButton(
                  onPressed: _forgotPassword,
                  child: Text(
                    'Forgot password?',
                    style: HouseText.subhead.copyWith(color: c.accent),
                  ),
                ),
            ],
          ),
          TextButton(
            onPressed: () => setState(() => _useEmail = false),
            child: Text(
              'Other ways to sign in',
              style: HouseText.subhead.copyWith(color: c.inkSecondary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _privacy(HouseColors c) => TextButton(
    onPressed: () => AppLinks.open(AppLinks.privacyPolicy),
    child: Text.rich(
      TextSpan(
        text: 'By continuing you agree to the ',
        children: [
          TextSpan(
            text: 'Privacy Policy',
            style: TextStyle(color: c.accent),
          ),
        ],
      ),
      textAlign: TextAlign.center,
      style: HouseText.footnote.copyWith(color: c.inkSecondary),
    ),
  );
}

class _GoogleButton extends StatelessWidget {
  const _GoogleButton({required this.busy, required this.onPressed});

  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: ShapeDecoration(
        shape: StadiumBorder(side: BorderSide(color: c.separator, width: 1.5)),
      ),
      child: PillButton(
        label: 'Continue with Google',
        expand: true,
        background: c.surface,
        foreground: c.ink,
        busy: busy,
        icon: Icons.g_mobiledata_rounded,
        onPressed: onPressed,
      ),
    );
  }
}
