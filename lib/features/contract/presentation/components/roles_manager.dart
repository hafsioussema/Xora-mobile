import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';
import 'package:flutter_animate/flutter_animate.dart';

class RolesManager extends StatefulWidget {
  const RolesManager({super.key});

  @override
  State<RolesManager> createState() => _RolesManagerState();
}

class _RolesManagerState extends State<RolesManager> {
  final List<Map<String, dynamic>> _roles = [
    {'name': 'Owner', 'desc': 'Full administrative access', 'enabled': true},
    {'name': 'Pauser', 'desc': 'Can pause token transfers', 'enabled': false},
    {'name': 'Minter', 'desc': 'Can mint new tokens', 'enabled': true},
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              const Icon(LucideIcons.users, size: 16, color: AppTheme.neonCyan),
              const SizedBox(width: 8),
              Text(
                'Roles & Access Control',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        ..._roles.map((role) => _buildRoleCard(role)),
      ],
    );
  }

  Widget _buildRoleCard(Map<String, dynamic> role) {
    final bool isEnabled = role['enabled'];
    return AnimatedContainer(
      duration: 200.ms,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isEnabled 
            ? AppTheme.neonCyan.withOpacity(0.05) 
            : Colors.white.withOpacity(0.02),
        border: Border.all(
          color: isEnabled 
              ? AppTheme.neonCyan.withOpacity(0.2) 
              : Colors.white.withOpacity(0.05),
        ),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                LucideIcons.shield,
                size: 16,
                color: isEnabled ? AppTheme.neonCyan : Colors.grey,
              ),
              const SizedBox(width: 8),
              Text(
                role['name'],
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              const Spacer(),
              Transform.scale(
                scale: 0.8,
                child: Switch(
                  value: isEnabled,
                  onChanged: (val) {
                    setState(() => role['enabled'] = val);
                  },
                  activeColor: AppTheme.neonCyan,
                  activeTrackColor: AppTheme.neonCyan.withOpacity(0.3),
                  inactiveThumbColor: Colors.grey,
                  inactiveTrackColor: Colors.white.withOpacity(0.1),
                ),
              ),
            ],
          ),
          if (isEnabled) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.3),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                children: [
                  const Icon(LucideIcons.userPlus, size: 12, color: Colors.grey),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: TextField(
                      decoration: InputDecoration(
                        hintText: '0x... (Assign Address)',
                        hintStyle: TextStyle(color: Colors.grey, fontSize: 12),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontFamily: 'JetBrainsMono',
                      ),
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(),
          ]
        ],
      ),
    );
  }
}
