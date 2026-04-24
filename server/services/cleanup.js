/**
 * cleanup.js — Auto-delete old audit CSV data from Firestore after 24 hours.
 * No Firebase Storage needed (Spark plan compatible).
 */
const cron = require('node-cron');
const admin = require('firebase-admin');

function startCleanupJob() {
  // Run every hour — delete csvBase64 field from audits older than 24 hours
  cron.schedule('0 * * * *', async () => {
    console.log('[Cleanup] Running 24hr Firestore CSV data cleanup...');
    try {
      const db = admin.firestore();
      const cutoff = admin.firestore.Timestamp.fromDate(
        new Date(Date.now() - 24 * 60 * 60 * 1000)
      );

      const snapshot = await db
        .collection('audits')
        .where('createdAt', '<', cutoff)
        .get();

      let cleaned = 0;
      const batch = db.batch();
      for (const doc of snapshot.docs) {
        if (doc.data().status === 'complete' && doc.data().csvBase64) {
          batch.update(doc.ref, { csvBase64: admin.firestore.FieldValue.delete() });
          cleaned++;
        }
      }
      if (cleaned > 0) await batch.commit();
      console.log(`[Cleanup] Done. Cleared CSV data from ${cleaned} old audits.`);
    } catch (e) {
      console.error('[Cleanup] Error:', e.message);
    }
  });
  console.log('[Cleanup] 24hr CSV auto-cleanup job scheduled.');
}

module.exports = { startCleanupJob };
