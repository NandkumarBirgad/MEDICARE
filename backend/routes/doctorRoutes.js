const express = require('express');
const router = express.Router();
const {
  registerDoctor,
  loginDoctor,
  getDoctorProfile,
  updateDoctorProfile,
  getVerifiedDoctors
} = require('../controllers/doctorController.js');
const { authenticateDoctor } = require('../middlewares/authMiddleware.js');

router.post('/register', registerDoctor);
router.post('/login', loginDoctor);
router.get('/verified', getVerifiedDoctors); 

router.get('/profile', authenticateDoctor, getDoctorProfile);
router.put('/profile', authenticateDoctor, updateDoctorProfile);

module.exports = router;