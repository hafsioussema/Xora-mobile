import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_background.dart';
import '../widgets/neon_button.dart';
import 'auth/login_screen.dart';
import 'auth/register_screen.dart';
import '../widgets/premium_background_fx.dart';

class EntryScreen extends StatelessWidget {
  const EntryScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgPrimary,
      body: Stack(
        children: [
          // 1. Alive Background
          const Positioned.fill(
            child: AnimatedBackground(),
          ),

          // Premium FX Layer (Scanlines & Orbs)
          const Positioned.fill(
            child: PremiumBackgroundFX(),
          ),

          // Floating Tags Background Effect
          Positioned.fill(
            child: IgnorePointer(
              child: Stack(
                children: [
                  _buildFloatingTag('REAL-TIME ANALYTICS', 0.1, 0.2),
                  _buildFloatingTag('ON-CHAIN DATA', 0.7, 0.15),
                  _buildFloatingTag('AI AUDIT READY', 0.8, 0.4),
                  _buildFloatingTag('SMART GENERATOR', 0.15, 0.45),
                ],
              ),
            ),
          ),

          // 2. Content
          SafeArea(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 60),
                  // --- HERO SECTION ---
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: Column(
                      children: [
                        // Badges Row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _buildBadge(Icons.token, 'Blockchain AI', AppTheme.neonCyan),
                            const SizedBox(width: 12),
                            _buildBadge(Icons.security, 'Smart Contracts', AppTheme.neonGreen),
                          ],
                        ),
                        const SizedBox(height: 32),

                        // Hero Title
                        RichText(
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            style: GoogleFonts.spaceGrotesk(
                              fontSize: 40,
                              fontWeight: FontWeight.bold,
                              height: 1.1,
                              color: AppTheme.textPrimary,
                            ),
                            children: [
                              const TextSpan(text: 'Unleash the Power of\n'),
                              TextSpan(
                                text: 'Blockchain AI',
                                style: TextStyle(
                                  foreground: Paint()
                                    ..shader = AppTheme.primaryGradient.createShader(
                                      const Rect.fromLTWH(0.0, 0.0, 250.0, 70.0),
                                    ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Subtitle
                        Text(
                          'Your personal expert in all crypto & blockchain topics. Generate smart contracts, audit code, and trade with AI.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            color: AppTheme.textSecondary,
                            fontSize: 16,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 48),

                        const SizedBox(height: 48),

                        // Stats Row (NEW)
                        _buildHeroStats(),
                        const SizedBox(height: 48),

                        // Main Actions
                        NeonButton(
                          text: 'Launch App',
                          icon: Icons.rocket_launch,
                          onPressed: () => Navigator.pushNamed(context, '/register'),
                        ),
                        const SizedBox(height: 16),
                        TextButton(
                          onPressed: () => Navigator.pushNamed(context, '/login'),
                          child: Text(
                            'Login to Existing Account',
                            style: GoogleFonts.inter(
                              color: AppTheme.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 100),

                  // --- SOLUTIONS SECTION ---
                  _buildSectionHeader(
                    tag: '✦ OUR ECOSYSTEM',
                    title: 'Blockchain AI Solutions',
                    subtitle: 'Explore our full suite of tools built for the decentralized future.',
                  ),
                  const SizedBox(height: 32),
                  _buildSolutionsGrid(),

                  const SizedBox(height: 100),

                  // --- FEATURES SECTION ---
                  _buildSectionHeader(
                    tag: '✦ 13 AI FEATURES',
                    title: 'Quantum Intelligence',
                    subtitle: 'Automated, secured, and optimized by specialized AI agents.',
                  ),
                  const SizedBox(height: 32),
                  _buildFeaturesGrid(),

                  // --- WHY PROMPTCHAIN SECTION ---
                  _buildWhyUsSection(),

                  const SizedBox(height: 100),

                  // --- CTA SECTION ---
                  _buildCTASection(context),
                  
                  const SizedBox(height: 100),

                  // --- FOOTER ---
                  _buildFooter(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWhyUsSection() {
    final reasons = [
      {'title': 'Audited & Secure', 'desc': 'Every contract generated follows industry best practices.', 'icon': Icons.shield},
      {'title': 'Lightning Fast', 'desc': 'Deploy in seconds across multiple chains simultaneously.', 'icon': Icons.bolt},
      {'title': 'Cost Effective', 'desc': 'Save up to 90% on development and auditing costs.', 'icon': Icons.savings},
    ];

    return Column(
      children: [
        _buildSectionHeader(
          tag: '✦ WHY US',
          title: 'Decentralized Excellence',
          subtitle: 'The standard for high-performance blockchain AI development.',
        ),
        const SizedBox(height: 48),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: reasons.map((r) => Padding(
              padding: const EdgeInsets.only(bottom: 24.0),
              child: Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: AppTheme.neonCyan.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(r['icon'] as IconData, color: AppTheme.neonCyan, size: 24),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r['title'] as String,
                          style: GoogleFonts.spaceGrotesk(
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        Text(
                          r['desc'] as String,
                          style: GoogleFonts.inter(color: AppTheme.textSecondary, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.5),
        border: const Border(top: BorderSide(color: AppTheme.glassBorder)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.bolt, color: AppTheme.neonCyan, size: 20),
              const SizedBox(width: 8),
              Text(
                'PromptChain',
                style: GoogleFonts.spaceGrotesk(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 24,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: ['Product', 'Solutions', 'API', 'Legal', 'Privacy'].map((item) => Text(
              item,
              style: GoogleFonts.inter(color: AppTheme.textTertiary, fontSize: 12),
            )).toList(),
          ),
          const SizedBox(height: 40),
          Text(
            '© 2026 PromptChain AI Protocol. All rights reserved.',
            style: GoogleFonts.jetBrainsMono(color: AppTheme.textTertiary.withOpacity(0.5), fontSize: 9),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader({required String tag, required String title, required String subtitle}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.neonCyan.withOpacity(0.1),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: AppTheme.neonCyan.withOpacity(0.2)),
            ),
            child: Text(
              tag,
              style: GoogleFonts.jetBrainsMono(
                color: AppTheme.neonCyan,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.spaceGrotesk(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              color: AppTheme.textSecondary,
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSolutionsGrid() {
    final categories = [
      {'title': 'AI HUB', 'color': AppTheme.neonCyan, 'icon': Icons.psychology},
      {'title': 'DEVELOPER TOOLS', 'color': AppTheme.neonPurple, 'icon': Icons.code},
      {'title': 'INFRASTRUCTURE', 'color': AppTheme.neonGreen, 'icon': Icons.layers},
      {'title': 'ENTERPRISE', 'color': AppTheme.neonOrange, 'icon': Icons.business},
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: 1.1,
        ),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final cat = categories[index];
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: (cat['color'] as Color).withOpacity(0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: (cat['color'] as Color).withOpacity(0.1)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(cat['icon'] as IconData, color: cat['color'] as Color, size: 32),
                const SizedBox(height: 12),
                Text(
                  cat['title'] as String,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.spaceGrotesk(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildFeaturesGrid() {
    final features = [
      {'title': 'Multi-Agent AI', 'desc': '13 specialized agents collaborate for development.', 'icon': Icons.hub, 'color': AppTheme.neonCyan},
      {'title': 'Smart Auditor', 'desc': 'Automated vulnerability detection for contracts.', 'icon': Icons.verified_user, 'color': AppTheme.neonGreen},
      {'title': 'Intent Validation', 'desc': 'AI analyzes requests for coherence and security.', 'icon': Icons.fact_check, 'color': AppTheme.neonPurple},
      {'title': 'RAG Templates', 'desc': 'Intelligent selection from audited source code.', 'icon': Icons.auto_awesome_motion, 'color': AppTheme.neonOrange},
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          // Row 1: One Big Card
          _buildBentoCard(features[0], isLarge: true),
          const SizedBox(height: 16),
          // Row 2: Two Small Cards
          Row(
            children: [
              Expanded(child: _buildBentoCard(features[1])),
              const SizedBox(width: 16),
              Expanded(child: _buildBentoCard(features[2])),
            ],
          ),
          const SizedBox(height: 16),
          // Row 3: One Big Card
          _buildBentoCard(features[3], isLarge: true),
        ],
      ),
    );
  }

  Widget _buildBentoCard(Map<String, dynamic> feat, {bool isLarge = false}) {
    return Container(
      padding: const EdgeInsets.all(20),
      height: isLarge ? 160 : 180,
      decoration: BoxDecoration(
        color: AppTheme.cardSurface.withOpacity(0.5),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.glassBorder),
        boxShadow: [
          BoxShadow(
            color: (feat['color'] as Color).withOpacity(0.05),
            blurRadius: 20,
            spreadRadius: -10,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(feat['icon'] as IconData, color: feat['color'] as Color, size: 28),
          const Spacer(),
          Text(
            feat['title'] as String,
            style: GoogleFonts.spaceGrotesk(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            feat['desc'] as String,
            style: GoogleFonts.inter(
              color: AppTheme.textSecondary,
              fontSize: 12,
              height: 1.3,
            ),
            maxLines: isLarge ? 2 : 3,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildCTASection(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppTheme.neonCyan.withOpacity(0.05),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: AppTheme.neonCyan.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          const Icon(Icons.stars, color: AppTheme.neonCyan, size: 48),
          const SizedBox(height: 24),
          Text(
            'Ready for the Future?',
            style: GoogleFonts.spaceGrotesk(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Join thousands of developers using PromptChain AI.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 32),
          NeonButton(
            text: 'Get Started Free',
            onPressed: () => Navigator.pushNamed(context, '/register'),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingTag(String text, double x, double y) {
    return Positioned(
      left: x * 400, // Adjust based on screen width proxy
      top: y * 800,  // Adjust based on screen height proxy
      child: Opacity(
        opacity: 0.3,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            border: Border.all(color: AppTheme.neonCyan.withOpacity(0.5)),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 4,
                height: 4,
                decoration: const BoxDecoration(color: AppTheme.neonCyan, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(
                text,
                style: GoogleFonts.jetBrainsMono(color: AppTheme.textPrimary, fontSize: 8),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroStats() {
    final stats = [
      {'value': '20+', 'label': 'AI SOLUTIONS'},
      {'value': '13', 'label': 'AI AGENTS'},
      {'value': '99.7%', 'label': 'SEC SCORE'},
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: stats.map((stat) => Column(
        children: [
          Text(
            stat['value']!,
            style: GoogleFonts.spaceGrotesk(
              color: AppTheme.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            stat['label']!,
            style: GoogleFonts.jetBrainsMono(
              color: AppTheme.textTertiary,
              fontSize: 9,
              letterSpacing: 1,
            ),
          ),
        ],
      )).toList(),
    );
  }

  Widget _buildBadge(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: GoogleFonts.jetBrainsMono(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
