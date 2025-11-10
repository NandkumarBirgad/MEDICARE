const db = require('../config/database');
const { filterDoctorsByDistance } = require('../utils/geoUtils');

class DoctorMatchingService {
  
  async findNearestAvailableDoctor(patientLocation, specialization = null, maxDistance = 50) {
    try {
      let query = `
        SELECT 
          id, name, email, phone, specialization, qualification, 
          experience, latitude, longitude, is_available, max_distance_km
        FROM doctors
        WHERE verification_status = 'verified'
          AND is_available = true
          AND latitude IS NOT NULL
          AND longitude IS NOT NULL
      `;
      
      const params = [];
      
      if (specialization) {
        query += ' AND specialization = ?';
        params.push(specialization);
      }

      const [doctors] = await db.query(query, params);

      if (doctors.length === 0) {
        return { success: false, message: 'No available doctors found' };
      }

      // Filter doctors by distance
      const nearbyDoctors = filterDoctorsByDistance(
        doctors,
        patientLocation.latitude,
        patientLocation.longitude,
        maxDistance
      );

      if (nearbyDoctors.length === 0) {
        return { 
          success: false, 
          message: 'No doctors available within the specified distance' 
        };
      }

      // Return the nearest available doctor
      return {
        success: true,
        doctor: nearbyDoctors[0],
        alternativeDoctors: nearbyDoctors.slice(1, 5) // Return up to 4 alternatives
      };

    } catch (error) {
      console.error('Error finding nearest doctor:', error);
      throw error;
    }
  }

  async updateDoctorAvailability(doctorId, isAvailable) {
    try {
      await db.query(
        'UPDATE doctors SET is_available = ? WHERE id = ?',
        [isAvailable, doctorId]
      );
      return { success: true };
    } catch (error) {
      console.error('Error updating doctor availability:', error);
      throw error;
    }
  }

  async getDoctorsBySpecialization(specialization, patientLocation, maxDistance = 50) {
    try {
      const [doctors] = await db.query(
        `SELECT 
          id, name, email, phone, specialization, qualification, 
          experience, latitude, longitude, is_available
        FROM doctors
        WHERE verification_status = 'verified'
          AND specialization = ?
          AND latitude IS NOT NULL
          AND longitude IS NOT NULL`,
        [specialization]
      );

      const nearbyDoctors = filterDoctorsByDistance(
        doctors,
        patientLocation.latitude,
        patientLocation.longitude,
        maxDistance
      );

      return {
        success: true,
        doctors: nearbyDoctors
      };
    } catch (error) {
      console.error('Error getting doctors by specialization:', error);
      throw error;
    }
  }
}

module.exports = new DoctorMatchingService();