class AppConstants {
  // App Info
  static const String appName = 'FairLens AI';
  static const String appVersion = '1.0.0';
  static const String appTagline = 'AI That Audits AI for Fairness';

  // Backend URL — update after Cloud Run deployment
  static const String backendUrl = 'http://localhost:3000';

  // Firestore Collections
  static const String colUsers           = 'users';
  static const String colAudits          = 'audits';
  static const String colFairnessCredits = 'fairnessCredits';
  static const String colGlobalStats     = 'globalStats';
  static const String colRealtimeChecks  = 'realtimeChecks';
  static const String colEnterpriseKeys  = 'enterpriseKeys';

  // Global Stats document ID
  static const String globalStatsSummaryDoc = 'summary';

  // Audit statuses
  static const String statusProcessing = 'processing';
  static const String statusComplete   = 'complete';
  static const String statusFailed     = 'failed';

  // Industry templates
  static const String industryHiring     = 'hiring';
  static const String industryLoan       = 'loan';
  static const String industryHealthcare = 'healthcare';
  static const String industryCustom     = 'custom';

  // Risk levels
  static const String riskLow    = 'LOW';
  static const String riskMedium = 'MEDIUM';
  static const String riskHigh   = 'HIGH';

  // Credit score thresholds
  static const int creditExcellentMin = 800;
  static const int creditGoodMin      = 700;
  static const int creditRiskyMin     = 600;
  static const int creditMin          = 300;
  static const int creditMax          = 900;

  // Storage paths
  static const String storageDatasetsPrefix = 'datasets';

  // Polling interval for report status
  static const int pollIntervalSeconds = 3;

  // Max file size in bytes (50MB)
  static const int maxFileSizeBytes = 50 * 1024 * 1024;
}
