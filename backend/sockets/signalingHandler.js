const videoCallService = require('../services/videoCallService');

class SignalingHandler {
  constructor(io) {
    this.io = io;
    this.rooms = new Map(); // Track active rooms and participants
  }

  handleConnection(socket) {
    console.log(`✅ User connected: ${socket.user.id} (${socket.user.userType})`);

    // Join personal room for notifications
    socket.join(`user_${socket.user.id}`);

    // Handle room joining
    socket.on('join-room', async (data) => {
      await this.handleJoinRoom(socket, data);
    });

    // WebRTC signaling events
    socket.on('offer', (data) => {
      this.handleOffer(socket, data);
    });

    socket.on('answer', (data) => {
      this.handleAnswer(socket, data);
    });

    socket.on('ice-candidate', (data) => {
      this.handleIceCandidate(socket, data);
    });

    // Call control events
    socket.on('end-call', async (data) => {
      await this.handleEndCall(socket, data);
    });

    socket.on('reject-call', async (data) => {
      await this.handleRejectCall(socket, data);
    });

    // Connection quality monitoring
    socket.on('connection-quality', (data) => {
      this.handleConnectionQuality(socket, data);
    });

    // Handle disconnect
    socket.on('disconnect', () => {
      this.handleDisconnect(socket);
    });
  }

  async handleJoinRoom(socket, data) {
    try {
      const { roomId, videoCallId } = data;

      // Verify the call exists and user has access
      const call = await videoCallService.getActiveCallByRoom(roomId);
      
      if (!call) {
        socket.emit('error', { message: 'Invalid or inactive room' });
        return;
      }

      // Check if user is authorized for this call
      const userId = socket.user.id;
      const userType = socket.user.userType;
      
      if (
        (userType === 'patient' && call.patient_id !== userId) ||
        (userType === 'doctor' && call.doctor_id !== userId)
      ) {
        socket.emit('error', { message: 'Unauthorized access to this call' });
        return;
      }

      // Join the room
      socket.join(roomId);
      
      // Track room participants
      if (!this.rooms.has(roomId)) {
        this.rooms.set(roomId, new Set());
      }
      this.rooms.get(roomId).add(socket.id);

      // Record participant join
      await videoCallService.recordParticipantJoin(videoCallId, userId, userType);

      // Get other participants in the room
      const participants = Array.from(this.rooms.get(roomId)).filter(id => id !== socket.id);

      // Notify the joiner
      socket.emit('room-joined', {
        roomId,
        videoCallId,
        participants: participants.length
      });

      // Notify other participants
      socket.to(roomId).emit('user-joined', {
        userId: socket.user.id,
        userType: socket.user.userType,
        socketId: socket.id
      });

      // Update call status if both parties joined
      if (participants.length > 0 && call.call_status === 'ringing') {
        await videoCallService.updateCallStatus(videoCallId, 'connected');
        this.io.to(roomId).emit('call-connected', { videoCallId });
      }

      console.log(`User ${userId} (${userType}) joined room ${roomId}`);
    } catch (error) {
      console.error('Error handling join room:', error);
      socket.emit('error', { message: 'Failed to join room' });
    }
  }

  handleOffer(socket, data) {
    const { roomId, offer, targetSocketId } = data;
    
    console.log(`Offer from ${socket.id} to ${targetSocketId || 'room'}`);

    if (targetSocketId) {
      // Send to specific user
      this.io.to(targetSocketId).emit('offer', {
        offer,
        fromSocketId: socket.id,
        fromUserId: socket.user.id,
        fromUserType: socket.user.userType
      });
    } else {
      // Broadcast to room
      socket.to(roomId).emit('offer', {
        offer,
        fromSocketId: socket.id,
        fromUserId: socket.user.id,
        fromUserType: socket.user.userType
      });
    }
  }

  handleAnswer(socket, data) {
    const { roomId, answer, targetSocketId } = data;
    
    console.log(`Answer from ${socket.id} to ${targetSocketId}`);

    this.io.to(targetSocketId).emit('answer', {
      answer,
      fromSocketId: socket.id,
      fromUserId: socket.user.id,
      fromUserType: socket.user.userType
    });
  }

  handleIceCandidate(socket, data) {
    const { roomId, candidate, targetSocketId } = data;

    if (targetSocketId) {
      this.io.to(targetSocketId).emit('ice-candidate', {
        candidate,
        fromSocketId: socket.id
      });
    } else {
      socket.to(roomId).emit('ice-candidate', {
        candidate,
        fromSocketId: socket.id
      });
    }
  }

  async handleEndCall(socket, data) {
    try {
      const { roomId, videoCallId, reason } = data;

      await videoCallService.updateCallStatus(videoCallId, 'ended', {
        disconnect_reason: reason || 'User ended call'
      });

      // Record participant leave
      await videoCallService.recordParticipantLeave(
        videoCallId,
        socket.user.id,
        socket.user.userType
      );

      // Notify all participants
      this.io.to(roomId).emit('call-ended', {
        videoCallId,
        endedBy: socket.user.id,
        reason: reason || 'Call ended'
      });

      // Clean up room
      this.cleanupRoom(roomId, socket.id);

      console.log(`Call ${videoCallId} ended by ${socket.user.id}`);
    } catch (error) {
      console.error('Error handling end call:', error);
    }
  }

  async handleRejectCall(socket, data) {
    try {
      const { roomId, videoCallId } = data;

      await videoCallService.updateCallStatus(videoCallId, 'rejected', {
        disconnect_reason: 'Call rejected'
      });

      this.io.to(roomId).emit('call-rejected', {
        videoCallId,
        rejectedBy: socket.user.id
      });

      this.cleanupRoom(roomId, socket.id);

      console.log(`Call ${videoCallId} rejected by ${socket.user.id}`);
    } catch (error) {
      console.error('Error handling reject call:', error);
    }
  }

  handleConnectionQuality(socket, data) {
    const { roomId, quality, issues } = data;
    
    // Notify other participants about connection issues
    socket.to(roomId).emit('peer-connection-quality', {
      userId: socket.user.id,
      quality,
      issues
    });
  }

  handleDisconnect(socket) {
    console.log(`User disconnected: ${socket.user.id}`);

    // Find and clean up any rooms this socket was in
    for (const [roomId, participants] of this.rooms.entries()) {
      if (participants.has(socket.id)) {
        socket.to(roomId).emit('user-left', {
          userId: socket.user.id,
          userType: socket.user.userType,
          socketId: socket.id
        });
        
        this.cleanupRoom(roomId, socket.id);
      }
    }
  }

  cleanupRoom(roomId, socketId) {
    if (this.rooms.has(roomId)) {
      const participants = this.rooms.get(roomId);
      participants.delete(socketId);
      
      if (participants.size === 0) {
        this.rooms.delete(roomId);
        console.log(`Room ${roomId} cleaned up`);
      }
    }
  }

  // Method to notify a specific user (used for incoming calls)
  notifyUser(userId, event, data) {
    this.io.to(`user_${userId}`).emit(event, data);
  }
}

module.exports = SignalingHandler;