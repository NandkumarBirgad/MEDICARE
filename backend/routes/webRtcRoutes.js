const express = require('express');
const router = express.Router();
const twilio = require('twilio');
const { authenticateToken } = require('../middlewares/authMiddleware.js');

const accountSid = process.env.TWILIO_ACCOUNT_SID;
const authToken = process.env.TWILIO_AUTH_TOKEN;
const client = twilio(accountSid, authToken);

router.get('/ice-servers', authenticateToken, async (req, res) => {
  try {
    const token = await client.tokens.create();
    res.json({
      success: true,
      iceServers: token.iceServers
    });
  } catch (error) {
    console.error('Error generating ICE servers:', error);
    res.status(500).json({ success: false, message: 'Failed to generate ICE servers' });
  }
});

module.exports = router;
