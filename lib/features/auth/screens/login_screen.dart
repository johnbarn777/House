import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_links.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/services/auth_repository.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/house_logo.dart';
import '../../../core/widgets/neon_button.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _isLogin = true;
  bool _animationComplete = false;

  late AnimationController _controller;
  late Animation<double> _logoScaleAnimation;
  late Animation<Offset> _logoSlideAnimation;
  late Animation<double> _formFadeAnimation;

  @override
  void initState() {
    super.initState();

    // Setup animation controller
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    // Logo scale animation (1.2 -> small)
    _logoScaleAnimation = Tween<double>(
      begin: 1.3,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    // Logo slide animation (0 -> up)
    _logoSlideAnimation = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(0, -0.35),
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    // Form fade animation (starts after logo animation)
    _formFadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.7, 1.0, curve: Curves.easeIn),
      ),
    );

    // Start animation after delay
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) {
        _controller.forward().then((_) {
          if (mounted) {
            setState(() => _animationComplete = true);
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// System font, as Apple's Sign in with Apple guidelines expect.
  static const _socialLabelStyle = TextStyle(
    fontFamily: 'CupertinoSystemText',
    fontSize: 17,
    height: 1.25,
    fontWeight: FontWeight.w600,
  );

  bool get _showAppleSignIn => !kIsWeb && Platform.isIOS;

  void _showError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(friendlyAuthError(error))));
  }

  Future<void> _runAuth(Future<void> Function() action) async {
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);
    try {
      await action();
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter your email and password.')),
      );
      return;
    }
    final repo = ref.read(authRepositoryProvider);
    await _runAuth(() async {
      if (_isLogin) {
        await repo.signInWithEmailAndPassword(email, password);
      } else {
        await repo.createUserWithEmailAndPassword(email, password);
      }
    });
  }

  Future<void> _googleSignIn() =>
      _runAuth(() => ref.read(authRepositoryProvider).signInWithGoogle());

  Future<void> _appleSignIn() =>
      _runAuth(() => ref.read(authRepositoryProvider).signInWithApple());

  Future<void> _forgotPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Type your email above, then tap "Forgot password?"'),
        ),
      );
      return;
    }
    await _runAuth(() async {
      await ref.read(authRepositoryProvider).sendPasswordResetEmail(email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Password reset email sent to $email')),
        );
      }
    });
  }

  Widget _buildSocialButtons() {
    return Column(
      children: [
        if (_showAppleSignIn) ...[
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _appleSignIn,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                textStyle: _socialLabelStyle,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.apple, size: 24),
              label: const Text('Sign in with Apple', style: _socialLabelStyle),
            ),
          ),
          const SizedBox(height: 12),
        ],
        SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton.icon(
            onPressed: _googleSignIn,
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black87,
              side: const BorderSide(color: AppColors.textInk, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.g_mobiledata, size: 32),
            label: const Text('Sign in with Google', style: _socialLabelStyle),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.surfaceWood,
        body: Stack(
          children: [
            // Animated logo
            if (!_animationComplete)
              Positioned(
                top: screenHeight * 0.15,
                left: 0,
                right: 0,
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    final offset = _animationComplete
                        ? const Offset(0, -0.35)
                        : _logoSlideAnimation.value;
                    final scale = _animationComplete
                        ? 1.0
                        : _logoScaleAnimation.value;

                    return Transform.translate(
                      offset: Offset(0, offset.dy * screenHeight * 0.2),
                      child: Transform.scale(
                        scale: scale,
                        child: Column(
                          children: [
                            HouseLogo(size: screenWidth * 0.34),
                            const SizedBox(height: 16),
                            Text(
                              'House',
                              style: AppTextStyles.title.copyWith(
                                color: AppColors.textLight,
                                fontSize: 34,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

            // Splash text
            if (!_animationComplete)
              Positioned(
                bottom: screenHeight * 0.3,
                left: 0,
                right: 0,
                child: Text(
                  'Loading…',
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textLight,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),

            // Login form
            if (_animationComplete)
              Positioned.fill(
                child: SafeArea(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: SingleChildScrollView(
                      reverse: true,
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                      child: FadeTransition(
                        opacity: _formFadeAnimation,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const HouseLogo(size: 72),
                            const SizedBox(height: 28),
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(28),
                              ),
                              padding: const EdgeInsets.all(24.0),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _isLogin
                                        ? 'Welcome back'
                                        : 'Create your account',
                                    style: AppTextStyles.title.copyWith(
                                      fontSize: 24,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 24),
                                  TextField(
                                    controller: _emailController,
                                    decoration: InputDecoration(
                                      hintText: 'Email',
                                      hintStyle: AppTextStyles.caption,
                                      prefixIcon: const Icon(
                                        Icons.mail_outline_rounded,
                                        color: AppColors.textParchment,
                                      ),
                                    ),
                                    keyboardType: TextInputType.emailAddress,
                                    autocorrect: false,
                                    autofillHints: const [AutofillHints.email],
                                    style: AppTextStyles.body,
                                  ),
                                  const SizedBox(height: 16),
                                  TextField(
                                    controller: _passwordController,
                                    decoration: InputDecoration(
                                      hintText: 'Password',
                                      hintStyle: AppTextStyles.caption,
                                      prefixIcon: const Icon(
                                        Icons.lock_outline_rounded,
                                        color: AppColors.textParchment,
                                      ),
                                    ),
                                    obscureText: true,
                                    autofillHints: const [
                                      AutofillHints.password,
                                    ],
                                    onSubmitted: (_) => _submit(),
                                    style: AppTextStyles.body,
                                  ),
                                  const SizedBox(height: 32),
                                  if (_isLoading)
                                    const Center(
                                      child: CircularProgressIndicator(
                                        color: AppColors.textInk,
                                      ),
                                    )
                                  else
                                    Column(
                                      children: [
                                        SizedBox(
                                          width: double.infinity,
                                          height: 60,
                                          child: NeonButton(
                                            text: _isLogin
                                                ? 'Sign in'
                                                : 'Create account',
                                            onPressed: _submit,
                                          ),
                                        ),
                                        if (_isLogin)
                                          Align(
                                            alignment: Alignment.centerRight,
                                            child: TextButton(
                                              onPressed: _forgotPassword,
                                              child: Text(
                                                'Forgot password?',
                                                style: AppTextStyles.caption
                                                    .copyWith(
                                                      color: AppColors.textInk,
                                                      decoration: TextDecoration
                                                          .underline,
                                                    ),
                                              ),
                                            ),
                                          )
                                        else
                                          const SizedBox(height: 12),
                                        _buildSocialButtons(),
                                        const SizedBox(height: 8),
                                        GestureDetector(
                                          onTap: () => setState(
                                            () => _isLogin = !_isLogin,
                                          ),
                                          behavior: HitTestBehavior.opaque,
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 12,
                                            ),
                                            child: Text(
                                              _isLogin
                                                  ? 'New here? Create an account'
                                                  : 'Have an account? Sign in',
                                              style: AppTextStyles.body
                                                  .copyWith(
                                                    color: AppColors.info,
                                                    fontSize: 16,
                                                    decoration: TextDecoration
                                                        .underline,
                                                  ),
                                            ),
                                          ),
                                        ),
                                        GestureDetector(
                                          onTap: () => AppLinks.open(
                                            AppLinks.privacyPolicy,
                                          ),
                                          child: Text(
                                            'By continuing you agree to our Privacy Policy',
                                            textAlign: TextAlign.center,
                                            style: AppTextStyles.caption
                                                .copyWith(
                                                  fontSize: 12,
                                                  decoration:
                                                      TextDecoration.underline,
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
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
