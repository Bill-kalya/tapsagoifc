import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../services/connectivity_service.dart';
import '../services/firestore_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';

/// The club chat.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _text = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _text.text.trim();
    if (text.isEmpty) return;
    final auth = Provider.of<AuthService>(context, listen: false);
    final db = Provider.of<FirestoreService>(context, listen: false);
    _text.clear();
    try {
      await db.sendMessage(text, auth.currentUser!.uid, auth.currentUser!.email!);
    } catch (e) {
      if (mounted) {
        _text.text = text;
        showMessage(context, friendlyError(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    final db = Provider.of<FirestoreService>(context, listen: false);
    final online = Provider.of<ConnectivityService>(context).isOnline;

    return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        child: Glass(
          blur: true,
          radius: Radii.chrome,
          opacity: 0.45,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                child: PageHeader(title: 'Club chat', subtitle: 'Talk with players, officials and supporters.'),
              ),
              Divider(height: 1, color: Colors.white.withValues(alpha: 0.7)),
              Expanded(
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: db.chat(),
                  builder: (context, snap) {
                    if (snap.hasError) return ErrorState(error: snap.error!, what: 'the chat');
                    if (!snap.hasData) return const Loading();
                    final docs = snap.data!.docs;
                    if (docs.isEmpty) {
                      return const EmptyState(
                        icon: Icons.forum_outlined,
                        title: 'No messages yet',
                        message: 'Say hello to the club. Your message appears here for every member.',
                      );
                    }
                    // Newest at the bottom; the list is reversed so it opens there.
                    final messages = docs.reversed.toList();
                    return ListView.builder(
                      controller: _scroll,
                      reverse: true,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      itemCount: messages.length,
                      itemBuilder: (context, i) {
                        final doc = messages[i];
                        final m = doc.data();
                        final mine = m['fromUid'] == auth.currentUser?.uid;
                        final older = i + 1 < messages.length ? messages[i + 1].data() : null;
                        final firstInRun = older == null || older['fromUid'] != m['fromUid'];
                        return _Bubble(
                          text: m['text'] ?? '',
                          author: (m['fromEmail'] ?? '').toString(),
                          time: (m['ts'] as Timestamp?)?.toDate(),
                          mine: mine,
                          showAuthor: firstInRun && !mine,
                          onDelete: (auth.isAdmin || mine) && online
                              ? () async {
                                  if (await confirmDelete(context,
                                      title: 'Delete message?', message: 'It will be removed for everyone.')) {
                                    await db.deleteMessage(doc.id);
                                  }
                                }
                              : null,
                        );
                      },
                    );
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.7)))),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _text,
                        enabled: online,
                        maxLength: 1000,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        decoration: InputDecoration(
                          counterText: '',
                          hintText: online ? 'Write a message' : 'You\'re offline. Connect to send messages.',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    IconButton.filled(
                      tooltip: 'Send',
                      style: IconButton.styleFrom(backgroundColor: Palette.blue, fixedSize: const Size(48, 48)),
                      onPressed: online ? _send : null,
                      icon: const Icon(Icons.send_rounded),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ));
  }
}

class _Bubble extends StatelessWidget {
  final String text;
  final String author;
  final DateTime? time;
  final bool mine;
  final bool showAuthor;
  final VoidCallback? onDelete;

  const _Bubble({
    required this.text,
    required this.author,
    required this.time,
    required this.mine,
    required this.showAuthor,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final bubble = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
        decoration: BoxDecoration(
          color: mine ? Palette.blue : Colors.white.withValues(alpha: 0.8),
          boxShadow: glassShadow(0.35),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(mine ? 18 : 4),
            bottomRight: Radius.circular(mine ? 4 : 18),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(text, style: TextStyle(color: mine ? Colors.white : Palette.night, fontSize: 15, height: 1.35)),
            const SizedBox(height: 4),
            Text(
              time == null ? 'Sending…' : DateFormat('d MMM, h:mm a').format(time!),
              style: TextStyle(fontSize: 11, color: mine ? Colors.white70 : Palette.muted),
            ),
          ],
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.only(top: showAuthor ? 12 : 3),
      child: Column(
        crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          if (showAuthor)
            Padding(
              padding: const EdgeInsets.only(left: 44, bottom: 4),
              child: Text(author.split('@').first,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Palette.muted)),
            ),
          Row(
            mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!mine) ...[
                showAuthor ? InitialsAvatar(name: author, size: 34) : const SizedBox(width: 34),
                const SizedBox(width: 10),
              ],
              Flexible(child: bubble),
              if (onDelete != null)
                IconButton(
                  tooltip: 'Delete message',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.delete_outline, size: 18, color: Palette.muted),
                  onPressed: onDelete,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
