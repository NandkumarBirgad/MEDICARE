const bcrypt = require('bcrypt');
const { pool } = require('../config/database.js');
const { generateToken } = require('../helpers/tokenhelper.js');
const { validateDoctorRegistration, sanitizeInput } = require('../helpers/validationHelper.js');
const DEFAULT_MAX_DISTANCE = 5;

const registerDoctor = async (req, res) => {
  try {
    const {
      name,
      email,
      password,
      phone,
      licenseNumber, 
      specialization,
      qualification,
      experience,
      address,
      latitude,       // <-- ADDED: Expecting latitude from frontend
      longitude,      // <-- ADDED: Expecting longitude from frontend
      maxDistanceKm = DEFAULT_MAX_DISTANCE 
    } = req.body;

    // 1. Validation check
    const validation = validateDoctorRegistration(req.body);
    if (!validation.valid) {
      return res.status(400).json({
        success: false,
        message: 'Validation failed',
        errors: validation.errors
      });
    }
    
    // --- 2. Check for required location fields if geocoding is bypassed ---
    // Ensure latitude and longitude are present and valid numbers if mandatory
    if (latitude === undefined || longitude === undefined || isNaN(parseFloat(latitude)) || isNaN(parseFloat(longitude))) {
         return res.status(400).json({
            success: false,
            message: 'Location data (latitude and longitude) is required.'
        });
    }

    // 3. Uniqueness Checks
    const [existingEmail] = await pool.query(
      'SELECT id FROM doctors WHERE email = ?',
      [email.toLowerCase()]
    );
    if (existingEmail.length > 0) {
      return res.status(400).json({
        success: false,
        message: 'Doctor with this email already exists'
      });
    }

    const [existingLicense] = await pool.query(
      'SELECT id FROM doctors WHERE license_number = ?',
      [licenseNumber.toUpperCase()]
    );
    if (existingLicense.length > 0) {
      return res.status(400).json({
        success: false,
        message: 'License number already registered'
      });
    }

    // 4. Hash password
    const hashedPassword = await bcrypt.hash(password, 10);

    // 5. Sanitize and prepare inputs
    const sanitizedName = sanitizeInput(name);
    const sanitizedSpecialization = sanitizeInput(specialization);
    const sanitizedQualification = qualification ? sanitizeInput(qualification) : null;
    const sanitizedAddress = address ? sanitizeInput(address) : null;
    const parsedExperience = parseInt(experience, 10) || 0; 
    const parsedLatitude = parseFloat(latitude); // Ensure correct type
    const parsedLongitude = parseFloat(longitude); // Ensure correct type
    
    // Default/Fixed values
    const initialVerificationStatus = 'pending'; 
    const initialIsAvailable = 0; 

    // 6. Insert doctor with all schema fields
    // NOTE: 'role' is included below, assuming it exists in your doctors table.
    const insertQuery = `
        INSERT INTO doctors (
          name, email, password, phone, license_number, specialization, 
          qualification, experience, address, latitude, longitude, 
          is_available, max_distance_km, verification_status, role
        ) 
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    `;
    
    const [result] = await pool.query(insertQuery, [
        sanitizedName,
        email.toLowerCase(),
        hashedPassword,
        phone,
        licenseNumber.toUpperCase(),
        sanitizedSpecialization,
        sanitizedQualification,
        parsedExperience,
        sanitizedAddress,
        parsedLatitude,   // <-- NOW USES FRONTEND DATA
        parsedLongitude,  // <-- NOW USES FRONTEND DATA
        initialIsAvailable,
        maxDistanceKm,
        initialVerificationStatus,
        'doctor' 
    ]);

    // 7. Generate token and send success response
    const token = generateToken({ id: result.insertId, email: email.toLowerCase() }, 'doctor');

    res.status(201).json({
      success: true,
      message: 'Doctor registered successfully. Account pending verification.',
      token,
      user: {
        id: result.insertId,
        name: sanitizedName,
        email: email.toLowerCase(),
        role: 'doctor',
        verificationStatus: initialVerificationStatus
      }
    });

  } catch (error) {
    console.error('Doctor registration error:', error);
    res.status(500).json({
      success: false,
      message: 'Server error during registration',
      error: process.env.NODE_ENV === 'development' ? error.message : undefined
    });
  }
};

/**
 * Login doctor
 */
