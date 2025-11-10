const express = require('express');
const router = express.Router();
const {
  registerPatient,
  loginPatient,
  getPatientProfile,
  updatePatientProfile
} = require('../controllers/patientController.js');
const { authenticatePatient } = require('../middlewares/authMiddleware.js');

router.post('/register', registerPatient);
router.post('/login', loginPatient);

router.get('/profile', authenticatePatient, getPatientProfile);
router.put('/profile', authenticatePatient, updatePatientProfile);

module.exports = router;