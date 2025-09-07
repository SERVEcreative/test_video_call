 
const express = require("express");
const app = express();
const server = require("http").createServer(app);
const io = require("socket.io")(server, {
  cors: {
    origin: "*",
    methods: ["GET", "POST"],
  },
});
const cors = require("cors");

app.use(cors());
const port = 3000;

// Store connected users with their usernames and socket IDs
const connectedUsers = new Map();

io.on("connection", (socket) => {
  console.log("A user connected");

  // Handle user registration
  socket.on("register_user", (data) => {
    const { username } = data;
    if (username && !connectedUsers.has(username)) {
      connectedUsers.set(username, socket.id);
      socket.username = username;
      socket.emit("registration_success", { username });
      io.emit("user_online", { username, socketId: socket.id });
      io.emit("online_users", Array.from(connectedUsers.keys()));
      console.log(`User ${username} registered with socket ${socket.id}`);
    } else {
      socket.emit("registration_error", { message: "Username already taken or invalid" });
    }
  });

  // Handle incoming call
  socket.on("call_user", (data) => {
    const { targetUser, caller } = data;
    const targetSocketId = connectedUsers.get(targetUser);
    
    if (targetSocketId) {
      io.to(targetSocketId).emit("incoming_call", {
        caller: caller,
        callerSocketId: socket.id
      });
      console.log(`Call from ${caller} to ${targetUser}`);
    } else {
      socket.emit("call_error", { message: "User not available" });
    }
  });

  // Handle call answer
  socket.on("answer_call", (data) => {
    const { callerSocketId } = data;
    io.to(callerSocketId).emit("call_answered", {
      answererSocketId: socket.id
    });
    console.log(`Call answered by ${socket.username}`);
  });

  // Handle call rejection
  socket.on("reject_call", (data) => {
    const { callerSocketId } = data;
    io.to(callerSocketId).emit("call_rejected");
    console.log(`Call rejected by ${socket.username}`);
  });

  // WebRTC signaling
  socket.on("webrtc_offer", (data) => {
    const { targetSocketId, offer } = data;
    io.to(targetSocketId).emit("webrtc_offer", { offer, fromSocketId: socket.id });
  });

  socket.on("webrtc_answer", (data) => {
    const { targetSocketId, answer } = data;
    io.to(targetSocketId).emit("webrtc_answer", { answer, fromSocketId: socket.id });
  });

  socket.on("webrtc_ice_candidate", (data) => {
    const { targetSocketId, candidate } = data;
    io.to(targetSocketId).emit("webrtc_ice_candidate", { candidate, fromSocketId: socket.id });
  });

  socket.on("disconnect", () => {
    console.log("User disconnected");
    if (socket.username && connectedUsers.has(socket.username)) {
      connectedUsers.delete(socket.username);
      io.emit("user_offline", { username: socket.username });
      io.emit("online_users", Array.from(connectedUsers.keys()));
      console.log(`User ${socket.username} went offline`);
    }
  });
});
 
server.listen(port, '0.0.0.0', () => {
  console.log(`Server running at http://0.0.0.0:${port}`);
  console.log(`Access from phone: http://192.168.1.5:${port}`);
});