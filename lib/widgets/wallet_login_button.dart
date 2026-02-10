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

    // Web3 n'est pas supporté sur le web
    if (kIsWeb) {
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

    setState(() => _isConnecting = true);

    try {
      final authViewModel = context.read<AuthViewModel>();
      await authViewModel.loginWithWallet(context);

      if (authViewModel.isAuthenticated) {
        setState(() => _isConnecting = false);
        widget.onSuccess?.call();
      } else if (authViewModel.error != null && mounted) {
        setState(() => _isConnecting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(authViewModel.error!),
            backgroundColor: AppTheme.errorColor,
          ),
        );
        widget.onError?.call();
      }
    } catch (e) {
      setState(() => _isConnecting = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur de connexion: ${e.toString()}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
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
