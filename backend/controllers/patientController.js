const bcrypt = require('bcrypt');
const { pool } = require('../config/database.js');
const { generateToken } = require('../helpers/tokenhelper.js');
const { validatePatientRegistration, sanitizeInput } = require('../helpers/validationHelper.js');

/**
 * Register a new patient
 */
const registerPatient = async (req, res) => {
  try {
    const { name, email, password, phone, dateOfBirth, gender, address } = req.body;

    // Validate input
    const validation = validatePatientRegistration(req.body);
    if (!validation.valid) {
      return res.status(400).json({
        success: false,
        message: 'Validation failed',
        errors: validation.errors
      });
    }

    // Check if patient already exists
    const [existing] = await pool.query(
      'SELECT id FROM patients WHERE email = ?',
      [email.toLowerCase()]
    );

    if (existing.length > 0) {
      return res.status(400).json({
        success: false,
        message: 'Patient with this email already exists'
      });
    }

    // Hash password
    const hashedPassword = await bcrypt.hash(password, 10);

    // Sanitize inputs
    const sanitizedName = sanitizeInput(name);
    const sanitizedAddress = address ? sanitizeInput(address) : null;

    // Insert patient
    const [result] = await pool.query(
      `INSERT INTO patients (name, email, password, phone, date_of_birth, gender, address, role) 
       VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        sanitizedName,
        email.toLowerCase(),
        hashedPassword,
        phone,
        dateOfBirth,
        gender,
        sanitizedAddress,
        'patient'
      ]
    );

    // Generate token
    const token = generateToken({ id: result.insertId, email: email.toLowerCase() }, 'patient');

    res.status(201).json({
      success: true,
      message: 'Patient registered successfully',
      token,
      user: {
        id: result.insertId,
        name: sanitizedName,
        email: email.toLowerCase(),
        role: 'patient'
      }
    });
  } catch (error) {
    console.error('Patient registration error:', error);
    res.status(500).json({
      success: false,
      message: 'Server error during registration',
      error: process.env.NODE_ENV === 'development' ? error.message : undefined
    });
  }
};

/**
 * Login patient
 */
const loginPatient = async (req, res) => {
  try {
    const { email, password } = req.body;

    // Validate input
    if (!email || !password) {
      return res.status(400).json({
        success: false,
        message: 'Email and password are required'
      });
    }

    // Find patient
    const [patients] = await pool.query(
      'SELECT * FROM patients WHERE email = ?',
      [email.toLowerCase()]
    );

    if (patients.length === 0) {
      return res.status(401).json({
        success: false,
        message: 'Invalid credentials'
      });
    }

    const patient = patients[0];

    // Verify password
    const isValidPassword = await bcrypt.compare(password, patient.password);
    if (!isValidPassword) {
      return res.status(401).json({
        success: false,
        message: 'Invalid credentials'
      });
    }

    // Generate token
    const token = generateToken(patient, 'patient');

    res.json({
      success: true,
      message: 'Login successful',
      token,
      user: {
        id: patient.id,
        name: patient.name,
        email: patient.email,
        phone: patient.phone,
        role: 'patient'
      }
    });
  } catch (error) {
    console.error('Patient login error:', error);
    res.status(500).json({
      success: false,
      message: 'Server error during login',
      error: process.env.NODE_ENV === 'development' ? error.message : undefined
    });
  }
};

/**
 * Get patient profile
 */
const getPatientProfile = async (req, res) => {
  try {
    const { id } = req.user;

    const [patients] = await pool.query(
      `SELECT id, name, email, phone, date_of_birth, gender, address, created_at 
       FROM patients WHERE id = ?`,
      [id]
    );

    if (patients.length === 0) {
      return res.status(404).json({
        success: false,
        message: 'Patient not found'
      });
    }

    res.json({
      success: true,
      user: {
        ...patients[0],
        role: 'patient'
      }
    });
  } catch (error) {
    console.error('Get patient profile error:', error);
    res.status(500).json({
      success: false,
      message: 'Server error',
      error: process.env.NODE_ENV === 'development' ? error.message : undefined
    });
  }
};

/**
 * Update patient profile
 */
const updatePatientProfile = async (req, res) => {
  try {
    const { id } = req.user;
    const { name, phone, address } = req.body;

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
      `UPDATE patients SET ${updates.join(', ')} WHERE id = ?`,
      values
    );

    res.json({
      success: true,
      message: 'Profile updated successfully'
    });
  } catch (error) {
    console.error('Update patient profile error:', error);
    res.status(500).json({
      success: false,
      message: 'Server error',
      error: process.env.NODE_ENV === 'development' ? error.message : undefined
    });
  }
};

module.exports = {
  registerPatient,
  loginPatient,
  getPatientProfile,
  updatePatientProfile
};