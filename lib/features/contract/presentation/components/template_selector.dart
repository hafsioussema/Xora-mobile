import 'package:flutter/material.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';

class TemplateSelector extends StatelessWidget {
  const TemplateSelector({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            'Recommended Templates (RAG)',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        SizedBox(
          height: 140,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _buildTemplateCard(
                title: 'ERC20 Token',
                match: '97%',
                badges: ['Mint', 'Burn', 'Ownable'],
                isSelected: true,
              ),
              const SizedBox(width: 12),
              _buildTemplateCard(
                title: 'DAO Governance',
                match: '82%',
                badges: ['Vote', 'Timelock'],
                isSelected: false,
              ),
              const SizedBox(width: 12),
              _buildTemplateCard(
                title: 'NFT Collection',
                match: '65%',
                badges: ['ERC721', 'Royalty'],
                isSelected: false,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTemplateCard({
    required String title,
    required String match,
    required List<String> badges,
    required bool isSelected,
  }) {
    return Container(
      width: 200,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isSelected 
            ? AppTheme.neonPurple.withOpacity(0.05) 
            : Colors.white.withOpacity(0.02),
        border: Border.all(
          color: isSelected 
              ? AppTheme.neonPurple.withOpacity(0.4) 
              : Colors.white.withOpacity(0.05),
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: isSelected 
            ? [BoxShadow(color: AppTheme.neonPurple.withOpacity(0.1), blurRadius: 10)] 
            : [],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.neonPurple.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text('TOKEN', style: TextStyle(fontSize: 10, color: AppTheme.neonPurple)),
              ),
              Text(
                match,
                style: const TextStyle(color: AppTheme.neonGreen, fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const Spacer(),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: badges.map((badge) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                badge,
                style: const TextStyle(color: Colors.grey, fontSize: 10),
              ),
            )).toList(),
          ),
        ],
      ),
    );
  }
}
