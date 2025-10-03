import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/connectivity_service.dart';
import '../services/offline_service.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _messageController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final firestoreService = Provider.of<FirestoreService>(context);
    final connectivity = Provider.of<ConnectivityService>(context);

    return Column(
      children: [
        // Offline indicator
        if (!connectivity.isOnline)
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(8),
            color: Colors.orange,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.wifi_off, size: 16, color: Colors.white),
                SizedBox(width: 8),
                Text(
                  'You are offline - Showing cached data',
                  style: TextStyle(color: Colors.white, fontSize: 12),
                ),
              ],
            ),
          ),

        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: OfflineService.getCachedOrLiveStream(
              'chat',
              query: FirebaseFirestore.instance
                  .collection('chat')
                  .orderBy('ts', descending: false),
              context: context,
            ),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _buildErrorWidget(snapshot.error!, connectivity.isOnline);
              }

              if (snapshot.connectionState == ConnectionState.waiting &&
                  connectivity.isOnline) {
                return Center(child: CircularProgressIndicator());
              }

              final messages = snapshot.data?.docs ?? [];

              if (messages.isEmpty && !connectivity.isOnline) {
                return _buildNoCachedDataWidget();
              }

              return ListView.builder(
                padding: EdgeInsets.all(16),
                reverse: false,
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final message = messages[index];
                  final data = message.data() as Map<String, dynamic>;
                  final isMe = data['fromUid'] == authService.currentUser?.uid;

                  return ChatBubble(
                    message: data['text'] ?? '',
                    email: data['fromEmail'] ?? '',
                    timestamp: data['ts'],
                    isMe: isMe,
                    isAdmin: authService.isAdmin,
                    isOnline: connectivity.isOnline,
                    onDelete: connectivity.isOnline
                        ? () => firestoreService.deleteMessage(message.id)
                        : null,
                  );
                },
              );
            },
          ),
        ),

        // Message input with offline handling
        _buildMessageInput(authService, firestoreService, connectivity.isOnline),
      ],
    );
  }

  Widget _buildErrorWidget(dynamic error, bool isOnline) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 64,
            color: Colors.red,
          ),
          SizedBox(height: 16),
          Text(
            'Error loading messages',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(
            error.toString(),
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
          if (!isOnline) ...[
            SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => setState(() {}),
              child: Text('Retry with cached data'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNoCachedDataWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.wifi_off, size: 64, color: Colors.grey),
          SizedBox(height: 16),
          Text(
            'No cached messages available',
            style: TextStyle(fontSize: 16, color: Colors.grey),
          ),
          SizedBox(height: 8),
          Text(
            'Connect to the internet to load messages',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageInput(AuthService authService, FirestoreService firestoreService, bool isOnline) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 4,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              decoration: InputDecoration(
                hintText: isOnline ? 'Type your message...' : 'Offline - Connect to send',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                contentPadding: EdgeInsets.symmetric(horizontal: 16),
              ),
              enabled: isOnline,
              onSubmitted: isOnline ? (_) => _sendMessage(authService, firestoreService) : null,
            ),
          ),
          SizedBox(width: 8),
          CircleAvatar(
            backgroundColor: isOnline ? Color(0xFF007BFF) : Colors.grey,
            child: IconButton(
              icon: Icon(Icons.send, color: Colors.white),
              onPressed: isOnline ? () => _sendMessage(authService, firestoreService) : null,
            ),
          ),
        ],
      ),
    );
  }

  void _sendMessage(AuthService authService, FirestoreService firestoreService) {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    firestoreService.sendMessage(
      text,
      authService.currentUser!.uid,
      authService.currentUser!.email!,
    );
    _messageController.clear();
  }
}

class ChatBubble extends StatelessWidget {
  final String message;
  final String email;
  final dynamic timestamp;
  final bool isMe;
  final bool isAdmin;
  final bool isOnline;
  final VoidCallback? onDelete;

  const ChatBubble({
    required this.message,
    required this.email,
    required this.timestamp,
    required this.isMe,
    required this.isAdmin,
    required this.isOnline,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isMe && isAdmin && isOnline)
            IconButton(
              icon: Icon(Icons.delete, color: Colors.red, size: 16),
              onPressed: onDelete,
            ),
          Flexible(
            child: Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isMe ? Color(0xFFE0FFE0) : Color(0xFFF0F0F0),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                  bottomLeft: isMe ? Radius.circular(16) : Radius.circular(4),
                  bottomRight: isMe ? Radius.circular(4) : Radius.circular(16),
                ),
                border: !isOnline ? Border.all(color: Colors.grey) : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isMe)
                    Text(
                      email.split('@').first,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                  Text(message),
                  SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        _formatTimestamp(timestamp),
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey,
                        ),
                      ),
                      if (!isOnline) ...[
                        SizedBox(width: 4),
                        Icon(Icons.wifi_off, size: 10, color: Colors.grey),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (isMe && isAdmin && isOnline)
            IconButton(
              icon: Icon(Icons.delete, color: Colors.red, size: 16),
              onPressed: onDelete,
            ),
        ],
      ),
    );
  }

  String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null) return 'cached';
    try {
      final date = timestamp.toDate();
      return '${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return 'cached';
    }
  }
}