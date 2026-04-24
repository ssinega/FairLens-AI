/**
 * apiKeyAuth.js — Enterprise API key validation middleware
 */
const admin = require('firebase-admin');

const apiKeyAuth = async (req, res, next) => {
  const apiKey = req.headers['x-api-key'];
  if (!apiKey) {
    return res.status(401).json({ error: 'API key required. Include x-api-key header.' });
  }
  try {
    const snapshot = await admin.firestore()
      .collection('enterpriseKeys')
      .where('key', '==', apiKey)
      .where('active', '==', true)
      .get();

    if (snapshot.empty) {
      return res.status(403).json({ error: 'Invalid or inactive API key.' });
    }

    // Increment request count
    const docRef = snapshot.docs[0].ref;
    await docRef.update({ requestCount: admin.firestore.FieldValue.increment(1) });

    req.enterpriseClient = snapshot.docs[0].data();
    next();
  } catch (e) {
    console.error('apiKeyAuth error:', e.message);
    return res.status(500).json({ error: 'Authentication error.' });
  }
};

module.exports = { apiKeyAuth };
