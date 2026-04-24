/**
 * rateLimiter.js — Rate limiting middleware
 */
const rateLimit = require('express-rate-limit');

const enterpriseLimiter = rateLimit({
  windowMs: 60 * 1000, // 1 minute
  max: 60,
  standardHeaders: true,
  legacyHeaders: false,
  message: { error: 'Rate limit exceeded. Max 60 requests/minute on free tier.' },
});

const generalLimiter = rateLimit({
  windowMs: 60 * 1000,
  max: 100,
  message: { error: 'Too many requests. Please try again later.' },
});

module.exports = { enterpriseLimiter, generalLimiter };
