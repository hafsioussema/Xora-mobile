import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';
import 'package:promptchain_mobile/models/template.model.dart';

/// Advanced customizer for template features — matches web AdvancedCustomizer.tsx
class AdvancedCustomizer extends StatefulWidget {
  final List<FeatureExtension> features;
  final List<String> enabledFeatures;
  final ValueChanged<List<String>> onFeaturesChange;
  final AdvancedFillOptions options;
  final ValueChanged<AdvancedFillOptions> onOptionsChange;

  const AdvancedCustomizer({
    super.key,
    required this.features,
    required this.enabledFeatures,
    required this.onFeaturesChange,
    required this.options,
    required this.onOptionsChange,
  });

  @override
  State<AdvancedCustomizer> createState() => _AdvancedCustomizerState();
}

class _AdvancedCustomizerState extends State<AdvancedCustomizer> {
  final Set<String> _openCategories = {'security'};
  final Set<String> _showNotes = {};

  static const _categoryOrder = ['security', 'access', 'utility', 'compliance', 'gas', 'upgrade'];
  static const _categoryLabels = {
    'security': 'Security',
    'access': 'Access Control',
    'utility': 'Utility',
    'compliance': 'Compliance',
    'gas': 'Gas Optimization',
    'upgrade': 'Upgradeability',
  };
  static const _categoryIcons = {
    'security': LucideIcons.shield,
    'access': LucideIcons.key,
    'utility': LucideIcons.wrench,
    'compliance': LucideIcons.scale,
    'gas': LucideIcons.zap,
    'upgrade': LucideIcons.arrowUpCircle,
  };
  static const _categoryColors = {
    'security': Colors.blue,
    'access': Colors.orange,
    'utility': Colors.teal,
    'compliance': Colors.purple,
    'gas': Colors.amber,
    'upgrade': Colors.green,
  };

  static const _licenses = ['MIT', 'GPL-3.0', 'Apache-2.0', 'UNLICENSED', 'BUSL-1.1'];
  static const _solidityVersions = ['^0.8.20', '^0.8.19', '^0.8.18', '^0.8.0', '>=0.8.0 <0.9.0'];

  /// Group features by category
  Map<String, List<FeatureExtension>> get _grouped {
    final map = <String, List<FeatureExtension>>{};
    for (final f in widget.features) {
      (map[f.category] ??= []).add(f);
    }
    return map;
  }

  /// IDs that are incompatible with currently enabled features
  Set<String> get _incompatibleSet {
    final set = <String>{};
    for (final fId in widget.enabledFeatures) {
      final feat = widget.features.where((f) => f.id == fId).firstOrNull;
      if (feat != null) {
        for (final inc in feat.incompatibleWith) {
          set.add(inc);
        }
      }
    }
    return set;
  }

  /// Gas impact score
  int get _gasScore {
    const weights = {'none': 0, 'low': 1, 'medium': 2, 'high': 3};
    int total = 0;
    for (final fId in widget.enabledFeatures) {
      final f = widget.features.where((feat) => feat.id == fId).firstOrNull;
      if (f != null) total += weights[f.gasImpact] ?? 0;
    }
    return total;
  }

  String get _gasLabel {
    final s = _gasScore;
    if (s == 0) return 'Minimal';
    if (s <= 3) return 'Low';
    if (s <= 6) return 'Medium';
    return 'High';
  }

  Color get _gasColor {
    final s = _gasScore;
    if (s <= 3) return AppTheme.neonGreen;
    if (s <= 6) return Colors.amber;
    return Colors.red;
  }

