/// Écran de dashboard principal

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../widgets/link_wallet_button.dart';
import '../../theme/app_theme.dart';

class DashboardScreen extends StatelessWidget {
  final VoidCallback onLogout;

  const DashboardScreen({
    Key? key,
    required this.onLogout,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthViewModel>(
      builder: (context, authViewModel, _) {
        if (!authViewModel.isAuthenticated) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.lock, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  const Text('Non authentifié'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: onLogout,
                    child: const Text('Retourner au login'),
                  ),
                ],
              ),
            ),
          );
        }

        final user = authViewModel.user;

        return Scaffold(
          appBar: AppBar(
            title: const Text('PromptChain Dashboard'),
            backgroundColor: const Color(0xFF2563EB),
            elevation: 0,
            actions: [
              IconButton(
                icon: const Icon(Icons.logout),
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Déconnexion'),
                      content: const Text(
                        'Êtes-vous sûr de vouloir vous déconnecter?',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Annuler'),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.pop(context);
                            authViewModel.logout();
                            onLogout();
                          },
                          child: const Text('Déconnecter'),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Welcome Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF2563EB),
                        Colors.blue[600]!,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bienvenue, ${user?.firstName}!',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Connecté en tant que ${user?.role}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Profile Section
                const Text(
                  'Profil',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildInfoRow('Nom complet', user?.fullName ?? ''),
                        const Divider(),
                        _buildInfoRow('Email', user?.email ?? ''),
                        const Divider(),
                        _buildInfoRow('Rôle', user?.role ?? ''),
                        if (user?.bio != null && user!.bio.isNotEmpty)
                          ...[
                            const Divider(),
                            _buildInfoRow('Bio', user.bio),
                          ],
                        if (user?.walletAddress != null)
                          ...[
                            const Divider(),
                            _buildInfoRow('Wallet', user!.walletAddress ?? ''),
                          ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Wallet Section (FLOW A - Link Wallet)
                const Text(
                  'Web3 Wallet',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                const LinkWalletButton(),
                const SizedBox(height: 24),

                // Features Section
                const Text(
                  'Fonctionnalités',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                _buildFeatureCard(
                  icon: Icons.smart_toy,
                  title: 'IA Avancée',
                  description: 'Accédez à des modèles d\'IA de pointe',
                ),
                const SizedBox(height: 12),
                _buildFeatureCard(
                  icon: Icons.link_outlined,
                  title: 'Blockchain',
                  description: 'Gérez vos actifs numériques',
                ),
                const SizedBox(height: 12),
                _buildFeatureCard(
                  icon: Icons.account_balance_wallet,
                  title: 'Portfolio',
                  description: 'Suivez vos investissements',
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureCard({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, size: 32, color: const Color(0xFF2563EB)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
