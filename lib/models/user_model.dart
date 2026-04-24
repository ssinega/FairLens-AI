import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String email;
  final String displayName;
  final String? photoUrl;
  final DateTime? createdAt;
  final int auditCount;
  final String plan;

  UserModel({
    required this.uid,
    required this.email,
    required this.displayName,
    this.photoUrl,
    this.createdAt,
    this.auditCount = 0,
    this.plan = 'free',
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid:          doc.id,
      email:        data['email'] ?? '',
      displayName:  data['displayName'] ?? '',
      photoUrl:     data['photoUrl'],
      createdAt:    (data['createdAt'] as Timestamp?)?.toDate(),
      auditCount:   data['auditCount'] ?? 0,
      plan:         data['plan'] ?? 'free',
    );
  }

  Map<String, dynamic> toMap() => {
    'email':       email,
    'displayName': displayName,
    'photoUrl':    photoUrl,
    'auditCount':  auditCount,
    'plan':        plan,
  };
}

class CreditScoreHistory {
  final String auditId;
  final int score;
  final DateTime date;

  CreditScoreHistory({
    required this.auditId,
    required this.score,
    required this.date,
  });

  factory CreditScoreHistory.fromMap(Map<String, dynamic> map) {
    return CreditScoreHistory(
      auditId: map['auditId'] ?? '',
      score:   map['score'] ?? 300,
      date:    (map['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class FairnessCreditModel {
  final String userId;
  final int currentCreditScore;
  final List<CreditScoreHistory> creditHistory;
  final double percentileRank;
  final DateTime? lastUpdated;

  FairnessCreditModel({
    required this.userId,
    required this.currentCreditScore,
    required this.creditHistory,
    required this.percentileRank,
    this.lastUpdated,
  });

  factory FairnessCreditModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final history = data['creditHistory'] is List
        ? (data['creditHistory'] as List)
            .map((e) => CreditScoreHistory.fromMap(e as Map<String, dynamic>))
            .toList()
        : <CreditScoreHistory>[];

    return FairnessCreditModel(
      userId:             doc.id,
      currentCreditScore: data['currentCreditScore'] ?? 300,
      creditHistory:      history,
      percentileRank:     (data['percentileRank'] as num?)?.toDouble() ?? 0,
      lastUpdated:        (data['lastUpdated'] as Timestamp?)?.toDate(),
    );
  }

  String get classification {
    if (currentCreditScore >= 800) return 'Excellent — Highly Fair AI';
    if (currentCreditScore >= 700) return 'Good — Mostly Fair';
    if (currentCreditScore >= 600) return 'Risky — Bias Detected';
    return 'High Bias Risk — Immediate Action Required';
  }
}
