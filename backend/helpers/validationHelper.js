
const isValidEmail = (email) => {
  const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
  return emailRegex.test(email);
};


const isValidPhone = (phone) => {
  const phoneRegex = /^[+]?[(]?[0-9]{3}[)]?[-\s.]?[0-9]{3}[-\s.]?[0-9]{4,6}$/;
  return phoneRegex.test(phone);
};


const validatePassword = (password) => {
  if (password.length < 8) {
    return { valid: false, message: 'Password must be at least 8 characters long' };
  }
  
  if (!/[A-Z]/.test(password)) {
    return { valid: false, message: 'Password must contain at least one uppercase letter' };
  }
  
  if (!/[a-z]/.test(password)) {
    return { valid: false, message: 'Password must contain at least one lowercase letter' };
  }
  
  if (!/[0-9]/.test(password)) {
    return { valid: false, message: 'Password must contain at least one number' };
  }
  
  return { valid: true, message: 'Password is valid' };
};


const sanitizeInput = (input) => {
  if (typeof input !== 'string') return input;
  return input.trim().replace(/[<>]/g, '');
};


const validatePatientRegistration = (data) => {
  const errors = [];
  
  if (!data.name || data.name.trim().length < 2) {
    errors.push('Name must be at least 2 characters long');
  }
  
  if (!data.email || !isValidEmail(data.email)) {
    errors.push('Valid email is required');
  }
  
  if (!data.password) {
    const passwordCheck = validatePassword(data.password);
    if (!passwordCheck.valid) {
      errors.push(passwordCheck.message);
    }
  }
  
  if (!data.phone || !isValidPhone(data.phone)) {
    errors.push('Valid phone number is required');
  }
  
  if (!data.dateOfBirth) {
    errors.push('Date of birth is required');
  }
  
  if (!data.gender || !['male', 'female', 'other'].includes(data.gender)) {
    errors.push('Valid gender is required');
  }
  
  return {
    valid: errors.length === 0,
    errors
  };
};


const validateDoctorRegistration = (data) => {
  const errors = [];
  
  if (!data.name || data.name.trim().length < 2) {
    errors.push('Name must be at least 2 characters long');
  }
  
  if (!data.email || !isValidEmail(data.email)) {
    errors.push('Valid email is required');
  }
  
  if (!data.password) {
    const passwordCheck = validatePassword(data.password);
    if (!passwordCheck.valid) {
      errors.push(passwordCheck.message);
    }
  }
  
  if (!data.phone || !isValidPhone(data.phone)) {
    errors.push('Valid phone number is required');
  }
  
  if (!data.licenseNumber || data.licenseNumber.trim().length < 5) {
    errors.push('Valid license number is required (minimum 5 characters)');
  }
  
  if (!data.specialization || data.specialization.trim().length < 2) {
    errors.push('Specialization is required');
  }
  
  return {
    valid: errors.length === 0,
    errors
  };
};


const validatePharmacistRegistration = (data) => {
  const errors = [];
  
  if (!data.name || data.name.trim().length < 2) {
    errors.push('Name must be at least 2 characters long');
  }
  
  if (!data.email || !isValidEmail(data.email)) {
    errors.push('Valid email is required');
  }
  
  if (!data.password) {
    const passwordCheck = validatePassword(data.password);
    if (!passwordCheck.valid) {
      errors.push(passwordCheck.message);
    }
  }
  
  if (!data.phone || !isValidPhone(data.phone)) {
    errors.push('Valid phone number is required');
  }
  
  if (!data.licenseNumber || data.licenseNumber.trim().length < 5) {
    errors.push('Valid license number is required (minimum 5 characters)');
  }
  
  if (!data.pharmacyName || data.pharmacyName.trim().length < 2) {
    errors.push('Pharmacy name is required');
  }
  
  return {
    valid: errors.length === 0,
    errors
  };
};

module.exports = {
  isValidEmail,
  isValidPhone,
  validatePassword,
  sanitizeInput,
  validatePatientRegistration,
  validateDoctorRegistration,
  validatePharmacistRegistration
};