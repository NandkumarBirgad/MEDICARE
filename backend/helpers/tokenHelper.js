const jwt = require('jsonwebtoken');

const JWT_SECRET = process.env.JWT_SECRET || 'your-secret-key-change-in-production';


const generateToken = (user, role) => {
  return jwt.sign(
    { 
      id: user.id, 
      email: user.email, 
      role 
    },
    JWT_SECRET,
    { expiresIn: '7d' }
  );
};


const verifyToken = (token) => {
  try {
    return jwt.verify(token, JWT_SECRET);
  } catch (error) {
    throw new Error('Invalid or expired token');
  }
};

module.exports = {
  generateToken,
  verifyToken
};