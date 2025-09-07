import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:permission_handler/permission_handler.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Permission.camera.request();
  await Permission.microphone.request();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
      home: const LoginScreen(),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _usernameController = TextEditingController();
  IO.Socket? socket;
  bool _isConnecting = false;

  @override
  void initState() {
    super.initState();
    _initSocket();
  }

  void _initSocket() {
    socket = IO.io(
      'http://192.168.1.5:3000',
      IO.OptionBuilder().setTransports(['websocket']).build(),
    );

    socket!.onConnect((_) {
      print('✅ Connected to server');
      setState(() {
        _isConnecting = false;
      });
    });

    socket!.onDisconnect((_) {
      print('❌ Disconnected from server');
      setState(() {
        _isConnecting = false;
      });
    });

    socket!.on('registration_success', (data) {
      print('✅ Registration successful: $data');
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => UserListScreen(
            username: data['username'],
            socket: socket!,
          ),
        ),
      );
    });

    socket!.on('registration_error', (data) {
      print('❌ Registration error: $data');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(data['message'])),
      );
    });
  }

  void _registerUser() {
    final username = _usernameController.text.trim();
    if (username.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a username')),
      );
      return;
    }

    setState(() {
      _isConnecting = true;
    });

    socket!.emit('register_user', {'username': username});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Video Call App'),
        backgroundColor: Colors.blue,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.video_call,
              size: 100,
              color: Colors.blue,
            ),
            const SizedBox(height: 30),
            const Text(
              'Enter your username to start',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _usernameController,
              decoration: const InputDecoration(
                labelText: 'Username',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person),
              ),
              onSubmitted: (_) => _registerUser(),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _isConnecting ? null : _registerUser,
              child: _isConnecting
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Join'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 15),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _usernameController.dispose();
    super.dispose();
  }
}

class UserListScreen extends StatefulWidget {
  final String username;
  final IO.Socket socket;

  const UserListScreen({super.key, required this.username, required this.socket});

  @override
  _UserListScreenState createState() => _UserListScreenState();
}

class _UserListScreenState extends State<UserListScreen> {
  List<String> _onlineUsers = [];
  String? _incomingCaller;
  String? _incomingCallerSocketId;

  @override
  void initState() {
    super.initState();
    _setupSocketListeners();
  }

