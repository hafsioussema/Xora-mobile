import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../theme/app_theme.dart';

/// Widget pour lier un wallet à un compte existant (FLOW A)
/// Utilisé dans le Dashboard pour permettre aux utilisateurs
/// de lier leur wallet Ethereum après une inscription email/password
class LinkWalletButton extends StatefulWidget {
  final VoidCallback? onSuccess;
  final VoidCallback? onError;

  const LinkWalletButton({
    Key? key,
    this.onSuccess,
    this.onError,
  }) : super(key: key);

  @override
  State<LinkWalletButton> createState() => _LinkWalletButtonState();
}

class _LinkWalletButtonState extends State<LinkWalletButton> {
  bool _isConnecting = false;

  Future<void> _handleLinkWallet() async {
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

    setState(() => _isConnecting = true);

    try {
      if (!mounted) return;
      final authViewModel = context.read<AuthViewModel>();
      await authViewModel.linkWalletToAccount(context);

      if (!mounted) return;

      if (authViewModel.error == null) {
        // Succès - rafraîchir l'UI
        setState(() => _isConnecting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Wallet lié avec succès!'),
            backgroundColor: AppTheme.successColor,
          ),
        );
        widget.onSuccess?.call();
      } else {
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
      if (!mounted) return;

      setState(() => _isConnecting = false);

      // Don't show error if linking was cancelled due to screen being closed
      if (e.toString().contains('cancelled')) {
        return;
      }

      // Extract meaningful error message
      String errorMessage = 'Erreur: ';
      if (e.toString().contains('AppKit') || e.toString().contains('WalletConnect')) {
        errorMessage = 'Impossible d\'ouvrir WalletConnect. Vérifiez votre connexion internet.';
      } else if (e.toString().contains('timeout')) {
        errorMessage = 'Délai d\'attente dépassé. Réessayez.';
      } else if (e.toString().contains('already linked')) {
        errorMessage = 'Ce wallet est déjà lié à un autre compte.';
      } else {
        errorMessage += e.toString().replaceAll('Exception: ', '');
      }

      ScaffoldMessenger.of(context).showSnackBar(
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

    return Consumer<AuthViewModel>(
      builder: (context, authViewModel, _) {
        // Si un wallet est déjà lié, afficher le bouton de déconnexion
        if (authViewModel.user?.walletAddress != null) {
          return _buildDisconnectButton(authViewModel);
        }

        // Sinon afficher le bouton de liaison
        return Container(
          height: 56,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              colors: [Color(0xFF9333EA), Color(0xFF7E22CE)],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF9333EA).withOpacity(0.4),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: ElevatedButton(
            onPressed: (_isConnecting || authViewModel.isLoading || isWebPlatform)
                ? null
                : _handleLinkWallet,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: _isConnecting || authViewModel.isLoading
                ? const SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.account_balance_wallet,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isWebPlatform ? 'Web3 Non Disponible' : 'Link Wallet',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }

  Widget _buildDisconnectButton(AuthViewModel authViewModel) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF9333EA).withOpacity(0.3),
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF9333EA).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.link,
                  color: Color(0xFF9333EA),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Wallet Connecté',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Vous pouvez maintenant vous connecter avec votre wallet',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.backgroundDark,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.wallet,
                  color: Color(0xFF9333EA),
                  size: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    authViewModel.user?.walletAddress ?? '',
                    style: const TextStyle(
                      color: Colors.white,
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: authViewModel.isLoading
                  ? null
                  : () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Délier le wallet'),
                          content: const Text(
                            'Êtes-vous sûr de vouloir délier ce wallet? Vous ne pourrez plus vous connecter avec.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Annuler'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(context, true),
                              child: const Text('Délier'),
                            ),
                          ],
                        ),
                      );

                      if (confirm == true && mounted) {
                        await authViewModel.unlinkWallet();
                        if (mounted && authViewModel.error == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Wallet délié avec succès'),
                              backgroundColor: AppTheme.successColor,
                            ),
                          );
                        }
                      }
                    },
              icon: authViewModel.isLoading
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.link_off),
              label: const Text('Délier le wallet'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.errorColor,
                side: const BorderSide(color: AppTheme.errorColor),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
