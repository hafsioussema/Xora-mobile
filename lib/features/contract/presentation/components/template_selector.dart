import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';
import 'package:promptchain_mobile/models/template.model.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Dynamic template selector — loads templates from API (matches web TemplateSelector.tsx)
class TemplateSelector extends StatelessWidget {
  final List<SmartContractTemplate> templates;
  final String? selectedId;
  final ValueChanged<String> onSelect;
  final bool isLoading;
  final Map<String, int>? matchScores;

  const TemplateSelector({
    super.key,
    required this.templates,
    required this.selectedId,
    required this.onSelect,
    this.isLoading = false,
    this.matchScores,
  });

  String? get _bestMatchId {
    if (matchScores == null || matchScores!.isEmpty) return null;
    String? best;
    int bestScore = -1;
    for (final entry in matchScores!.entries) {
      if (entry.value > bestScore) {
        bestScore = entry.value;
        best = entry.key;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Icon(LucideIcons.database, size: 14, color: AppTheme.neonPurple),
              const SizedBox(width: 8),
              Text(
                'RAG Template Selection',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (templates.isNotEmpty) ...[
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.neonPurple.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${templates.length}',
                    style: const TextStyle(color: AppTheme.neonPurple, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ],
          ),
        ),

        // Loading state
        if (isLoading)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppTheme.glassBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.glassBorder),
            ),
            child: const Column(
              children: [
                SizedBox(
                  width: 20, height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.neonPurple),
                ),
                SizedBox(height: 8),
                Text('Loading templates...', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
              ],
            ),
          )

        // Empty state
        else if (templates.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppTheme.glassBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.glassBorder),
            ),
            child: const Text(
              'No templates available.',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
              textAlign: TextAlign.center,
            ),
          )

        // Template grid
        else
          SizedBox(
            height: 165,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: templates.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final tpl = templates[index];
                final isSelected = selectedId == tpl.id;
                final score = matchScores?[tpl.id];
                final isBestMatch = _bestMatchId == tpl.id;

                return _TemplateCard(
                  template: tpl,
                  isSelected: isSelected,
                  matchScore: score,
                  isBestMatch: isBestMatch,
                  onTap: () => onSelect(tpl.id),
                ).animate(delay: Duration(milliseconds: index * 50))
                    .fadeIn()
                    .slideX(begin: 0.1);
              },
            ),
          ),
      ],
    );
  }
}

class _TemplateCard extends StatelessWidget {
  final SmartContractTemplate template;
  final bool isSelected;
  final int? matchScore;
  final bool isBestMatch;
  final VoidCallback onTap;

  const _TemplateCard({
    required this.template,
    required this.isSelected,
    this.matchScore,
    this.isBestMatch = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 190,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.neonPurple.withValues(alpha: 0.08)
              : AppTheme.glassBg,
          border: Border.all(
            color: isSelected
                ? AppTheme.neonPurple.withValues(alpha: 0.5)
                : AppTheme.glassBorder,
            width: isSelected ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
          boxShadow: isSelected
              ? [BoxShadow(color: AppTheme.neonPurple.withValues(alpha: 0.15), blurRadius: 12)]
              : [],
        ),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Category badge + match score
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTheme.neonPurple.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        template.category.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 9,
                          color: AppTheme.neonPurple,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    if (matchScore != null)
                      Text(
                        '$matchScore% match',
                        style: const TextStyle(
                          color: AppTheme.neonGreen,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),

                // Template name
                Text(
                  template.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const Spacer(),

                // Tags
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: template.tags.take(3).map((tag) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      tag,
                      style: const TextStyle(color: AppTheme.textSecondary, fontSize: 9),
                    ),
                  )).toList(),
                ),
                const SizedBox(height: 8),

                // Footer: Audited badge + selected check
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (template.auditStatus == 'reviewed')
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.star, size: 10, color: Colors.amber.shade400),
                          const SizedBox(width: 3),
                          Text(
                            'Audited',
                            style: TextStyle(color: Colors.amber.shade400, fontSize: 10, fontWeight: FontWeight.w600),
                          ),
                        ],
                      )
                    else
                      const SizedBox(),
                    if (isSelected)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 20, height: 20,
                        decoration: BoxDecoration(
                          color: AppTheme.neonPurple,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.check, size: 12, color: Colors.white),
                      ),
                  ],
                ),
              ],
            ),

            // "Best Match" label
            if (isBestMatch)
              Positioned(
                top: -2,
                right: -2,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.neonGreen,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'Best Match',
                    style: TextStyle(color: Colors.black, fontSize: 8, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
