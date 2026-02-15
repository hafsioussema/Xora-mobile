import 'dart:math';
import 'package:flutter/material.dart';
import '../../../models/security_audit_model.dart';
import '../../../services/api_service.dart';

class SecurityAuditPanel extends StatefulWidget {
  final String? code;
  final String? contractName;
  final SecurityAuditResult? initialAudit;
  final Function(SecurityAuditResult)? onAuditComplete;
  final bool isExpertMode;

  const SecurityAuditPanel({
    super.key,
    this.code,
    this.contractName,
    this.initialAudit,
    this.onAuditComplete,
    this.isExpertMode = true,
  });

  @override
  State<SecurityAuditPanel> createState() => _SecurityAuditPanelState();
}

class _SecurityAuditPanelState extends State<SecurityAuditPanel>
    with SingleTickerProviderStateMixin {
  SecurityAuditResult? _audit;
  bool _isAuditing = false;
  String? _expandedVulnId;
  late AnimationController _animController;
  late Animation<double> _scoreAnimation;

  @override
  void initState() {
    super.initState();
    _audit = widget.initialAudit;
    _animController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _scoreAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
    if (_audit != null) _animController.forward();
  }

  @override
  void didUpdateWidget(covariant SecurityAuditPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialAudit != null && _audit == null) {
      setState(() => _audit = widget.initialAudit);
      _animController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _runAudit() async {
    if (widget.code == null || widget.code!.isEmpty) return;
    setState(() => _isAuditing = true);
    try {
      final json = await ApiService().auditContract(
        widget.code!,
        contractName: widget.contractName,
      );
      final result = SecurityAuditResult.fromJson(json);
      setState(() => _audit = result);
      _animController.forward(from: 0);
      widget.onAuditComplete?.call(result);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Audit failed: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isAuditing = false);
    }
  }

  Color _scoreColor(int score) {
    if (score >= 80) return const Color(0xFF00E676);
    if (score >= 50) return const Color(0xFFFFAB00);
    return const Color(0xFFFF1744);
  }

  Color _severityColor(String severity) {
    switch (severity) {
      case 'critical':
        return const Color(0xFFFF1744);
      case 'high':
        return const Color(0xFFFF6D00);
      case 'medium':
        return const Color(0xFFFFAB00);
      case 'low':
        return const Color(0xFF00B0FF);
      case 'info':
        return const Color(0xFF69F0AE);
      default:
        return const Color(0xFFFFAB00);
    }
  }

  IconData _badgeIcon(String badge) {
    switch (badge) {
      case 'Safe':
        return Icons.verified_rounded;
      case 'Warning':
        return Icons.warning_amber_rounded;
      case 'Critical':
        return Icons.dangerous_rounded;
      default:
        return Icons.shield_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0F0F23).withOpacity(0.95),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF00E676).withOpacity(0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          if (_isAuditing) _buildLoading(),
          if (_audit != null && !_isAuditing) ...[
            _buildScoreSection(),
            // Expert only details
            if (widget.isExpertMode) ...[
              _buildCategoryGrid(),
              _buildVulnerabilities(),
              if (_audit!.gasOptimizations.isNotEmpty) _buildGasOptimizations(),
              if (_audit!.bestPractices.isNotEmpty) _buildBestPractices(),
            ],
          ],
          if (_audit == null && !_isAuditing) _buildPlaceholder(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Row(
            children: [
              Text('🛡️', style: TextStyle(fontSize: 20)),
              SizedBox(width: 8),
              Text(
                'Security Audit',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          ElevatedButton.icon(
            onPressed: widget.code != null && !_isAuditing ? _runAudit : null,
            icon: _isAuditing
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.black,
                    ),
                  )
                : const Icon(Icons.search, size: 16),
            label: Text(
              _isAuditing
                  ? 'Auditing...'
                  : (_audit != null ? 'Re-Audit' : 'Run Audit'),
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00E676),
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoading() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Column(
          children: [
            CircularProgressIndicator(color: Color(0xFF00E676)),
            SizedBox(height: 16),
            Text(
              'Analyzing contract for vulnerabilities...',
              style: TextStyle(color: Colors.white60, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScoreSection() {
    final audit = _audit!;
    return AnimatedBuilder(
      animation: _scoreAnimation,
      builder: (context, child) {
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.3),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              // Score Ring
              SizedBox(
                width: 100,
                height: 100,
                child: CustomPaint(
                  painter: _ScoreRingPainter(
                    score: (audit.overallScore * _scoreAnimation.value).toInt(),
                    color: _scoreColor(audit.overallScore),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${(audit.overallScore * _scoreAnimation.value).toInt()}',
                          style: TextStyle(
                            color: _scoreColor(audit.overallScore),
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '/100',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.5),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // Badge + Summary
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: _scoreColor(audit.overallScore).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color:
                              _scoreColor(audit.overallScore).withOpacity(0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _badgeIcon(audit.badge),
                            color: _scoreColor(audit.overallScore),
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            audit.badge,
                            style: TextStyle(
                              color: _scoreColor(audit.overallScore),
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      audit.summary,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 12,
                        height: 1.4,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${audit.linesOfCode} lines • ${audit.vulnerabilities.length} issue(s)',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.4),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCategoryGrid() {
    final audit = _audit!;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 1.6,
        children: audit.categories.map((cat) {
          return Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white.withOpacity(0.06)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(cat.icon, style: const TextStyle(fontSize: 18)),
                const SizedBox(height: 2),
                Text(
                  cat.category,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.5),
                    fontSize: 10,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: cat.score / 100,
                    backgroundColor: Colors.white.withOpacity(0.08),
                    color: _scoreColor(cat.score),
                    minHeight: 4,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${cat.score}/100',
                  style: TextStyle(
                    color: _scoreColor(cat.score),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (cat.findings > 0)
                  Text(
                    '${cat.findings} finding(s)',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.4),
                      fontSize: 9,
                    ),
                  ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildVulnerabilities() {
    final vulns = _audit!.vulnerabilities
      ..sort((a, b) {
        const order = {
          'critical': 0,
          'high': 1,
          'medium': 2,
          'low': 3,
          'info': 4
        };
        return (order[a.severity] ?? 5).compareTo(order[b.severity] ?? 5);
      });

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '🔴 Vulnerabilities (${vulns.length})',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          if (vulns.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              alignment: Alignment.center,
              child: Text(
                '✨ No vulnerabilities found!',
                style: TextStyle(
                  color: const Color(0xFF00E676).withOpacity(0.7),
                  fontSize: 14,
                ),
              ),
            )
          else
            ...vulns.map((vuln) => _buildVulnCard(vuln)),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildVulnCard(Vulnerability vuln) {
    final isExpanded = _expandedVulnId == vuln.id;
    return GestureDetector(
      onTap: () => setState(
          () => _expandedVulnId = isExpanded ? null : vuln.id),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.25),
          borderRadius: BorderRadius.circular(10),
          border: Border(
            left: BorderSide(color: _severityColor(vuln.severity), width: 3),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    vuln.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: _severityColor(vuln.severity).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    vuln.severity.toUpperCase(),
                    style: TextStyle(
                      color: _severityColor(vuln.severity),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              vuln.description,
              style: TextStyle(
                color: Colors.white.withOpacity(0.6),
                fontSize: 12,
                height: 1.4,
              ),
              maxLines: isExpanded ? null : 2,
              overflow: isExpanded ? null : TextOverflow.ellipsis,
            ),
            if (isExpanded) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF00E676).withOpacity(0.06),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Fix: ',
                      style: TextStyle(
                        color: const Color(0xFF00E676),
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        vuln.recommendation,
                        style: TextStyle(
                          color: const Color(0xFF00E676).withOpacity(0.8),
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  if (vuln.lineNumbers.isNotEmpty)
                    Text(
                      'Lines: ${vuln.lineNumbers.join(", ")}',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.35),
                        fontSize: 10,
                      ),
                    ),
                  if (vuln.cweId != null) ...[
                    const SizedBox(width: 12),
                    Text(
                      vuln.cweId!,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.35),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildGasOptimizations() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '⛽ Gas Optimizations',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          ..._audit!.gasOptimizations.map(
            (opt) => Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFAB00).withOpacity(0.06),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('⛽ ', style: TextStyle(fontSize: 12)),
                  Expanded(
                    child: Text(
                      opt,
                      style: TextStyle(
                        color: const Color(0xFFFFAB00).withOpacity(0.9),
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildBestPractices() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '✅ Best Practices',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          ..._audit!.bestPractices.map(
            (bp) => Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF00E676).withOpacity(0.06),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('✅ ', style: TextStyle(fontSize: 12)),
                  Expanded(
                    child: Text(
                      bp,
                      style: TextStyle(
                        color: const Color(0xFF00E676).withOpacity(0.9),
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Text(
          'Tap "Run Audit" to analyze your contract\nfor vulnerabilities and gas optimizations.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withOpacity(0.4),
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

/// Custom painter for the score ring
class _ScoreRingPainter extends CustomPainter {
  final int score;
  final Color color;

  _ScoreRingPainter({required this.score, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) / 2 - 6;

    // Background ring
    final bgPaint = Paint()
      ..color = Colors.white.withOpacity(0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;
    canvas.drawCircle(center, radius, bgPaint);

    // Progress ring
    final progressPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    final sweepAngle = (score / 100) * 2 * pi;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ScoreRingPainter oldDelegate) {
    return oldDelegate.score != score || oldDelegate.color != color;
  }
}
