import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../models/app_notification.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/common_widgets.dart';

/// Nhan tin truc tiep giua chu tro va nguoi thue (realtime qua Firestore).
class ChatScreen extends StatefulWidget {
  final String landlordId;
  final String tenantId;

  /// Ten nguoi dang chat cung (hien tren AppBar).
  final String partnerName;

  const ChatScreen({
    super.key,
    required this.landlordId,
    required this.tenantId,
    required this.partnerName,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _textCtrl = TextEditingController();
  late final Stream<List<ChatMessage>> _stream;
  late final String _chatId;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _chatId = FirestoreService.chatId(widget.landlordId, widget.tenantId);
    // Tao stream 1 lan trong initState de khong bi tao lai moi lan build.
    _stream = context.read<FirestoreService>().messages(_chatId);
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _textCtrl.text.trim();
    final me = context.read<AuthProvider>().user;
    if (text.isEmpty || me == null || _sending) return;

    setState(() => _sending = true);
    final receiverId = me.uid == widget.landlordId ? widget.tenantId : widget.landlordId;
    try {
      await context.read<FirestoreService>().sendMessage(
            chatId: _chatId,
            senderId: me.uid,
            senderName: me.name,
            receiverId: receiverId,
            text: text,
          );
      _textCtrl.clear();
    } catch (e) {
      if (mounted) showSnack(context, 'Không gửi được tin nhắn: $e', error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final myId = context.select<AuthProvider, String?>((a) => a.uid);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(widget.partnerName)),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Lỗi: ${snapshot.error}'));
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final messages = snapshot.data!;
                if (messages.isEmpty) {
                  return const EmptyView(
                    icon: AppIcon.chat,
                    message: 'Hãy gửi lời chào đầu tiên',
                  );
                }
                // reverse: tin moi nhat nam o duoi cung.
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(12),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final m = messages[index];
                    final mine = m.senderId == myId;
                    return Align(
                      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.75,
                        ),
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: mine ? scheme.primary : scheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment:
                              mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                          children: [
                            Text(
                              m.text,
                              style: TextStyle(color: mine ? scheme.onPrimary : scheme.onSurface),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              Formatters.time(m.createdAt),
                              style: TextStyle(
                                fontSize: 10,
                                color: (mine ? scheme.onPrimary : scheme.onSurface)
                                    .withValues(alpha: 0.7),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _textCtrl,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'Nhập tin nhắn...',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton.filled(
                    onPressed: _sending ? null : _send,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
