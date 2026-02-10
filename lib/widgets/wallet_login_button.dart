/// Bouton de connexion avec wallet Web3
/// Design cohérent avec le theme PromptChain

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../theme/app_theme.dart';

class WalletLoginButton extends StatefulWidget {
  final VoidCallback? onSuccess;
  final VoidCallback? onError;

  const WalletLoginButton({
    Key? key,
    this.onSuccess,
    this.onError,
  }) : super(key: key);

  @override
  State<WalletLoginButton> createState() => _WalletLoginButtonState();
}

class _WalletLoginButtonState extends State<WalletLoginButton> {
  bool _isConnecting = false;

  Future<void> _handleWalletLogin() async {
    if (_isConnecting) return;
    if (!mounted) return;

    // Web3 n'est pas supporté sur le web
    if (kIsWeb) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Web3 wallet connection is not available on web. Please use the native mobile app.'),
          backgroundColor: AppTheme.errorColor,
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    // Capture references BEFORE triggering any state changes
    final navigator = Navigator.of(context);
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final authViewModel = context.read<AuthViewModel>();
    // Use the root navigator context which stays alive
    final rootContext = navigator.context;

    setState(() => _isConnecting = true);

    try {
      await authViewModel.loginWithWallet(rootContext);

      if (authViewModel.isAuthenticated) {
        if (mounted) setState(() => _isConnecting = false);
        widget.onSuccess?.call();
      } else if (authViewModel.error != null) {
        if (mounted) setState(() => _isConnecting = false);
        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: Text(authViewModel.error!),
            backgroundColor: AppTheme.errorColor,
          ),
        );
        widget.onError?.call();
      }
    } catch (e) {
      if (mounted) setState(() => _isConnecting = false);

      // Don't show error if authentication was cancelled due to screen being closed
      if (e.toString().contains('Authentication cancelled')) {
        return;
      }

      // Extract meaningful error message
      String errorMessage = 'Erreur de connexion: ';
      if (e.toString().contains('AppKit') || e.toString().contains('WalletConnect')) {
        errorMessage += 'Impossible d\'ouvrir WalletConnect. Vérifiez votre connexion internet.';
      } else if (e.toString().contains('timeout')) {
        errorMessage += 'Délai d\'attente dépassé. Réessayez.';
      } else if (e.toString().contains('null')) {
        errorMessage += 'Service non initialisé. Redémarrez l\'application.';
      } else {
        errorMessage += e.toString().replaceAll('Exception: ', '');
      }

      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: AppTheme.errorColor,
          duration: const Duration(seconds: 5),
        ),
      );
      widget.onError?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWebPlatform = kIsWeb;

    return OutlinedButton(
      onPressed: isWebPlatform || _isConnecting ? null : _handleWalletLogin,
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        side: const BorderSide(color: AppTheme.borderColor),
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        backgroundColor: AppTheme.inputFill.withOpacity(0.5),
        disabledBackgroundColor: AppTheme.inputFill.withOpacity(0.3),
      ),
      child: _isConnecting
          ? Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    color: AppTheme.primaryColor,
                    strokeWidth: 2,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Connecting Wallet...',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                  ),
                ),
              ],
            )
          : isWebPlatform
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        gradient: AppTheme.primaryGradient,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(
                        Icons.info_outline,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Wallet (Mobile Only)',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        gradient: AppTheme.primaryGradient,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'Connect Wallet',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
    );
  }
}