  void _setupSocketListeners() {
    widget.socket.on('online_users', (data) {
      setState(() {
        _onlineUsers = List<String>.from(data);
        _onlineUsers.remove(widget.username); // Remove self from list
      });
    });

    widget.socket.on('user_online', (data) {
      setState(() {
        if (data['username'] != widget.username) {
          _onlineUsers.add(data['username']);
        }
      });
    });

    widget.socket.on('user_offline', (data) {
      setState(() {
        _onlineUsers.remove(data['username']);
      });
    });

    widget.socket.on('incoming_call', (data) {
      setState(() {
        _incomingCaller = data['caller'];
        _incomingCallerSocketId = data['callerSocketId'];
      });
      _showIncomingCallDialog();
    });

    widget.socket.on('call_error', (data) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(data['message'])),
      );
    });
  }

  void _showIncomingCallDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Incoming Call'),
        content: Text('$_incomingCaller is calling you'),
        actions: [
          TextButton(
            onPressed: () {
              widget.socket.emit('reject_call', {
                'callerSocketId': _incomingCallerSocketId,
              });
              Navigator.pop(context);
              setState(() {
                _incomingCaller = null;
                _incomingCallerSocketId = null;
              });
            },
            child: const Text('Reject', style: TextStyle(color: Colors.red)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CallScreen(
                    username: widget.username,
                    socket: widget.socket,
                    isIncomingCall: true,
                    callerSocketId: _incomingCallerSocketId,
                  ),
                ),
              );
            },
            child: const Text('Answer', style: TextStyle(color: Colors.green)),
          ),
        ],
      ),
    );
  }

  void _callUser(String targetUser) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CallScreen(
          username: widget.username,
          socket: widget.socket,
          isIncomingCall: false,
          targetUser: targetUser,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Online Users'),
        backgroundColor: Colors.blue,
        actions: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Center(
              child: Text(
                'Welcome, ${widget.username}',
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.green.shade50,
            child: const Row(
              children: [
                Icon(Icons.circle, color: Colors.green, size: 12),
                SizedBox(width: 8),
                Text(
                  'You are online',
                  style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          Expanded(
            child: _onlineUsers.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.people_outline, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'No other users online',
                          style: TextStyle(fontSize: 18, color: Colors.grey),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Wait for someone to join or share the app with friends!',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: _onlineUsers.length,
                    itemBuilder: (context, index) {
                      final user = _onlineUsers[index];
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.blue,
                          child: Text(
                            user[0].toUpperCase(),
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                        title: Text(user),
                        subtitle: const Text('Online'),
                        trailing: ElevatedButton.icon(
                          onPressed: () => _callUser(user),
                          icon: const Icon(Icons.video_call, size: 18),
                          label: const Text('Call'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class CallScreen extends StatefulWidget {
  final String username;
  final IO.Socket socket;
  final bool isIncomingCall;
  final String? callerSocketId;
  final String? targetUser;

  const CallScreen({
    super.key,
    required this.username,
    required this.socket,
    required this.isIncomingCall,
    this.callerSocketId,
    this.targetUser,
  });

  @override
  _CallScreenState createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  final _localRenderer = RTCVideoRenderer();
  final _remoteRenderer = RTCVideoRenderer();
  MediaStream? _localStream;
  RTCPeerConnection? _peerConnection;
  bool _isInCall = false;
  bool _isCalling = false;
  String? _currentCaller;
  String? _currentCallerSocketId;
  String? _currentTargetSocketId;

  @override
  void initState() {
    super.initState();
    _initCall();
  }

  Future<void> _initCall() async {
    await _initRenderers();
    await _getUserMedia();
    _initSocket();
    await _createPeerConnection();
    
    if (widget.isIncomingCall) {
      // Answer incoming call
      _currentCallerSocketId = widget.callerSocketId;
      _answerCall();
        } else {
      // Make outgoing call
      _callUser();
    }
  }

  Future<void> _initRenderers() async {
    await _localRenderer.initialize();
    await _remoteRenderer.initialize();
  }

  Future<void> _getUserMedia() async {
    final Map<String, dynamic> constraints = {
      'audio': true,
      'video': {
        'facingMode': 'user',
        'width': {'min': 320, 'ideal': 640, 'max': 1280},
        'height': {'min': 240, 'ideal': 480, 'max': 720},
        'frameRate': {'min': 15, 'ideal': 30, 'max': 30},
      },
    };
    try {
      print('🎥 Requesting camera and microphone access...');
      _localStream = await navigator.mediaDevices.getUserMedia(constraints);
      print('🎥 Local stream created: ${_localStream!.id}');
      print('🎥 Local stream tracks: ${_localStream!.getTracks().length}');
      for (var track in _localStream!.getTracks()) {
        print('🎥 Local track: ${track.kind} - ${track.id}');
      }
      _localRenderer.srcObject = _localStream;
      setState(() {});
      print('🎥 Local video renderer set up');
    } catch (e) {
      print('❌ Error getting userMedia: $e');
    }
  }

  void _initSocket() {
    widget.socket.on('call_answered', (data) {
      print('✅ Call answered: $data');
      if (mounted) {
        _currentTargetSocketId = data['answererSocketId'];
        _isInCall = true;
        setState(() {});
        // Start the call process
        _startCall();
      }
    });

    widget.socket.on('call_rejected', (data) {
      print('❌ Call rejected');
      if (mounted) {
        _showCallRejectedDialog();
      }
    });

    widget.socket.on('webrtc_offer', (data) {
      print('📞 Received offer: $data');
      _handleOffer(data['offer'], data['fromSocketId']);
    });

    widget.socket.on('webrtc_answer', (data) {
      print('📞 Received answer: $data');
      _handleAnswer(data['answer']);
    });

    widget.socket.on('webrtc_ice_candidate', (data) {
      print('🧊 Received ICE candidate: $data');
      _handleIceCandidate(data['candidate']);
    });
  }

  Future<void> _createPeerConnection() async {
    final configuration = {
      'iceServers': [
        {'urls': 'stun:stun.l.google.com:19302'},
      ]
    };

    _peerConnection = await createPeerConnection(configuration);

    _peerConnection?.onIceCandidate = (candidate) {
      print('🧊 Sending ICE candidate: $candidate');
      widget.socket.emit('webrtc_ice_candidate', {
        'targetSocketId': _currentTargetSocketId ?? _currentCallerSocketId,
        'candidate': candidate.toMap(),
      });
    };

    _peerConnection?.onConnectionState = (state) {
      print('🔗 Connection state: $state');
    };

    _peerConnection?.onTrack = (RTCTrackEvent event) {
      print('🎥 Track received: ${event.track?.kind}');
      if (event.streams.isNotEmpty) {
        print('🎥 Remote stream received via onTrack: ${event.streams[0].id}');
        _remoteRenderer.srcObject = event.streams[0];
        setState(() {});
      }
    };

    _peerConnection?.onAddStream = (MediaStream stream) {
      print('🎥 Remote stream received via onAddStream: ${stream.id}');
      print('🎥 Stream tracks: ${stream.getTracks().length}');
      _remoteRenderer.srcObject = stream;
      setState(() {});
    };

    if (_localStream != null) {
      print('🎥 Adding local stream tracks to peer connection...');
      _localStream!.getTracks().forEach((track) {
        print('🎥 Adding track: ${track.kind} - ${track.id}');
        _peerConnection?.addTrack(track, _localStream!);
      });
    }
  }

  void _callUser() {
    if (widget.targetUser != null) {
      setState(() {
        _isCalling = true;
      });
      widget.socket.emit('call_user', {
        'targetUser': widget.targetUser,
        'caller': widget.username,
      });
    }
  }

  void _answerCall() {
    widget.socket.emit('answer_call', {
      'callerSocketId': _currentCallerSocketId,
    });
    _isInCall = true;
    setState(() {});
    // Start the call process for incoming calls
    _startCall();
  }

  Future<void> _startCall() async {
    if (_peerConnection == null) return;
    
    try {
      // Create and send offer
      final offer = await _peerConnection!.createOffer();
      await _peerConnection!.setLocalDescription(offer);
      
      print('📞 Sending offer: ${offer.toMap()}');
      widget.socket.emit('webrtc_offer', {
        'targetSocketId': _currentTargetSocketId ?? _currentCallerSocketId,
        'offer': offer.toMap(),
      });
    } catch (e) {
      print('❌ Error creating offer: $e');
    }
  }

  Future<void> _handleOffer(dynamic offer, String fromSocketId) async {
    try {
      _currentCallerSocketId = fromSocketId;
      await _peerConnection?.setRemoteDescription(RTCSessionDescription(
        offer['sdp'],
        offer['type'],
      ));
      
      final answer = await _peerConnection?.createAnswer();
      if (answer != null) {
        await _peerConnection?.setLocalDescription(answer);
        
        print('📞 Sending answer: ${answer.toMap()}');
        widget.socket.emit('webrtc_answer', {
          'targetSocketId': fromSocketId,
          'answer': answer.toMap(),
        });
      }
    } catch (e) {
      print('❌ Error handling offer: $e');
    }
  }

  Future<void> _handleAnswer(dynamic answer) async {
    try {
      print('📞 Setting remote description with answer');
      await _peerConnection?.setRemoteDescription(RTCSessionDescription(
        answer['sdp'],
        answer['type'],
      ));
      print('✅ Remote description set successfully');
    } catch (e) {
      print('❌ Error handling answer: $e');
    }
  }

  Future<void> _handleIceCandidate(dynamic candidate) async {
    try {
      print('🧊 Adding ICE candidate: $candidate');
      await _peerConnection?.addCandidate(RTCIceCandidate(
        candidate['candidate'],
        candidate['sdpMid'],
        candidate['sdpMLineIndex'],
      ));
      print('✅ ICE candidate added successfully');
    } catch (e) {
      print('❌ Error adding ICE candidate: $e');
    }
  }

  void _showCallRejectedDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Call Rejected'),
        content: const Text('The user rejected your call'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _endCall() {
    _peerConnection?.close();
    _localStream?.dispose();
    _localRenderer.dispose();
    _remoteRenderer.dispose();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isIncomingCall ? 'Incoming Call' : 'Calling...'),
        backgroundColor: Colors.blue,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.blue, Colors.purple],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    // Remote video (full screen)
                    if (_isInCall && _remoteRenderer.srcObject != null)
                      Container(
                        width: double.infinity,
                        height: double.infinity,
                        child: RTCVideoView(_remoteRenderer),
                      ),
                    
                    // Local video (small overlay)
                    if (_localRenderer.srcObject != null)
                      Positioned(
                        top: 20,
                        right: 20,
                        child: Container(
                          width: 120,
                          height: 160,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: RTCVideoView(_localRenderer),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              
              // Call controls
              Container(
                padding: const EdgeInsets.all(20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    // End call button
                    FloatingActionButton(
                      onPressed: _endCall,
                      backgroundColor: Colors.red,
                      child: const Icon(Icons.call_end, color: Colors.white),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    // Remove socket listeners
    widget.socket.off('call_answered');
    widget.socket.off('call_rejected');
    widget.socket.off('webrtc_offer');
    widget.socket.off('webrtc_answer');
    widget.socket.off('webrtc_ice_candidate');
    
    _peerConnection?.close();
    _localStream?.dispose();
    _localRenderer.dispose();
    _remoteRenderer.dispose();
    super.dispose();
  }
}