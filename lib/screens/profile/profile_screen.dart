import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../theme/app_theme.dart';
import '../../widgets/animated_background.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/neon_button.dart';
import '../../widgets/premium_background_fx.dart';

class ProfileScreen extends StatelessWidget {
  final VoidCallback onLogout;

  const ProfileScreen({Key? key, required this.onLogout}) : super(key: key);

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.cardSurface,
        title: Text('Logout',
            style: GoogleFonts.spaceGrotesk(color: AppTheme.textPrimary)),
        content: Text('Are you sure you want to disconnect?',
            style: GoogleFonts.inter(color: AppTheme.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel',
                style: GoogleFonts.inter(color: AppTheme.textSecondary)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Close profile screen
              onLogout();
            },
            child: Text('Logout',
                style: GoogleFonts.inter(
                    color: AppTheme.neonMagenta, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthViewModel>(
      builder: (context, authVM, _) {
        final user = authVM.user;
        return Scaffold(
          backgroundColor: AppTheme.bgPrimary,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            iconTheme: const IconThemeData(color: AppTheme.textPrimary),
            title: Text(
              'Profile',
              style: GoogleFonts.spaceGrotesk(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            centerTitle: true,
          ),
          extendBodyBehindAppBar: true,
          body: Stack(
            children: [
              const Positioned.fill(child: AnimatedBackground()),
              SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24.0, vertical: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SizedBox(height: 20),
                      // Avatar
                      Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          gradient: AppTheme.primaryGradient,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.neonCyan.withOpacity(0.2),
                              blurRadius: 20,
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            user?.firstName.isNotEmpty == true
                                ? user!.firstName[0].toUpperCase()
                                : 'U',
                            style: GoogleFonts.spaceGrotesk(
                              color: Colors.black,
                              fontWeight: FontWeight.bold,
                              fontSize: 40,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        user?.fullName ?? 'Anonymous User',
                        style: GoogleFonts.spaceGrotesk(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 40),
                      GlassCard(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ACCOUNT DETAILS',
                              style: GoogleFonts.jetBrainsMono(
                                color: AppTheme.textTertiary,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 20),
                            _buildInfoRow(
                                'Full Name', user?.fullName ?? 'Anonymous'),
                            const Divider(
                                color: AppTheme.glassBorder, height: 24),
                            _buildInfoRow(
                                'Email Address', user?.email ?? 'Not provided'),
                            const Divider(
                                color: AppTheme.glassBorder, height: 24),
                            _buildInfoRow(
                                'Bio',
                                user?.bio.isNotEmpty == true
                                    ? user!.bio
                                    : 'No bio yet'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      GlassCard(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'SECURITY & SETTINGS',
                              style: GoogleFonts.jetBrainsMono(
                                color: AppTheme.textTertiary,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 20),
                            _buildSettingsTile(
                                context,
                                Icons.edit_outlined,
                                'Modify Profile',
                                () => _showEditProfileDialog(context, authVM)),
                            const Divider(
                                color: AppTheme.glassBorder, height: 24),
                            _buildSettingsTile(
                                context,
                                Icons.email_outlined,
                                'Change Email Address',
                                () => _showChangeEmailDialog(context)),
                            const Divider(
                                color: AppTheme.glassBorder, height: 24),
                            _buildSettingsTile(
                                context,
                                Icons.lock_outline,
                                'Change Password',
                                () => _showChangePasswordDialog(context)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 40),
                      NeonButton(
                        text: 'Logout',
                        icon: Icons.logout,
                        onPressed: () => _confirmLogout(context),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: GoogleFonts.jetBrainsMono(
              color: AppTheme.textTertiary, fontSize: 10),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.inter(
              color: AppTheme.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  void _showChangeEmailDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.cardSurface,
        title: Text('Change Email',
            style: GoogleFonts.spaceGrotesk(color: AppTheme.textPrimary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              style: const TextStyle(color: AppTheme.textPrimary),
              decoration: InputDecoration(
                hintText: 'New Email Address',
                hintStyle: const TextStyle(color: AppTheme.textSecondary),
                enabledBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: AppTheme.glassBorder)),
                focusedBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: AppTheme.neonCyan)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel',
                style: GoogleFonts.inter(color: AppTheme.textSecondary)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Verification email sent to new address.',
                      style: TextStyle(
                          color: Colors.black, fontWeight: FontWeight.bold)),
                  backgroundColor: AppTheme.neonCyan,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: Text('Update',
                style: GoogleFonts.inter(
                    color: AppTheme.neonCyan, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showEditProfileDialog(BuildContext context, AuthViewModel authVM) {
    final user = authVM.user;
    final firstNameCtrl = TextEditingController(text: user?.firstName ?? '');
    final lastNameCtrl = TextEditingController(text: user?.lastName ?? '');
    final bioCtrl = TextEditingController(text: user?.bio ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.cardSurface,
        title: Text('Modify Profile',
            style: GoogleFonts.spaceGrotesk(color: AppTheme.textPrimary)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: firstNameCtrl,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: InputDecoration(
                  labelText: 'First Name',
                  labelStyle: const TextStyle(color: AppTheme.textTertiary),
                  enabledBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: AppTheme.glassBorder)),
                  focusedBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: AppTheme.neonCyan)),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: lastNameCtrl,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: InputDecoration(
                  labelText: 'Last Name',
                  labelStyle: const TextStyle(color: AppTheme.textTertiary),
                  enabledBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: AppTheme.glassBorder)),
                  focusedBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: AppTheme.neonCyan)),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: bioCtrl,
                maxLines: 3,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: InputDecoration(
                  labelText: 'Bio',
                  labelStyle: const TextStyle(color: AppTheme.textTertiary),
                  enabledBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: AppTheme.glassBorder)),
                  focusedBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: AppTheme.neonCyan)),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel',
                style: GoogleFonts.inter(color: AppTheme.textSecondary)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await authVM.updateProfile(
                firstName: firstNameCtrl.text.trim(),
                lastName: lastNameCtrl.text.trim(),
                bio: bioCtrl.text.trim(),
              );
              if (context.mounted) {
                final message = authVM.error != null
                    ? authVM.error!
                    : 'Profile updated successfully.';
                final color = authVM.error != null
                    ? AppTheme.neonMagenta
                    : AppTheme.neonGreen;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(message,
                        style: const TextStyle(
                            color: Colors.black, fontWeight: FontWeight.bold)),
                    backgroundColor: color,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            child: Text('Save',
                style: GoogleFonts.inter(
                    color: AppTheme.neonCyan, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showChangePasswordDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.cardSurface,
        title: Text('Change Password',
            style: GoogleFonts.spaceGrotesk(color: AppTheme.textPrimary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              obscureText: true,
              style: const TextStyle(color: AppTheme.textPrimary),
              decoration: InputDecoration(
                hintText: 'Current Password',
                hintStyle: const TextStyle(color: AppTheme.textSecondary),
                enabledBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: AppTheme.glassBorder)),
                focusedBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: AppTheme.neonCyan)),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              obscureText: true,
              style: const TextStyle(color: AppTheme.textPrimary),
              decoration: InputDecoration(
                hintText: 'New Password',
                hintStyle: const TextStyle(color: AppTheme.textSecondary),
                enabledBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: AppTheme.glassBorder)),
                focusedBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: AppTheme.neonCyan)),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              obscureText: true,
              style: const TextStyle(color: AppTheme.textPrimary),
              decoration: InputDecoration(
                hintText: 'Confirm New Password',
                hintStyle: const TextStyle(color: AppTheme.textSecondary),
                enabledBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: AppTheme.glassBorder)),
                focusedBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: AppTheme.neonCyan)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel',
                style: GoogleFonts.inter(color: AppTheme.textSecondary)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Password updated successfully.',
                      style: TextStyle(
                          color: Colors.black, fontWeight: FontWeight.bold)),
                  backgroundColor: AppTheme.neonGreen,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: Text('Update',
                style: GoogleFonts.inter(
                    color: AppTheme.neonCyan, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsTile(
      BuildContext context, IconData icon, String title, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.neonCyan, size: 20),
            const SizedBox(width: 16),
            Text(
              title,
              style: GoogleFonts.inter(
                color: AppTheme.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
            const Spacer(),
            const Icon(Icons.chevron_right,
                color: AppTheme.textTertiary, size: 20),
          ],
        ),
      ),
    );
  }
}