  void _toggleFeature(String featureId) {
    final feat = widget.features.where((f) => f.id == featureId).firstOrNull;
    if (feat == null) return;

    if (widget.enabledFeatures.contains(featureId)) {
      // Disable — also disable any that require this
      final next = widget.enabledFeatures.where((id) {
        if (id == featureId) return false;
        final dep = widget.features.where((f) => f.id == id).firstOrNull;
        return !(dep?.requires.contains(featureId) ?? false);
      }).toList();
      widget.onFeaturesChange(next);
    } else {
      // Enable — also auto-enable required features
      final toAdd = {featureId, ...feat.requires};
      // Remove incompatible features
      final next = widget.enabledFeatures
          .where((id) => !feat.incompatibleWith.contains(id))
          .toList();
      widget.onFeaturesChange([...{...next, ...toAdd}]);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.features.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.glassBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.glassBorder),
        ),
        child: const Text(
          'No advanced features available for this template.',
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
        ),
      );
    }

    final grouped = _grouped;
    final incompatible = _incompatibleSet;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.glassBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(LucideIcons.settings, size: 16, color: AppTheme.neonCyan),
                const SizedBox(width: 8),
                const Text(
                  'Advanced Customization',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ],
            ),
          ),

          // Summary bar (when features are enabled)
          if (widget.enabledFeatures.isNotEmpty)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.neonCyan.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.neonCyan.withValues(alpha: 0.2)),
              ),
              child: Row(
                children: [
                  _buildSummaryItem('Features', '${widget.enabledFeatures.length} active'),
                  const SizedBox(width: 16),
                  _buildSummaryItem('Gas Impact', _gasLabel, valueColor: _gasColor),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => widget.onFeaturesChange([]),
                    child: const Text(
                      'Reset All',
                      style: TextStyle(color: AppTheme.textSecondary, fontSize: 11, decoration: TextDecoration.underline),
                    ),
                  ),
                ],
              ),
            ),

          // Incompatibility warnings
          if (incompatible.isNotEmpty && widget.enabledFeatures.isNotEmpty) ...[
            const SizedBox(height: 8),
            ...incompatible.map((id) {
              final feat = widget.features.where((f) => f.id == id).firstOrNull;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                child: Row(
                  children: [
                    const Icon(LucideIcons.alertTriangle, size: 12, color: Colors.amber),
                    const SizedBox(width: 6),
                    Expanded(
                      child: RichText(
                        text: TextSpan(
                          style: const TextStyle(color: Colors.amber, fontSize: 11),
                          children: [
                            TextSpan(text: feat?.name ?? id, style: const TextStyle(fontWeight: FontWeight.bold)),
                            const TextSpan(text: ' is disabled (incompatible with active feature)'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],

          const SizedBox(height: 8),

          // Feature categories
          ..._categoryOrder.where((cat) => grouped[cat]?.isNotEmpty ?? false).map((cat) {
            final catFeatures = grouped[cat]!;
            final isOpen = _openCategories.contains(cat);
            final activeCount = catFeatures.where((f) => widget.enabledFeatures.contains(f.id)).length;

            return Column(
              children: [
                // Category header
                InkWell(
                  onTap: () {
                    setState(() {
                      if (isOpen) {
                        _openCategories.remove(cat);
                      } else {
                        _openCategories.add(cat);
                      }
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Row(
                      children: [
                        Icon(
                          _categoryIcons[cat] ?? LucideIcons.circle,
                          size: 14,
                          color: _categoryColors[cat] ?? Colors.grey,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _categoryLabels[cat] ?? cat,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                        Text(
                          ' (${catFeatures.length})',
                          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                        ),
                        const Spacer(),
                        if (activeCount > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.neonGreen.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '$activeCount',
                              style: const TextStyle(color: AppTheme.neonGreen, fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ),
                        const SizedBox(width: 4),
                        Icon(
                          isOpen ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                          size: 16,
                          color: AppTheme.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),

                // Feature cards
                if (isOpen)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Column(
                      children: catFeatures.map((feat) {
                        final isActive = widget.enabledFeatures.contains(feat.id);
                        final isIncompat = incompatible.contains(feat.id);
                        final noteVisible = _showNotes.contains(feat.id);

                        return _buildFeatureCard(feat, isActive, isIncompat, noteVisible);
                      }).toList(),
                    ),
                  ),
              ],
            );
          }),

          const Divider(color: AppTheme.glassBorder),

          // Compiler & License section
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Compiler & License',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _buildDropdown('License', widget.options.license, _licenses, (v) {
                      widget.onOptionsChange(AdvancedFillOptions(
                        license: v,
                        solcVersion: widget.options.solcVersion,
                        optimizerRuns: widget.options.optimizerRuns,
                        natspec: widget.options.natspec,
                      ));
                    })),
                    const SizedBox(width: 12),
                    Expanded(child: _buildDropdown('Solidity', widget.options.solcVersion, _solidityVersions, (v) {
                      widget.onOptionsChange(AdvancedFillOptions(
                        license: widget.options.license,
                        solcVersion: v,
                        optimizerRuns: widget.options.optimizerRuns,
                        natspec: widget.options.natspec,
                      ));
                    })),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Optimizer Runs', style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                          const SizedBox(height: 4),
                          Container(
                            height: 36,
                            decoration: BoxDecoration(
                              color: Colors.black26,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppTheme.glassBorder),
                            ),
                            child: TextField(
                              controller: TextEditingController(text: '${widget.options.optimizerRuns}'),
                              keyboardType: TextInputType.number,
                              style: const TextStyle(color: Colors.white, fontSize: 12),
                              decoration: const InputDecoration(
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                                border: InputBorder.none,
                              ),
                              onChanged: (v) {
                                final runs = int.tryParse(v) ?? 200;
                                widget.onOptionsChange(AdvancedFillOptions(
                                  license: widget.options.license,
                                  solcVersion: widget.options.solcVersion,
                                  optimizerRuns: runs.clamp(1, 10000),
                                  natspec: widget.options.natspec,
                                ));
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: _buildDropdown('NatSpec', widget.options.natspec ? 'Enabled' : 'Disabled', ['Enabled', 'Disabled'], (v) {
                      widget.onOptionsChange(AdvancedFillOptions(
                        license: widget.options.license,
                        solcVersion: widget.options.solcVersion,
                        optimizerRuns: widget.options.optimizerRuns,
                        natspec: v == 'Enabled',
                      ));
                    })),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureCard(FeatureExtension feat, bool isActive, bool isIncompat, bool noteVisible) {
    final gasImpactColor = {
      'none': AppTheme.textSecondary,
      'low': AppTheme.neonGreen,
      'medium': Colors.amber,
      'high': Colors.red,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isActive
            ? AppTheme.neonCyan.withValues(alpha: 0.05)
            : isIncompat
                ? Colors.red.withValues(alpha: 0.03)
                : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isActive
              ? AppTheme.neonCyan.withValues(alpha: 0.3)
              : isIncompat
                  ? Colors.red.withValues(alpha: 0.2)
                  : AppTheme.glassBorder,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Toggle
          SizedBox(
            height: 28,
            child: Switch(
              value: isActive,
              onChanged: isIncompat ? null : (_) => _toggleFeature(feat.id),
              activeColor: AppTheme.neonCyan,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
          const SizedBox(width: 8),

          // Info
          Expanded(
            child: GestureDetector(
              onTap: isIncompat ? null : () => _toggleFeature(feat.id),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          feat.name,
                          style: TextStyle(
                            color: isIncompat ? AppTheme.textSecondary : Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Text(
                        '⛽ ${feat.gasImpact}',
                        style: TextStyle(
                          color: gasImpactColor[feat.gasImpact] ?? AppTheme.textSecondary,
                          fontSize: 10,
                        ),
                      ),
                      if (isIncompat) ...[
                        const SizedBox(width: 6),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(LucideIcons.alertTriangle, size: 10, color: Colors.red.shade300),
                            const SizedBox(width: 2),
                            Text('Incompatible', style: TextStyle(color: Colors.red.shade300, fontSize: 9)),
                          ],
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    feat.description,
                    style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),

                  // Security note (expandable)
                  if (feat.securityNotes != null && isActive) ...[
                    const SizedBox(height: 6),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          if (_showNotes.contains(feat.id)) {
                            _showNotes.remove(feat.id);
                          } else {
                            _showNotes.add(feat.id);
                          }
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.blue.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: Colors.blue.withValues(alpha: 0.2)),
                        ),
                        child: Row(
                          children: [
                            const Icon(LucideIcons.info, size: 11, color: Colors.blue),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                feat.securityNotes!,
                                style: const TextStyle(color: Colors.blue, fontSize: 10),
                                maxLines: noteVisible ? 10 : 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, String value, {Color? valueColor}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10)),
        Text(
          value,
          style: TextStyle(color: valueColor ?? AppTheme.neonCyan, fontWeight: FontWeight.bold, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildDropdown(String label, String value, List<String> items, ValueChanged<String> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
        const SizedBox(height: 4),
        Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.black26,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppTheme.glassBorder),
          ),
          child: DropdownButton<String>(
            value: items.contains(value) ? value : items.first,
            isExpanded: true,
            underline: const SizedBox(),
            dropdownColor: const Color(0xFF1a1a2e),
            style: const TextStyle(color: Colors.white, fontSize: 12),
            icon: const Icon(LucideIcons.chevronDown, size: 14, color: AppTheme.textSecondary),
            items: items.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
            onChanged: (v) {
              if (v != null) onChanged(v);
            },
          ),
        ),
      ],
    );
  }
}
