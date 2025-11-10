const { verifyToken } = require('../helpers/validationHelper.js');


const authenticateToken = (req, res, next) => {
  const authHeader = req.headers['authorization'];
  const token = authHeader && authHeader.split(' ')[1];

  if (!token) {
    return res.status(401).json({ 
      success: false,
      message: 'Access token required' 
    });
  }

  try {
    const decoded = verifyToken(token);
    req.user = decoded;
    next();
  } catch (error) {
    return res.status(403).json({ 
      success: false,
      message: 'Invalid or expired token' 
    });
  }
};


const authorizeRoles = (...roles) => {
  return (req, res, next) => {
    if (!req.user) {
      return res.status(401).json({ 
        success: false,
        message: 'Authentication required' 
      });
    }

    if (!roles.includes(req.user.role)) {
      return res.status(403).json({ 
        success: false,
        message: 'Access denied. Insufficient permissions.' 
      });
    }

    next();
  };
};


const authenticatePatient = [
  authenticateToken,
  authorizeRoles('patient')
];


const authenticateDoctor = [
  authenticateToken,
  authorizeRoles('doctor')
];


const authenticatePharmacist = [
  authenticateToken,
  authorizeRoles('pharmacist')
];


const authenticateDoctorOrPatient = [
  authenticateToken,
  authorizeRoles('doctor', 'patient')
];


const authenticateSocket = (socket, next) => {
  const token = socket.handshake.auth.token;

  if (!token) {
    return next(new Error('Authentication token required'));
  }

  jwt.verify(token, process.env.JWT_SECRET, (err, user) => {
    if (err) {
      return next(new Error('Invalid token'));
    }
    socket.user = user;
    next();
  });
};

module.exports = {
  authenticateToken,
  authorizeRoles,
  authenticatePatient,
  authenticateDoctor,
  authenticatePharmacist,
  authenticateDoctorOrPatient,
  authenticateSocket
};