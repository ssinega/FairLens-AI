import 'package:cloud_firestore/cloud_firestore.dart';

class MetricResult {
  final double value;
  final bool passed;
  final String name;
  final double threshold;

  MetricResult({
    required this.value,
    required this.passed,
    required this.name,
    required this.threshold,
  });

  factory MetricResult.fromMap(Map<String, dynamic> map) {
    return MetricResult(
      value: (map['value'] ?? 0).toDouble(),
      passed: map['passed'] ?? false,
      name: map['name'] ?? '',
      threshold: (map['threshold'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toMap() => {
    'value': value,
    'passed': passed,
    'name': name,
    'threshold': threshold,
  };
}

class BiasFlag {
  final String attribute;
  final String severity;
  final String affectedGroup;
  final double disparity;
  final String description;
  final String recommendation;

  BiasFlag({
    required this.attribute,
    required this.severity,
    required this.affectedGroup,
    required this.disparity,
    required this.description,
    required this.recommendation,
  });

  factory BiasFlag.fromMap(Map<String, dynamic> map) {
    return BiasFlag(
      attribute:      map['attribute'] ?? '',
      severity:       map['severity'] ?? 'MEDIUM',
      affectedGroup:  map['affectedGroup'] ?? '',
      disparity:      (map['disparity'] ?? 0).toDouble(),
      description:    map['description'] ?? '',
      recommendation: map['recommendation'] ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
    'attribute':      attribute,
    'severity':       severity,
    'affectedGroup':  affectedGroup,
    'disparity':      disparity,
    'description':    description,
    'recommendation': recommendation,
  };
}

class SmartRecommendation {
  final String feature;
  final String action;
  final String expectedImpact;

  SmartRecommendation({
    required this.feature,
    required this.action,
    required this.expectedImpact,
  });

  factory SmartRecommendation.fromMap(Map<String, dynamic> map) {
    return SmartRecommendation(
      feature:        map['feature'] ?? '',
      action:         map['action'] ?? '',
      expectedImpact: map['expectedImpact'] ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
    'feature':        feature,
    'action':         action,
    'expectedImpact': expectedImpact,
  };
}

class RemediationStrategy {
  final String title;
  final String description;
  final String expectedImprovement;

  RemediationStrategy({
    required this.title,
    required this.description,
    required this.expectedImprovement,
  });

  factory RemediationStrategy.fromMap(Map<String, dynamic> map) {
    return RemediationStrategy(
      title:               map['title'] ?? '',
      description:         map['description'] ?? '',
      expectedImprovement: map['expectedImprovement'] ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
    'title':               title,
    'description':         description,
    'expectedImprovement': expectedImprovement,
  };
}

class BenchmarkComparison {
  final double userScore;
  final double globalAverage;
  final double percentileRank;
  final String message;

  BenchmarkComparison({
    required this.userScore,
    required this.globalAverage,
    required this.percentileRank,
    required this.message,
  });

  factory BenchmarkComparison.fromMap(Map<String, dynamic> map) {
    return BenchmarkComparison(
      userScore:      (map['userScore'] ?? 0).toDouble(),
      globalAverage:  (map['globalAverage'] ?? 0).toDouble(),
      percentileRank: (map['percentileRank'] ?? 0).toDouble(),
      message:        map['message'] ?? '',
    );
  }
}

class ExplainabilityComparison {
  final String comparison;
  final String mostImprovedFeature;
  final String remainingRiskFeature;

  ExplainabilityComparison({
    required this.comparison,
    required this.mostImprovedFeature,
    required this.remainingRiskFeature,
  });

  factory ExplainabilityComparison.fromMap(Map<String, dynamic> map) {
    return ExplainabilityComparison(
      comparison:           map['comparison'] ?? '',
      mostImprovedFeature:  map['mostImprovedFeature'] ?? '',
      remainingRiskFeature: map['remainingRiskFeature'] ?? '',
    );
  }
}

class AuditModel {
  final String id;
  final String userId;
  final String datasetName;
  final DateTime? uploadedAt;
  final String targetColumn;
  final List<String> sensitiveColumns;
  final String industryTemplate;
  final String? filePath;
  final String status;
  final double? fairnessScore;
  final String? grade;
  final String? riskLevel;
  final int? fairnessCreditScore;
  final String? creditClassification;
  final double? percentileRank;
  final Map<String, MetricResult>? metricsResults;
  final List<BiasFlag>? biasFlags;
  final List<SmartRecommendation>? smartRecommendations;
  final List<RemediationStrategy>? remediationStrategies;
  final Map<String, double>? featureImportance;
  final Map<String, double>? beforeFeatureImportance;
  final Map<String, double>? afterFeatureImportance;
  final ExplainabilityComparison? explainabilityComparison;
  final String? geminiExplanation;
  final String? creditScoreRationale;
  final BenchmarkComparison? benchmarkComparison;
  final double? improvedScore;
  final String? improvedGrade;
  final int? improvedCreditScore;
  final String? fixedFilePath;
  final DateTime? createdAt;
  final DateTime? completedAt;

  AuditModel({
    required this.id,
    required this.userId,
    required this.datasetName,
    this.uploadedAt,
    required this.targetColumn,
    required this.sensitiveColumns,
    required this.industryTemplate,
    this.filePath,
    required this.status,
    this.fairnessScore,
    this.grade,
    this.riskLevel,
    this.fairnessCreditScore,
    this.creditClassification,
    this.percentileRank,
    this.metricsResults,
    this.biasFlags,
    this.smartRecommendations,
    this.remediationStrategies,
    this.featureImportance,
    this.beforeFeatureImportance,
    this.afterFeatureImportance,
    this.explainabilityComparison,
    this.geminiExplanation,
    this.creditScoreRationale,
    this.benchmarkComparison,
    this.improvedScore,
    this.improvedGrade,
    this.improvedCreditScore,
    this.fixedFilePath,
    this.createdAt,
    this.completedAt,
  });

  factory AuditModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    Map<String, MetricResult>? metrics;
    if (data['metricsResults'] is Map) {
      final raw = data['metricsResults'] as Map<String, dynamic>;
      metrics = raw.map((k, v) => MapEntry(k, MetricResult.fromMap(v as Map<String, dynamic>)));
    }

    List<BiasFlag>? flags;
    if (data['biasFlags'] is List) {
      flags = (data['biasFlags'] as List)
          .map((e) => BiasFlag.fromMap(e as Map<String, dynamic>))
          .toList();
    }

    List<SmartRecommendation>? recs;
    if (data['smartRecommendations'] is List) {
      recs = (data['smartRecommendations'] as List)
          .map((e) => SmartRecommendation.fromMap(e as Map<String, dynamic>))
          .toList();
    }

    List<RemediationStrategy>? strategies;
    if (data['remediationStrategies'] is List) {
      strategies = (data['remediationStrategies'] as List)
          .map((e) => RemediationStrategy.fromMap(e as Map<String, dynamic>))
          .toList();
    }

    Map<String, double>? featureImp;
    if (data['featureImportance'] is Map) {
      featureImp = (data['featureImportance'] as Map<String, dynamic>)
          .map((k, v) => MapEntry(k, (v ?? 0).toDouble()));
    }

    Map<String, double>? beforeImp;
    if (data['beforeFeatureImportance'] is Map) {
      beforeImp = (data['beforeFeatureImportance'] as Map<String, dynamic>)
          .map((k, v) => MapEntry(k, (v ?? 0).toDouble()));
    }

    Map<String, double>? afterImp;
    if (data['afterFeatureImportance'] is Map) {
      afterImp = (data['afterFeatureImportance'] as Map<String, dynamic>)
          .map((k, v) => MapEntry(k, (v ?? 0).toDouble()));
    }

    ExplainabilityComparison? explComp;
    if (data['explainabilityComparison'] is Map) {
      explComp = ExplainabilityComparison.fromMap(
          data['explainabilityComparison'] as Map<String, dynamic>);
    }

    BenchmarkComparison? benchmark;
    if (data['benchmarkComparison'] is Map) {
      benchmark = BenchmarkComparison.fromMap(
          data['benchmarkComparison'] as Map<String, dynamic>);
    }

    return AuditModel(
      id:                    doc.id,
      userId:                data['userId'] ?? '',
      datasetName:           data['datasetName'] ?? '',
      uploadedAt:            (data['uploadedAt'] as Timestamp?)?.toDate(),
      targetColumn:          data['targetColumn'] ?? '',
      sensitiveColumns:      List<String>.from(data['sensitiveColumns'] ?? []),
      industryTemplate:      data['industryTemplate'] ?? 'custom',
      filePath:              data['filePath'],
      status:                data['status'] ?? 'processing',
      fairnessScore:         (data['fairnessScore'] as num?)?.toDouble(),
      grade:                 data['grade'],
      riskLevel:             data['riskLevel'],
      fairnessCreditScore:   data['fairnessCreditScore'] as int?,
      creditClassification:  data['creditClassification'],
      percentileRank:        (data['percentileRank'] as num?)?.toDouble(),
      metricsResults:        metrics,
      biasFlags:             flags,
      smartRecommendations:  recs,
      remediationStrategies: strategies,
      featureImportance:     featureImp,
      beforeFeatureImportance: beforeImp,
      afterFeatureImportance:  afterImp,
      explainabilityComparison: explComp,
      geminiExplanation:     data['geminiExplanation'],
      creditScoreRationale:  data['creditScoreRationale'],
      benchmarkComparison:   benchmark,
      improvedScore:         (data['improvedScore'] as num?)?.toDouble(),
      improvedGrade:         data['improvedGrade'],
      improvedCreditScore:   data['improvedCreditScore'] as int?,
      fixedFilePath:         data['fixedFilePath'],
      createdAt:             (data['createdAt'] as Timestamp?)?.toDate(),
      completedAt:           (data['completedAt'] as Timestamp?)?.toDate(),
    );
  }

  String get industryIcon {
    switch (industryTemplate) {
      case 'hiring':     return '🏢';
      case 'loan':       return '🏦';
      case 'healthcare': return '🏥';
      default:           return '📁';
    }
  }

  String get industryLabel {
    switch (industryTemplate) {
      case 'hiring':     return 'Hiring';
      case 'loan':       return 'Loan';
      case 'healthcare': return 'Healthcare';
      default:           return 'Custom';
    }
  }
}
