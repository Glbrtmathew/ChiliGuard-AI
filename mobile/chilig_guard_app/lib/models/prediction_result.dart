double _d(dynamic v) => (v as num?)?.toDouble() ?? 0.0;
int _i(dynamic v) => (v as num?)?.toInt() ?? 0;

List<String> _sl(dynamic v) =>
    (v as List?)?.map((e) => e.toString()).toList() ?? <String>[];

class ClassScore {
  final String label;
  final String displayName;
  final double confidence;
  final bool isHealthy;

  ClassScore({
    required this.label,
    required this.displayName,
    required this.confidence,
    required this.isHealthy,
  });

  factory ClassScore.fromJson(Map<String, dynamic> j) => ClassScore(
        label: j['label']?.toString() ?? '',
        displayName: j['display_name']?.toString() ?? '',
        confidence: _d(j['confidence']),
        isHealthy: j['is_healthy'] == true,
      );
}

class DiseaseInfo {
  final String label;
  final String displayName;
  final double confidence;
  final bool isHealthy;
  final List<ClassScore> topK;
  final List<ClassScore> probabilities;
  final double? diseaseRisk;
  final double? diseaseRiskPercentage;
  final String? assessment;
  final String? assessmentLabel;

  DiseaseInfo({
    required this.label,
    required this.displayName,
    required this.confidence,
    required this.isHealthy,
    required this.topK,
    required this.probabilities,
    required this.diseaseRisk,
    required this.diseaseRiskPercentage,
    required this.assessment,
    required this.assessmentLabel,
  });

