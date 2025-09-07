# 🎥 Video Call App

A real-time video calling application built with Flutter and Node.js, featuring user management and WebRTC communication.

## ✨ Features

- **User Registration**: Join with a unique username
- **Online User List**: See who's available to call
- **Direct Calling**: Call specific users by name
- **Video & Audio**: Full WebRTC video calling
- **Cross-Platform**: Works on web, mobile, and desktop
- **Real-time Updates**: Live online status and notifications

## 🏗️ Architecture

- **Frontend**: Flutter (Dart)
- **Backend**: Node.js + Socket.io
- **Communication**: WebRTC for peer-to-peer video/audio
- **Signaling**: Socket.io for call management

## 🚀 Quick Start

### Prerequisites

- Flutter SDK (3.0+)
- Node.js (14+)
- npm or yarn

### Installation

1. **Clone the repository**
   ```bash
   git clone <your-repo-url>
   cd video-call-app
   ```

2. **Install Backend Dependencies**
   ```bash
   npm install
   ```

3. **Install Flutter Dependencies**
   ```bash
   flutter pub get
   ```

### Running the Application

1. **Start the Backend Server**
   ```bash
   npm start
   ```
   Server will run on `http://localhost:3000`

2. **Start the Flutter App**
   ```bash
   # For web
   flutter run -d web-server --web-port 5000 --web-hostname 0.0.0.0
   
   # For mobile (Android)
   flutter run -d <device-id>
   ```

3. **Access the App**
   - **Computer**: `http://localhost:5000`
   - **Phone**: `http://192.168.1.5:5000` (replace with your computer's IP)

## 📱 How to Use

1. **Register**: Enter your username to join
2. **View Users**: See list of online users
3. **Make Call**: Click "Call" next to any user
4. **Answer Call**: Accept incoming calls
5. **Video Chat**: Enjoy the call!

## 🔧 Configuration

### Network Setup

Update the IP address in `lib/main.dart`:
```dart
socket = IO.io(
  'http://YOUR_COMPUTER_IP:3000', // Replace with your IP
  IO.OptionBuilder().setTransports(['websocket']).build(),
);
```

### Backend Configuration

The server runs on `0.0.0.0:3000` to accept connections from all devices on the network.

## 📁 Project Structure

```
video-call-app/
├── lib/
│   └── main.dart              # Flutter app (all screens)
├── server.js                  # Node.js backend
├── package.json               # Backend dependencies
├── pubspec.yaml              # Flutter dependencies
├── android/                  # Android configuration
└── README.md                 # This file
```

## 🎯 Key Components

### Backend (server.js)
- User registration and management
- Call routing and signaling
- WebRTC offer/answer exchange
- ICE candidate handling

### Frontend (main.dart)
- **LoginScreen**: User registration
- **UserListScreen**: Online users and calling
- **CallScreen**: Video calling interface

## 🔄 Call Flow

1. **Registration**: User joins with username
2. **Discovery**: See online users
3. **Call Initiation**: Click to call specific user
4. **Signaling**: WebRTC offer/answer exchange
5. **Connection**: Peer-to-peer video/audio established

## 🛠️ Dependencies

### Backend
- `express`: Web framework
- `socket.io`: Real-time communication
- `cors`: Cross-origin resource sharing

### Frontend
- `flutter_webrtc`: WebRTC implementation
- `socket_io_client`: Socket.io client
- `permission_handler`: Camera/microphone permissions

## 🌐 Network Requirements

- **STUN Server**: `stun:stun.l.google.com:19302`
- **Ports**: 3000 (backend), 5000 (frontend)
- **Protocols**: WebSocket, WebRTC, HTTP

## 🐛 Troubleshooting

### Common Issues

1. **"Site can't be reached"**
   - Check if both servers are running
   - Verify IP address in Flutter app
   - Ensure firewall allows connections

2. **"Camera not working"**
   - Grant camera/microphone permissions
   - Check browser permissions
   - Try different browser

3. **"Call not connecting"**
   - Check network connectivity
   - Verify STUN server access
   - Check console for errors

### Debug Mode

Enable debug logging by checking browser console and Flutter logs for detailed information.

## 📄 License

This project is open source and available under the [MIT License](LICENSE).

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Open a Pull Request

## 📞 Support

For issues and questions, please open an issue on GitHub.

---

**Built with ❤️ using Flutter and Node.js**