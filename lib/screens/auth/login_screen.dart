/// Écran de connexion - Ultra Modern Design

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../theme/app_theme.dart';
import '../../widgets/animated_widgets.dart';
import '../../widgets/robot_background.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback onNavigateToRegister;
  final VoidCallback onLoginSuccess;

  const LoginScreen({
    Key? key,
    required this.onNavigateToRegister,
    required this.onLoginSuccess,
  }) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  late TextEditingController _emailController;
  late TextEditingController _passwordController;
  bool _passwordVisible = false;
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController();
    _passwordController = TextEditingController();
    
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeOut),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic),
    );

    _fadeController.forward();
    _slideController.forward();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _fadeController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  void _handleLogin(BuildContext context) {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez remplir tous les champs'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    context.read<AuthViewModel>().login(
          email: email,
          password: password,
        );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    
    return Consumer<AuthViewModel>(
      builder: (context, authViewModel, _) {
        // Naviguer vers le dashboard après un login réussi
        if (authViewModel.isAuthenticated && !authViewModel.isLoading) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            widget.onLoginSuccess();
          });
        }

        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: AppTheme.backgroundGradient,
            ),
            child: Stack(
              children: [
                // Robot Background
                Positioned(
                  top: -50,
                  right: -80,
                  child: RobotBackground(
                    opacity: 0.5,
                  ),
                ),
                // Contenu principal
                SafeArea(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: FadeTransition(
                      opacity: _fadeAnimation,
                      child: SlideTransition(
                        position: _slideAnimation,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 28,
                            vertical: 16,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(height: screenHeight * 0.05),

                              // Header animé avec logo
                              _buildHeader(),

                              SizedBox(height: screenHeight * 0.08),

                              // Message d'erreur avec animation
                              if (authViewModel.error != null)
                                _buildErrorMessage(authViewModel.error!),

                              // Champs de saisie animés
                              AnimatedInputField(
                                controller: _emailController,
                                label: 'Email',
                                hint: 'vous@exemple.com',
                                prefixIcon: Icons.email_outlined,
                                keyboardType: TextInputType.emailAddress,
                                isLoading: authViewModel.isLoading,
                                animationDelay: 100,
                              ),

                              AnimatedInputField(
                                controller: _passwordController,
                                label: 'Mot de passe',
                                hint: '••••••••',
                                prefixIcon: Icons.lock_outlined,
                                obscureText: !_passwordVisible,
                                isLoading: authViewModel.isLoading,
                                showPasswordToggle: true,
                                onPasswordToggle: () {
                                  setState(() {
                                    _passwordVisible = !_passwordVisible;
                                  });
                                },
                                animationDelay: 200,
                              ),

                              SizedBox(height: screenHeight * 0.04),

                              // Bouton de connexion animé
                              SizedBox(
                                width: double.infinity,
                                child: AnimatedActionButton(
                                  label: 'Se connecter',
                                  onPressed: () => _handleLogin(context),
                                  isLoading: authViewModel.isLoading,
                                  isEnabled: !authViewModel.isLoading,
                                  icon: Icons.login,
                                ),
                              ),

                              SizedBox(height: screenHeight * 0.06),

                              // Séparateur
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 8),
                                child: AnimatedDivider(text: 'ou'),
                              ),

                              SizedBox(height: screenHeight * 0.06),

                              // Lien d'inscription
                              Center(
                                child: AnimatedTextLink(
                                  normalText: 'Pas encore de compte? ',
                                  linkedText: 'S\'inscrire',
                                  onTap: authViewModel.isLoading
                                      ? () {}
                                      : widget.onNavigateToRegister,
                                  isEnabled: !authViewModel.isLoading,
                                ),
                              ),

                              SizedBox(height: screenHeight * 0.04),

                              // Décoration de bas de page
                              _buildBottomDecoration(),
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
      },
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.primaryColor, AppTheme.secondaryColor],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryColor.withOpacity(0.3),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: const Icon(
            Icons.flash_on,
            color: Colors.white,
            size: 28,
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Bienvenue',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Connectez-vous à votre compte',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: AppTheme.textSecondary,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }

  Widget _buildErrorMessage(String error) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.errorColor.withOpacity(0.1),
            AppTheme.errorColor.withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.errorColor.withOpacity(0.3),
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.errorColor.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.error_outlined,
              color: AppTheme.errorColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              error,
              style: const TextStyle(
                color: AppTheme.errorColor,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
  Widget _buildBottomDecoration() {
    return Center(
      child: Container(
        width: 100,
        height: 4,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Colors.transparent,
              AppTheme.primaryColor,
              Colors.transparent,
            ],
          ),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