  factory DiseaseInfo.fromJson(Map<String, dynamic> j) => DiseaseInfo(
        label: j['label']?.toString() ?? '',
        displayName: j['display_name']?.toString() ?? '',
        confidence: _d(j['confidence']),
        isHealthy: j['is_healthy'] == true,
        topK: ((j['top_k'] as List?) ?? [])
            .map((e) => ClassScore.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        probabilities: ((j['probabilities'] as List?) ?? [])
            .map((e) => ClassScore.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        diseaseRisk: j['disease_risk'] == null ? null : _d(j['disease_risk']),
        diseaseRiskPercentage: j['disease_risk_percentage'] == null
            ? null : _d(j['disease_risk_percentage']),
        assessment: j['assessment']?.toString(),
        assessmentLabel: j['assessment_label']?.toString(),
      );
}

class BBox {
  final double x1;
  final double y1;
  final double x2;
  final double y2;

  BBox(this.x1, this.y1, this.x2, this.y2);

  factory BBox.fromJson(Map<String, dynamic> j) => BBox(
        _d(j['x1']),
        _d(j['y1']),
        _d(j['x2']),
        _d(j['y2']),
      );
}

class Detection {
  final String label;
  final String displayLabel;
  final double confidence;
  final bool isLeaf;
  final BBox bbox;
  final DiseaseInfo? disease;

  Detection({
    required this.label,
    required this.displayLabel,
    required this.confidence,
    required this.isLeaf,
    required this.bbox,
    this.disease,
  });

  factory Detection.fromJson(Map<String, dynamic> j) => Detection(
        label: j['label']?.toString() ?? '',
        displayLabel: j['display_label']?.toString() ?? '',
        confidence: _d(j['confidence']),
        isLeaf: j['is_leaf'] == true,
        bbox: BBox.fromJson(
          Map<String, dynamic>.from(j['bbox']),
        ),
        disease: j['disease'] == null
            ? null
            : DiseaseInfo.fromJson(
                Map<String, dynamic>.from(j['disease']),
              ),
      );
}

class GrowthSummary {
  final String stage;
  final double? stageConfidence;
  final int totalObjects;
  final Map<String, int> counts;

  GrowthSummary({
    required this.stage,
    required this.stageConfidence,
    required this.totalObjects,
    required this.counts,
  });

  factory GrowthSummary.fromJson(Map<String, dynamic> j) =>
      GrowthSummary(
        stage: j['stage']?.toString() ?? '-',
        stageConfidence: j['stage_confidence'] == null
            ? null
            : _d(j['stage_confidence']),
        totalObjects: _i(j['total_objects']),
        counts: ((j['counts'] as Map?) ?? {}).map(
          (k, v) => MapEntry(k.toString(), _i(v)),
        ),
      );
}

class HealthSummary {
  final String status;
  final String statusLabel;
  final int? score;
  final int analyzedCount;
  final int healthyCount;
  final int affectedCount;
  final int uncertainCount;
  final int confidentCount;
  final String analysisMode;
  final DiseaseInfo? primaryDisease;
  final double? diseaseRiskPercentage;
  final int thresholdPercentage;
  final List<ClassScore> classProbabilitySummary;

  HealthSummary({
    required this.status,
    required this.statusLabel,
    required this.score,
    required this.analyzedCount,
    required this.healthyCount,
    required this.affectedCount,
    required this.uncertainCount,
    required this.confidentCount,
    required this.analysisMode,
    required this.primaryDisease,
    required this.diseaseRiskPercentage,
    required this.thresholdPercentage,
    required this.classProbabilitySummary,
  });

  factory HealthSummary.fromJson(Map<String, dynamic> j) {
    final status = j['status']?.toString() ?? 'unknown';

    final defaultLabel = switch (status) {
      'healthy' => 'Sehat',
      'warning' => 'Perlu Pemantauan',
      'critical' => 'Perlu Penanganan',
      _ => 'Belum Dianalisis',
    };

    return HealthSummary(
      status: status,
      statusLabel: j['status_label']?.toString() ?? defaultLabel,
      score: j['score'] == null ? null : _i(j['score']),
      analyzedCount: _i(j['analyzed_count']),
      healthyCount: _i(j['healthy_count']),
      affectedCount: _i(j['affected_count']),
      uncertainCount: _i(j['uncertain_count']),
      confidentCount: _i(j['confident_count']),
      analysisMode: j['analysis_mode']?.toString() ?? 'none',
      primaryDisease: j['primary_disease'] == null
          ? null
          : DiseaseInfo.fromJson(Map<String, dynamic>.from(j['primary_disease'])),
      diseaseRiskPercentage: j['disease_risk_percentage'] == null
          ? null : _d(j['disease_risk_percentage']),
      thresholdPercentage: (j['threshold_percentage'] == null ? 60 : _i(j['threshold_percentage'])).clamp(1, 100).toInt(),
      classProbabilitySummary: ((j['class_probability_summary'] as List?) ?? [])
          .map((e) => ClassScore.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class RecommendationInfo {
  final String title;
  final String severity;
  final String summary;
  final List<String> treatment;
  final List<String> prevention;
  final List<String> growthTips;

  RecommendationInfo({
    required this.title,
    required this.severity,
    required this.summary,
    required this.treatment,
    required this.prevention,
    required this.growthTips,
  });

  factory RecommendationInfo.fromJson(Map<String, dynamic> j) =>
      RecommendationInfo(
        title: j['title']?.toString() ?? '',
        severity: j['severity']?.toString() ?? 'none',
        summary: j['summary']?.toString() ?? '',
        treatment: _sl(j['treatment']),
        prevention: _sl(j['prevention']),
        growthTips: _sl(j['growth_tips']),
      );
}

class PredictionResult {
  final String requestId;
  final DateTime timestamp;
  final int inferenceMs;
  final int imageWidth;
  final int imageHeight;
  final List<Detection> detections;
  final GrowthSummary growth;
  final HealthSummary health;
  final RecommendationInfo recommendation;
  final Map<String, dynamic> raw;

  PredictionResult({
    required this.requestId,
    required this.timestamp,
    required this.inferenceMs,
    required this.imageWidth,
    required this.imageHeight,
    required this.detections,
    required this.growth,
    required this.health,
    required this.recommendation,
    required this.raw,
  });

  factory PredictionResult.fromJson(Map<String, dynamic> j) =>
      PredictionResult(
        requestId: j['request_id']?.toString() ?? '',
        timestamp:
            DateTime.tryParse(j['timestamp']?.toString() ?? '')?.toLocal() ??
                DateTime.now(),
        inferenceMs: _i(j['inference_ms']),
        imageWidth: _i(j['image_width']),
        imageHeight: _i(j['image_height']),
        detections: ((j['detections'] as List?) ?? [])
            .map((e) => Detection.fromJson(
                  Map<String, dynamic>.from(e),
                ))
            .toList(),
        growth: GrowthSummary.fromJson(
          Map<String, dynamic>.from(j['growth']),
        ),
        health: HealthSummary.fromJson(
          Map<String, dynamic>.from(j['health']),
        ),
        recommendation: RecommendationInfo.fromJson(
          Map<String, dynamic>.from(j['recommendation']),
        ),
        raw: j,
      );

  Map<String, dynamic> toJson() => raw;

  double get aspectRatio =>
      (imageWidth > 0 && imageHeight > 0)
          ? imageWidth / imageHeight
          : 4 / 3;
}