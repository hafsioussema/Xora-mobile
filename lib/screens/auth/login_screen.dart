import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../theme/app_theme.dart';
import '../../widgets/animated_background.dart';
import '../../widgets/holographic_core.dart';
import '../../widgets/wallet_login_button.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/glass_text_field.dart';
import '../../widgets/neon_button.dart';
import '../../widgets/premium_background_fx.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() async {
    if (_formKey.currentState!.validate()) {
      final authViewModel = context.read<AuthViewModel>();
      await authViewModel.login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (authViewModel.isAuthenticated && mounted) {
        // Navigation is handled by auth wrapper in main.dart or dashboard
        Navigator.popUntil(context, (route) => route.isFirst);
      } else if (authViewModel.error != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(authViewModel.error!),
            backgroundColor: AppTheme.neonMagenta,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgPrimary,
      body: Stack(
        children: [
          const Positioned.fill(
            child: AnimatedBackground(),
          ),
          const Positioned.fill(
            child: PremiumBackgroundFX(),
          ),

          // 2. Holographic Core
          Positioned(
            top: MediaQuery.of(context).size.height * 0.1,
            left: 0,
            right: 0,
            child: const Center(
              child: HolographicCore(size: 280),
            ),
          ),

          // 3. Content
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Brand
                    _buildBrand(),
                    const SizedBox(height: 48),

                    // Glass Card Form
                    GlassCard(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              "Welcome Back",
                              style: Theme.of(context).textTheme.displaySmall,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              "Sign in to access the blockchain future.",
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 32),

                            // Inputs
                            GlassTextField(
                              controller: _emailController,
                              label: "Email Address",
                              hint: "user@promptchain.com",
                              prefixIcon: Icons.alternate_email,
                              keyboardType: TextInputType.emailAddress,
                              validator: (value) =>
                                  (value == null || !value.contains('@'))
                                      ? 'Valid email required'
                                      : null,
                            ),
                            const SizedBox(height: 20),
                            GlassTextField(
                              controller: _passwordController,
                              label: "Password",
                              hint: "••••••••••••",
                              prefixIcon: Icons.lock_outline,
                              obscureText: true,
                              validator: (value) =>
                                  (value == null || value.length < 6)
                                      ? 'Min 6 chars'
                                      : null,
                            ),
                            const SizedBox(height: 32),

                            // Submit Button
                            Consumer<AuthViewModel>(
                              builder: (context, authVM, _) {
                                final isAnyLoading = authVM.isLoading || authVM.isWalletLoading;
                                return NeonButton(
                                  text: 'Login to Dashboard',
                                  isLoading: authVM.isLoading, // Only spin for email login
                                  onPressed: isAnyLoading ? null : _submit,
                                  icon: Icons.arrow_forward,
                                );
                              },
                            ),

                            const SizedBox(height: 24),
                            _buildDivider(),
                            const SizedBox(height: 24),

                            // Wallet Login
                            WalletLoginButton(
                              onSuccess: () {
                                if (mounted) Navigator.popUntil(context, (route) => route.isFirst);
                              },
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 32),
                    _buildFooter(context),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBrand() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            gradient: AppTheme.primaryGradient,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: AppTheme.neonCyan.withOpacity(0.4),
                blurRadius: 20,
              ),
            ],
          ),
          child: const Icon(Icons.bolt, color: Colors.black, size: 24),
        ),
        const SizedBox(width: 12),
        RichText(
          text: TextSpan(
            style: GoogleFonts.spaceGrotesk(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.5,
              color: AppTheme.textPrimary,
            ),
            children: [
              const TextSpan(text: 'Prompt'),
              TextSpan(
                text: 'Chain',
                style: TextStyle(
                  foreground: Paint()
                    ..shader = AppTheme.primaryGradient.createShader(
                      const Rect.fromLTWH(0.0, 0.0, 100.0, 20.0),
                    ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDivider() {
    return Row(
      children: [
        const Expanded(child: Divider(color: AppTheme.glassBorder)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            "OR",
            style: GoogleFonts.jetBrainsMono(
              color: AppTheme.textTertiary,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const Expanded(child: Divider(color: AppTheme.glassBorder)),
      ],
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Column(
      children: [
        TextButton(
          onPressed: () {},
          child: Text(
            "Forgot Password?",
            style: GoogleFonts.inter(color: AppTheme.textSecondary),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              "Don't have an account? ",
              style: GoogleFonts.inter(color: AppTheme.textSecondary),
            ),
            GestureDetector(
              onTap: () {
                // Navigate to register (push to stack to allow back navigation)
                Navigator.pushNamed(context, '/register');
              },
              child: Text(
                "Create Account",
                style: GoogleFonts.inter(
                  color: AppTheme.neonCyan,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
