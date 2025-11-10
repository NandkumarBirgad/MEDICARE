const express = require('express');
const cors = require('cors');
const http = require('http');
const socketIo = require('socket.io');
const bodyParser = require('body-parser');
require('dotenv').config();

const { testConnection } = require('./config/database.js');
const patientRoutes = require('./routes/patientRoutes.js');
const doctorRoutes = require('./routes/doctorRoutes.js');
const pharmacistRoutes = require('./routes/pharmacistRoutes.js');
const videoCallRoutes = require('./routes/videoCallROutes.js'); 
const { authenticateSocket } = require('./middlewares/authMiddleware.js');
const SignalingHandler = require('./sockets/signalingHandler');
const webRtcRoutes = require('./routes/webRtcRoutes.js'); 


const app = express();
const server = http.createServer(app);
const io = socketIo(server, {
  cors: {
    origin: process.env.CLIENT_URL || '*',
    methods: ['GET', 'POST'],
    credentials: true,
  },
});

// Middleware
app.use(express.json());
app.use(express.urlencoded({ extended: true }));
app.use(cors());

if (process.env.NODE_ENV === 'development') {
  app.use((req, res, next) => {
    console.log(`${new Date().toISOString()} - ${req.method} ${req.path}`);
    next();
  });
}

// Socket.IO
const signalingHandler = new SignalingHandler(io);
app.locals.signalingHandler = signalingHandler;

io.use(authenticateSocket);
io.on('connection', (socket) => {
  signalingHandler.handleConnection(socket);
});

// Routes
app.use('/api/video-calls', videoCallRoutes);
app.use('/api/patients', patientRoutes);
app.use('/api/doctors', doctorRoutes);
app.use('/api/pharmacists', pharmacistRoutes);
app.use('/api/webrtc', webRtcRoutes);

app.get('/Health', (req, res) => {
  res.json({
    success: true,
    message: 'Healthcare API is running',
    timestamp: new Date().toISOString(),
  });
});

app.get('/api/ice-servers', (req, res) => {
  res.json({
    iceServers: [
      {
        urls: process.env.STUN_SERVER || 'stun:stun.l.google.com:19302',
      },
    ],
  });
});

app.get('/', (req, res) => {
  res.json({
    success: true,
    message: 'Welcome to Healthcare API',
    version: '1.0.0',
  });
});

// 404 + Error Handler
app.use((req, res) => {
  res.status(404).json({ success: false, message: 'Endpoint not found' });
});

app.use((err, req, res, next) => {
  console.error('Unhandled error:', err);
  res.status(500).json({
    success: false,
    message: 'Internal server error',
    error: process.env.NODE_ENV === 'development' ? err.message : undefined,
  });
});

// Start server
const PORT = process.env.PORT || 3000;

const startServer = async () => {
  try {
    const dbConnected = await testConnection();
    if (!dbConnected) {
      console.error('❌ Database connection failed');
      process.exit(1);
    }

    server.listen(PORT, () => {
      console.log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      console.log(`🏥 Healthcare API Server Running`);
      console.log(`📍 Port: ${PORT}`);
      console.log(`🌍 Environment: ${process.env.NODE_ENV || 'development'}`);
      console.log(`🔗 URL: http://localhost:${PORT}`);
      console.log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    });
  } catch (error) {
    console.error('Failed to start server:', error);
    process.exit(1);
  }
};

startServer();

module.exports = app;
