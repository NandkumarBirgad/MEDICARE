const db = require('../config/database');
const { v4: uuidv4 } = require('uuid');

class VideoCallService {

  async createConsultation(patientId, doctorId, consultationType = 'video') {
    try {
      const [result] = await db.query(
        `INSERT INTO consultations 
        (patient_id, doctor_id, consultation_date, consultation_type, status) 
        VALUES (?, ?, NOW(), ?, 'scheduled')`,
        [patientId, doctorId, consultationType]
      );
      
      return {
        success: true,
        consultationId: result.insertId
      };
    } catch (error) {
      console.error('Error creating consultation:', error);
      throw error;
    }
  }

  async initiateVideoCall(consultationId, patientId, doctorId, initiatedBy = 'patient') {
    try {
      const roomId = uuidv4();
      
      const [result] = await db.query(
        `INSERT INTO video_calls 
        (consultation_id, patient_id, doctor_id, room_id, call_status, initiated_by) 
        VALUES (?, ?, ?, ?, 'initiated', ?)`,
        [consultationId, patientId, doctorId, roomId, initiatedBy]
      );

      // Log the call event
      await this.logCallEvent(result.insertId, 'call_initiated', {
        initiatedBy,
        timestamp: new Date()
      });

      return {
        success: true,
        videoCallId: result.insertId,
        roomId
      };
    } catch (error) {
      console.error('Error initiating video call:', error);
      throw error;
    }
  }

  async updateCallStatus(videoCallId, status, additionalData = {}) {
    try {
      let updateQuery = 'UPDATE video_calls SET call_status = ?';
      const params = [status];

      if (status === 'connected' && !additionalData.started_at) {
        updateQuery += ', started_at = NOW()';
      }

      if (status === 'ended') {
        updateQuery += ', ended_at = NOW()';
        if (additionalData.disconnect_reason) {
          updateQuery += ', disconnect_reason = ?';
          params.push(additionalData.disconnect_reason);
        }
      }

      updateQuery += ' WHERE id = ?';
      params.push(videoCallId);

      await db.query(updateQuery, params);

      // Calculate duration if call ended
      if (status === 'ended') {
        await this.calculateCallDuration(videoCallId);
      }

      // Log the status change
      await this.logCallEvent(videoCallId, `call_${status}`, {
        timestamp: new Date(),
        ...additionalData
      });

      return { success: true };
    } catch (error) {
      console.error('Error updating call status:', error);
      throw error;
    }
  }

  async recordParticipantJoin(videoCallId, userId, userType) {
    try {
      await db.query(
        `INSERT INTO call_participants 
        (video_call_id, user_id, user_type, joined_at) 
        VALUES (?, ?, ?, NOW())`,
        [videoCallId, userId, userType]
      );

      // Update join timestamp in video_calls table
      const columnName = userType === 'patient' ? 'patient_joined_at' : 'doctor_joined_at';
      await db.query(
        `UPDATE video_calls SET ${columnName} = NOW() WHERE id = ?`,
        [videoCallId]
      );

      return { success: true };
    } catch (error) {
      console.error('Error recording participant join:', error);
      throw error;
    }
  }

  async recordParticipantLeave(videoCallId, userId, userType) {
    try {
      await db.query(
        `UPDATE call_participants 
        SET left_at = NOW() 
        WHERE video_call_id = ? AND user_id = ? AND user_type = ? AND left_at IS NULL`,
        [videoCallId, userId, userType]
      );

      return { success: true };
    } catch (error) {
      console.error('Error recording participant leave:', error);
      throw error;
    }
  }

  async calculateCallDuration(videoCallId) {
    try {
      await db.query(
        `UPDATE video_calls 
        SET duration_seconds = TIMESTAMPDIFF(SECOND, started_at, ended_at) 
        WHERE id = ? AND started_at IS NOT NULL AND ended_at IS NOT NULL`,
        [videoCallId]
      );
    } catch (error) {
      console.error('Error calculating call duration:', error);
    }
  }

  async logCallEvent(videoCallId, eventType, eventData) {
    try {
      await db.query(
        `INSERT INTO call_events (video_call_id, event_type, event_data) 
        VALUES (?, ?, ?)`,
        [videoCallId, eventType, JSON.stringify(eventData)]
      );
    } catch (error) {
      console.error('Error logging call event:', error);
    }
  }

  async getCallHistory(userId, userType, limit = 20) {
    try {
      const userColumn = userType === 'patient' ? 'patient_id' : 'doctor_id';
      const otherColumn = userType === 'patient' ? 'doctor_id' : 'patient_id';
      const otherTable = userType === 'patient' ? 'doctors' : 'patients';

      const [calls] = await db.query(
        `SELECT 
          vc.id,
          vc.room_id,
          vc.call_status,
          vc.started_at,
          vc.ended_at,
          vc.duration_seconds,
          vc.created_at,
          u.name as other_party_name,
          u.email as other_party_email,
          c.symptoms,
          c.diagnosis
        FROM video_calls vc
        JOIN ${otherTable} u ON vc.${otherColumn} = u.id
        LEFT JOIN consultations c ON vc.consultation_id = c.id
        WHERE vc.${userColumn} = ?
        ORDER BY vc.created_at DESC
        LIMIT ?`,
        [userId, limit]
      );

      return {
        success: true,
        calls
      };
    } catch (error) {
      console.error('Error getting call history:', error);
      throw error;
    }
  }

  async getCallDetails(videoCallId) {
    try {
      const [calls] = await db.query(
        `SELECT 
          vc.*,
          p.name as patient_name,
          p.email as patient_email,
          d.name as doctor_name,
          d.email as doctor_email,
          d.specialization,
          c.symptoms,
          c.diagnosis,
          c.prescription_notes
        FROM video_calls vc
        JOIN patients p ON vc.patient_id = p.id
        JOIN doctors d ON vc.doctor_id = d.id
        LEFT JOIN consultations c ON vc.consultation_id = c.id
        WHERE vc.id = ?`,
        [videoCallId]
      );

      if (calls.length === 0) {
        return { success: false, message: 'Call not found' };
      }

      return {
        success: true,
        call: calls[0]
      };
    } catch (error) {
      console.error('Error getting call details:', error);
      throw error;
    }
  }

  async getActiveCallByRoom(roomId) {
    try {
      const [calls] = await db.query(
        `SELECT * FROM video_calls WHERE room_id = ? AND call_status IN ('initiated', 'ringing', 'connected')`,
        [roomId]
      );

      if (calls.length === 0) {
        return null;
      }

      return calls[0];
    } catch (error) {
      console.error('Error getting active call:', error);
      throw error;
    }
  }
}

module.exports = new VideoCallService();