const express = require('express');
const router = express.Router();
const {
  registerPharmacist,
  loginPharmacist,
  getPharmacistProfile,
  updatePharmacistProfile,
  getVerifiedPharmacies
} = require('../controllers/pharmacistController.js');
const { authenticatePharmacist } = require('../middlewares/authMiddleware.js');

router.post('/register', registerPharmacist);
router.post('/login', loginPharmacist);
router.get('/verified', getVerifiedPharmacies);
router.get('/profile', authenticatePharmacist, getPharmacistProfile);
router.put('/profile', authenticatePharmacist, updatePharmacistProfile);

module.exports = router;