const loginDoctor = async (req, res) => {
  try {
    const { email, password } = req.body;

    // Validate input
    if (!email || !password) {
      return res.status(400).json({
        success: false,
        message: 'Email and password are required'
      });
    }

    // Find doctor
    const [doctors] = await pool.query(
      'SELECT * FROM doctors WHERE email = ?',
      [email.toLowerCase()]
    );

    if (doctors.length === 0) {
      return res.status(401).json({
        success: false,
        message: 'Invalid credentials'
      });
    }

    const doctor = doctors[0];

    // Verify password
    const isValidPassword = await bcrypt.compare(password, doctor.password);
    if (!isValidPassword) {
      return res.status(401).json({
        success: false,
        message: 'Invalid credentials'
      });
    }

    // Check verification status
    if (doctor.verification_status !== 'verified') {
      return res.status(403).json({
        success: false,
        message: 'Account not verified. Please wait for admin approval.',
        verificationStatus: doctor.verification_status
      });
    }

    // Generate token
    const token = generateToken(doctor, 'doctor');

    res.json({
      success: true,
      message: 'Login successful',
      token,
      user: {
        id: doctor.id,
        name: doctor.name,
        email: doctor.email,
        phone: doctor.phone,
        licenseNumber: doctor.license_number,
        specialization: doctor.specialization,
        role: 'doctor',
        verificationStatus: doctor.verification_status
      }
    });
  } catch (error) {
    console.error('Doctor login error:', error);
    res.status(500).json({
      success: false,
      message: 'Server error during login',
      error: process.env.NODE_ENV === 'development' ? error.message : undefined
    });
  }
};

/**
 * Get doctor profile
 */
const getDoctorProfile = async (req, res) => {
  try {
    const { id } = req.user;

    const [doctors] = await pool.query(
      `SELECT id, name, email, phone, license_number, specialization, qualification, 
              experience, address, verification_status, verified_at, created_at 
       FROM doctors WHERE id = ?`,
      [id]
    );

    if (doctors.length === 0) {
      return res.status(404).json({
        success: false,
        message: 'Doctor not found'
      });
    }

    res.json({
      success: true,
      user: {
        ...doctors[0],
        role: 'doctor'
      }
    });
  } catch (error) {
    console.error('Get doctor profile error:', error);
    res.status(500).json({
      success: false,
      message: 'Server error',
      error: process.env.NODE_ENV === 'development' ? error.message : undefined
    });
  }
};

/**
 * Update doctor profile
 */
const updateDoctorProfile = async (req, res) => {
  try {
    const { id } = req.user;
    const { name, phone, qualification, experience, address } = req.body;

    const updates = [];
    const values = [];

    if (name) {
      updates.push('name = ?');
      values.push(sanitizeInput(name));
    }
    if (phone) {
      updates.push('phone = ?');
      values.push(phone);
    }
    if (qualification !== undefined) {
      updates.push('qualification = ?');
      values.push(qualification ? sanitizeInput(qualification) : null);
    }
    if (experience !== undefined) {
      updates.push('experience = ?');
      values.push(parseInt(experience) || 0);
    }
    if (address !== undefined) {
      updates.push('address = ?');
      values.push(address ? sanitizeInput(address) : null);
    }

    if (updates.length === 0) {
      return res.status(400).json({
        success: false,
        message: 'No fields to update'
      });
    }

    values.push(id);

    await pool.query(
      `UPDATE doctors SET ${updates.join(', ')} WHERE id = ?`,
      values
    );

    res.json({
      success: true,
      message: 'Profile updated successfully'
    });
  } catch (error) {
    console.error('Update doctor profile error:', error);
    res.status(500).json({
      success: false,
      message: 'Server error',
      error: process.env.NODE_ENV === 'development' ? error.message : undefined
    });
  }
};

/**
 * Get all verified doctors (public endpoint)
 */
const getVerifiedDoctors = async (req, res) => {
  try {
    const { specialization, search } = req.query;

    let query = `
      SELECT id, name, email, phone, specialization, qualification, experience, address
      FROM doctors 
      WHERE verification_status = 'verified'
    `;
    const params = [];

    if (specialization) {
      query += ' AND specialization LIKE ?';
      `params.push(%${specialization}%)`;
    }

    if (search) {
      query += ' AND (name LIKE ? OR specialization LIKE ?)';
      `params.push(%${search}%, %${search}%)`;
    }

    query += ' ORDER BY experience DESC, name ASC';

    const [doctors] = await pool.query(query, params);

    res.json({
      success: true,
      count: doctors.length,
      doctors
    });
  } catch (error) {
    console.error('Get verified doctors error:', error);
    res.status(500).json({
      success: false,
      message: 'Server error',
      error: process.env.NODE_ENV === 'development' ? error.message : undefined
    });
  }
};

module.exports = {
  registerDoctor,
  loginDoctor,
  getDoctorProfile,
  updateDoctorProfile,
  getVerifiedDoctors
};