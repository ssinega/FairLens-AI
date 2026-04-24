import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants.dart';
import '../models/audit_model.dart';
import '../models/user_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ─── User ────────────────────────────────────────────────────────────────
  Future<UserModel?> getUser(String uid) async {
    if (uid.isEmpty) return null;
    final doc = await _db.collection(AppConstants.colUsers).doc(uid).get();
    if (!doc.exists) return null;
    return UserModel.fromFirestore(doc);
  }

  Stream<UserModel?> streamUser(String uid) {
    if (uid.isEmpty) return const Stream.empty();
    return _db.collection(AppConstants.colUsers).doc(uid).snapshots().map(
          (doc) => doc.exists ? UserModel.fromFirestore(doc) : null,
        );
  }

  // ─── Audits ──────────────────────────────────────────────────────────────
  Stream<List<AuditModel>> streamUserAudits(String uid) {
    if (uid.isEmpty) return const Stream.empty();
    return _db
        .collection(AppConstants.colAudits)
        .where('userId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(AuditModel.fromFirestore).toList());
  }

  Stream<List<AuditModel>> streamRecentAudits(String uid, {int limit = 5}) {
    if (uid.isEmpty) return const Stream.empty();
    return _db
        .collection(AppConstants.colAudits)
        .where('userId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs.map(AuditModel.fromFirestore).toList());
  }

  Stream<AuditModel?> streamAudit(String auditId) {
    return _db
        .collection(AppConstants.colAudits)
        .doc(auditId)
        .snapshots()
        .map((doc) => doc.exists ? AuditModel.fromFirestore(doc) : null);
  }

  Future<String> createAudit(Map<String, dynamic> data) async {
    final ref = await _db.collection(AppConstants.colAudits).add(data);
    return ref.id;
  }

  Future<void> updateAudit(String auditId, Map<String, dynamic> data) async {
    await _db.collection(AppConstants.colAudits).doc(auditId).update(data);
  }

  // ─── Fairness Credits ────────────────────────────────────────────────────
  Stream<FairnessCreditModel?> streamFairnessCredits(String uid) {
    if (uid.isEmpty) return const Stream.empty();
    return _db
        .collection(AppConstants.colFairnessCredits)
        .doc(uid)
        .snapshots()
        .map((doc) => doc.exists ? FairnessCreditModel.fromFirestore(doc) : null);
  }

  // ─── Global Stats ────────────────────────────────────────────────────────
  Stream<Map<String, dynamic>?> streamGlobalStats() {
    return _db
        .collection(AppConstants.colGlobalStats)
        .doc(AppConstants.globalStatsSummaryDoc)
        .snapshots()
        .map((doc) => doc.exists ? doc.data() : null);
  }

  Future<Map<String, dynamic>?> getGlobalStats() async {
    final doc = await _db
        .collection(AppConstants.colGlobalStats)
        .doc(AppConstants.globalStatsSummaryDoc)
        .get();
    return doc.exists ? doc.data() : null;
  }

  // ─── Realtime Checks ─────────────────────────────────────────────────────
  Stream<List<Map<String, dynamic>>> streamRealtimeChecks(String uid, {int limit = 10}) {
    if (uid.isEmpty) return const Stream.empty();
    return _db
        .collection(AppConstants.colRealtimeChecks)
        .where('userId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs.map((d) => {...d.data(), 'id': d.id}).toList());
  }

  // ─── Enterprise Keys ─────────────────────────────────────────────────────
  Stream<List<Map<String, dynamic>>> streamEnterpriseKeys(String uid) {
    if (uid.isEmpty) return const Stream.empty();
    return _db
        .collection(AppConstants.colEnterpriseKeys)
        .where('userId', isEqualTo: uid)
        .snapshots()
        .map((snap) => snap.docs.map((d) => {...d.data(), 'id': d.id}).toList());
  }

  // ─── User Audit Count ────────────────────────────────────────────────────
  Future<void> incrementAuditCount(String uid) async {
    if (uid.isEmpty) return;
    await _db.collection(AppConstants.colUsers).doc(uid).update({
      'auditCount': FieldValue.increment(1),
    });
  }
}
