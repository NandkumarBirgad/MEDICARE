const bcrypt = require('bcrypt');
const { pool } = require('../config/database.js');
const { generateToken } = require('../helpers/tokenhelper.js');
const { validatePharmacistRegistration, sanitizeInput } = require('../helpers/validationHelper.js');

/**
 * Register a new pharmacist
 */
const registerPharmacist = async (req, res) => {
  try {
    const {
      name,
      email,
      password,
      phone,
      licenseNumber,
      pharmacyName,
      pharmacyAddress
    } = req.body;

    // Validate input
    const validation = validatePharmacistRegistration(req.body);
    if (!validation.valid) {
      return res.status(400).json({
        success: false,
        message: 'Validation failed',
        errors: validation.errors
      });
    }

    // Check if pharmacist already exists (email)
    const [existingEmail] = await pool.query(
      'SELECT id FROM pharmacists WHERE email = ?',
      [email.toLowerCase()]
    );

    if (existingEmail.length > 0) {
      return res.status(400).json({
        success: false,
        message: 'Pharmacist with this email already exists'
      });
    }

    // Check if license number already exists
    const [existingLicense] = await pool.query(
      'SELECT id FROM pharmacists WHERE license_number = ?',
      [licenseNumber.toUpperCase()]
    );

    if (existingLicense.length > 0) {
      return res.status(400).json({
        success: false,
        message: 'License number already registered'
      });
    }

    // Hash password
    const hashedPassword = await bcrypt.hash(password, 10);

    // Sanitize inputs
    const sanitizedName = sanitizeInput(name);
    const sanitizedPharmacyName = sanitizeInput(pharmacyName);
    const sanitizedPharmacyAddress = pharmacyAddress ? sanitizeInput(pharmacyAddress) : null;

    // Insert pharmacist
    const [result] = await pool.query(
      `INSERT INTO pharmacists (name, email, password, phone, license_number, pharmacy_name, pharmacy_address) 
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [
        sanitizedName,
        email.toLowerCase(),
        hashedPassword,
        phone,
        licenseNumber.toUpperCase(),
        sanitizedPharmacyName,
        sanitizedPharmacyAddress
      ]
    );

    // Generate token
    const token = generateToken({ id: result.insertId, email: email.toLowerCase() }, 'pharmacist');

    res.status(201).json({
      success: true,
      message: 'Pharmacist registered successfully. Account pending verification.',
      token,
      user: {
        id: result.insertId,
        name: sanitizedName,
        email: email.toLowerCase(),
        role: 'pharmacist',
        verificationStatus: 'pending'
      }
    });
  } catch (error) {
    console.error('Pharmacist registration error:', error);
    res.status(500).json({
      success: false,
      message: 'Server error during registration',
      error: process.env.NODE_ENV === 'development' ? error.message : undefined
    });
  }
};

/**
 * Login pharmacist
 */
const loginPharmacist = async (req, res) => {
  try {
    const { email, password } = req.body;

    // Validate input
    if (!email || !password) {
      return res.status(400).json({
        success: false,
        message: 'Email and password are required'
      });
    }

    // Find pharmacist
    const [pharmacists] = await pool.query(
      'SELECT * FROM pharmacists WHERE email = ?',
      [email.toLowerCase()]
    );

    if (pharmacists.length === 0) {
      return res.status(401).json({
        success: false,
        message: 'Invalid credentials'
      });
    }

    const pharmacist = pharmacists[0];

    // Verify password
    const isValidPassword = await bcrypt.compare(password, pharmacist.password);
    if (!isValidPassword) {
      return res.status(401).json({
        success: false,
        message: 'Invalid credentials'
      });
    }

    // Check verification status
    if (pharmacist.verification_status !== 'verified') {
      return res.status(403).json({
        success: false,
        message: 'Account not verified. Please wait for admin approval.',
        verificationStatus: pharmacist.verification_status
      });
    }

    // Generate token
    const token = generateToken(pharmacist, 'pharmacist');

    res.json({
      success: true,
      message: 'Login successful',
      token,
      user: {
        id: pharmacist.id,
        name: pharmacist.name,
        email: pharmacist.email,
        phone: pharmacist.phone,
        licenseNumber: pharmacist.license_number,
        pharmacyName: pharmacist.pharmacy_name,
        role: 'pharmacist',
        verificationStatus: pharmacist.verification_status
      }
    });
  } catch (error) {
    console.error('Pharmacist login error:', error);
    res.status(500).json({
      success: false,
      message: 'Server error during login',
      error: process.env.NODE_ENV === 'development' ? error.message : undefined
    });
  }
};

/**
 * Get pharmacist profile
 */
const getPharmacistProfile = async (req, res) => {
  try {
    const { id } = req.user;

    const [pharmacists] = await pool.query(
      `SELECT id, name, email, phone, license_number, pharmacy_name, pharmacy_address, 
              verification_status, verified_at, created_at 
       FROM pharmacists WHERE id = ?`,
      [id]
    );

    if (pharmacists.length === 0) {
      return res.status(404).json({
        success: false,
        message: 'Pharmacist not found'
      });
    }

    res.json({
      success: true,
      user: {
        ...pharmacists[0],
        role: 'pharmacist'
      }
    });
  } catch (error) {
    console.error('Get pharmacist profile error:', error);
    res.status(500).json({
      success: false,
      message: 'Server error',
      error: process.env.NODE_ENV === 'development' ? error.message : undefined
    });
  }
};

/**
 * Update pharmacist profile
 */
const updatePharmacistProfile = async (req, res) => {
  try {
    const { id } = req.user;
    const { name, phone, pharmacyName, pharmacyAddress } = req.body;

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
    if (pharmacyName) {
      updates.push('pharmacy_name = ?');
      values.push(sanitizeInput(pharmacyName));
    }
    if (pharmacyAddress !== undefined) {
      updates.push('pharmacy_address = ?');
      values.push(pharmacyAddress ? sanitizeInput(pharmacyAddress) : null);
    }

    if (updates.length === 0) {
      return res.status(400).json({
        success: false,
        message: 'No fields to update'
      });
    }

    values.push(id);

    await pool.query(
      `UPDATE pharmacists SET ${updates.join(', ')} WHERE id = ?`,
      values
    );

    res.json({
      success: true,
      message: 'Profile updated successfully'
    });
  } catch (error) {
    console.error('Update pharmacist profile error:', error);
    res.status(500).json({
      success: false,
      message: 'Server error',
      error: process.env.NODE_ENV === 'development' ? error.message : undefined
    });
  }
};

/**
 * Get all verified pharmacies (public endpoint)
 */
const getVerifiedPharmacies = async (req, res) => {
  try {
    const { search } = req.query;

    let query = `
      SELECT id, name, phone, pharmacy_name, pharmacy_address
      FROM pharmacists 
      WHERE verification_status = 'verified'
    `;
    const params = [];

    if (search) {
      query += ' AND (pharmacy_name LIKE ? OR pharmacy_address LIKE ?)';
      `params.push(%${search}%, %${search}%)`;
    }

    query += ' ORDER BY pharmacy_name ASC';

    const [pharmacies] = await pool.query(query, params);

    res.json({
      success: true,
      count: pharmacies.length,
      pharmacies
    });
  } catch (error) {
    console.error('Get verified pharmacies error:', error);
    res.status(500).json({
      success: false,
      message: 'Server error',
      error: process.env.NODE_ENV === 'development' ? error.message : undefined
    });
  }
};

module.exports = {
  registerPharmacist,
  loginPharmacist,
  getPharmacistProfile,
  updatePharmacistProfile,
  getVerifiedPharmacies
};