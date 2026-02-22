/// Model for Security Audit result
class SecurityAuditResult {
  final int overallScore;
  final String badge; // 'Safe', 'Warning', 'Critical'
  final String badgeColor;
  final List<CategoryScore> categories;
  final List<Vulnerability> vulnerabilities;
  final List<String> gasOptimizations;
  final List<String> bestPractices;
  final String summary;
  final String auditedAt;
  final String? contractName;
  final int linesOfCode;

  SecurityAuditResult({
    required this.overallScore,
    required this.badge,
    required this.badgeColor,
    required this.categories,
    required this.vulnerabilities,
    required this.gasOptimizations,
    required this.bestPractices,
    required this.summary,
    required this.auditedAt,
    this.contractName,
    required this.linesOfCode,
  });

  factory SecurityAuditResult.fromJson(Map<String, dynamic> json) {
    return SecurityAuditResult(
      overallScore: (json['overallScore'] as num?)?.toInt() ?? 0,
      badge: json['badge'] as String? ?? 'Warning',
      badgeColor: json['badgeColor'] as String? ?? '#ffffff',
      categories: (json['categories'] as List<dynamic>?)
              ?.map((e) => CategoryScore.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      vulnerabilities: (json['vulnerabilities'] as List<dynamic>?)
              ?.map((e) => Vulnerability.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      gasOptimizations: (json['gasOptimizations'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      bestPractices: (json['bestPractices'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      summary: json['summary'] as String? ?? '',
      auditedAt: json['auditedAt'] as String? ?? DateTime.now().toIso8601String(),
      contractName: json['contractName'] as String?,
      linesOfCode: (json['linesOfCode'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'overallScore': overallScore,
        'badge': badge,
        'badgeColor': badgeColor,
        'categories': categories.map((c) => c.toJson()).toList(),
        'vulnerabilities': vulnerabilities.map((v) => v.toJson()).toList(),
        'gasOptimizations': gasOptimizations,
        'bestPractices': bestPractices,
        'summary': summary,
        'auditedAt': auditedAt,
        'contractName': contractName,
        'linesOfCode': linesOfCode,
      };
}

class CategoryScore {
  final String category;
  final int score;
  final int maxScore;
  final int findings;
  final String icon;

  CategoryScore({
    required this.category,
    required this.score,
    required this.maxScore,
    required this.findings,
    required this.icon,
  });

  factory CategoryScore.fromJson(Map<String, dynamic> json) {
    return CategoryScore(
      category: json['category'] as String? ?? '',
      score: (json['score'] as num?)?.toInt() ?? 100,
      maxScore: (json['maxScore'] as num?)?.toInt() ?? 100,
      findings: (json['findings'] as num?)?.toInt() ?? 0,
      icon: json['icon'] as String? ?? '🔍',
    );
  }

  Map<String, dynamic> toJson() => {
        'category': category,
        'score': score,
        'maxScore': maxScore,
        'findings': findings,
        'icon': icon,
      };
}

class Vulnerability {
  final String id;
  final String category;
  final String severity; // critical, high, medium, low, info
  final String title;
  final String description;
  final List<int> lineNumbers;
  final String recommendation;
  final String? cweId;

  Vulnerability({
    required this.id,
    required this.category,
    required this.severity,
    required this.title,
    required this.description,
    required this.lineNumbers,
    required this.recommendation,
    this.cweId,
  });

  factory Vulnerability.fromJson(Map<String, dynamic> json) {
    return Vulnerability(
      id: json['id'] as String? ?? '',
      category: json['category'] as String? ?? 'other',
      severity: json['severity'] as String? ?? 'medium',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      lineNumbers: (json['lineNumbers'] as List<dynamic>?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          [],
      recommendation: json['recommendation'] as String? ?? '',
      cweId: json['cweId'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'severity': severity,
        'title': title,
        'description': description,
        'lineNumbers': lineNumbers,
        'recommendation': recommendation,
        'cweId': cweId,
      };
}
