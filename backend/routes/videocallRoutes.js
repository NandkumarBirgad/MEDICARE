const express = require('express');
const router = express.Router();
const { authenticateToken } = require('../middlewares/authMiddleware.js');
const videoCallService = require('../services/videoCallService.js');
const doctorMatchingService = require('../services/doctorMatchingService.js');

// Find nearest available doctor
router.post('/find-doctor', authenticateToken, async (req, res) => {
  try {
    const { latitude, longitude, specialization, maxDistance } = req.body;

    if (!latitude || !longitude) {
      return res.status(400).json({ error: 'Patient location is required' });
    }

    const result = await doctorMatchingService.findNearestAvailableDoctor(
      { latitude, longitude },
      specialization,
      maxDistance || 50
    );

    res.json(result);
  } catch (error) {
    console.error('Error finding doctor:', error);
    res.status(500).json({ error: 'Failed to find available doctor' });
  }
});

// Initiate a video call with a doctor
router.post('/initiate', authenticateToken, async (req, res) => {
  try {
    const { doctorId, patientLocation } = req.body;
    const patientId = req.user.id;

    if (req.user.userType !== 'patient') {
      return res.status(403).json({ error: 'Only patients can initiate calls' });
    }

    if (!doctorId) {
      return res.status(400).json({ error: 'Doctor ID is required' });
    }

    // Create consultation
    const consultation = await videoCallService.createConsultation(
      patientId,
      doctorId,
      'video'
    );

    // Initiate video call
    const videoCall = await videoCallService.initiateVideoCall(
      consultation.consultationId,
      patientId,
      doctorId,
      'patient'
    );

    // Notify the doctor via socket (handled in server.js)
    req.app.locals.signalingHandler.notifyUser(doctorId, 'incoming-call', {
      videoCallId: videoCall.videoCallId,
      roomId: videoCall.roomId,
      patientId,
      consultationId: consultation.consultationId
    });

    res.json({
      success: true,
      consultationId: consultation.consultationId,
      videoCallId: videoCall.videoCallId,
      roomId: videoCall.roomId,
      message: 'Video call initiated successfully'
    });
  } catch (error) {
    console.error('Error initiating video call:', error);
    res.status(500).json({ error: 'Failed to initiate video call' });
  }
});

// Accept incoming call (for doctors)
router.post('/accept/:videoCallId', authenticateToken, async (req, res) => {
  try {
    const { videoCallId } = req.params;

    if (req.user.userType !== 'doctor') {
      return res.status(403).json({ error: 'Only doctors can accept calls' });
    }

    // Get call details
    const callDetails = await videoCallService.getCallDetails(videoCallId);

    if (!callDetails.success) {
      return res.status(404).json({ error: 'Call not found' });
    }

    if (callDetails.call.doctor_id !== req.user.id) {
      return res.status(403).json({ error: 'Unauthorized' });
    }

    // Update call status to ringing
    await videoCallService.updateCallStatus(videoCallId, 'ringing');

    // Notify patient that doctor accepted
    req.app.locals.signalingHandler.notifyUser(
      callDetails.call.patient_id,
      'call-accepted',
      {
        videoCallId,
        roomId: callDetails.call.room_id,
        doctorName: callDetails.call.doctor_name
      }
    );

    res.json({
      success: true,
      roomId: callDetails.call.room_id,
      message: 'Call accepted'
    });
  } catch (error) {
    console.error('Error accepting call:', error);
    res.status(500).json({ error: 'Failed to accept call' });
  }
});

router.post('/reject/:videoCallId', authenticateToken, async (req, res) => {
  try {
    const { videoCallId } = req.params;
    const { reason } = req.body;

    const callDetails = await videoCallService.getCallDetails(videoCallId);

    if (!callDetails.success) {
      return res.status(404).json({ error: 'Call not found' });
    }

    await videoCallService.updateCallStatus(videoCallId, 'rejected', {
      disconnect_reason: reason || 'Call rejected'
    });

    // Notify the other party
    const otherUserId = req.user.userType === 'doctor' 
      ? callDetails.call.patient_id 
      : callDetails.call.doctor_id;

    req.app.locals.signalingHandler.notifyUser(otherUserId, 'call-rejected', {
      videoCallId,
      rejectedBy: req.user.id,
      reason
    });

    res.json({ success: true, message: 'Call rejected' });
  } catch (error) {
    console.error('Error rejecting call:', error);
    res.status(500).json({ error: 'Failed to reject call' });
  }
});

// Get call history
router.get('/history', authenticateToken, async (req, res) => {
  try {
    const { limit = 20 } = req.query;
    
    const history = await videoCallService.getCallHistory(
      req.user.id,
      req.user.userType,
      parseInt(limit)
    );

    res.json(history);
  } catch (error) {
    console.error('Error getting call history:', error);
    res.status(500).json({ error: 'Failed to retrieve call history' });
  }
});

// Get specific call details
router.get('/:videoCallId', authenticateToken, async (req, res) => {
  try {
    const { videoCallId } = req.params;
    
    const callDetails = await videoCallService.getCallDetails(videoCallId);

    if (!callDetails.success) {
      return res.status(404).json({ error: 'Call not found' });
    }

    // Check authorization
    if (
      (req.user.userType === 'patient' && callDetails.call.patient_id !== req.user.id) ||
      (req.user.userType === 'doctor' && callDetails.call.doctor_id !== req.user.id)
    ) {
      return res.status(403).json({ error: 'Unauthorized' });
    }

    res.json(callDetails);
  } catch (error) {
    console.error('Error getting call details:', error);
    res.status(500).json({ error: 'Failed to retrieve call details' });
  }
});

// Update doctor availability
router.patch('/availability', authenticateToken, async (req, res) => {
  try {
    if (req.user.userType !== 'doctor') {
      return res.status(403).json({ error: 'Only doctors can update availability' });
    }

    const { isAvailable } = req.body;

    if (typeof isAvailable !== 'boolean') {
      return res.status(400).json({ error: 'isAvailable must be a boolean' });
    }

    await doctorMatchingService.updateDoctorAvailability(req.user.id, isAvailable);

    res.json({
      success: true,
      message: `Availability updated to ${isAvailable ? 'available' : 'unavailable'}`
    });
  } catch (error) {
    console.error('Error updating availability:', error);
    res.status(500).json({ error: 'Failed to update availability' });
  }
});

module.exports = router;