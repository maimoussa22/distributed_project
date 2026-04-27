import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/network/lan_chat_service.dart';
import '../models/peer_user.dart';
import '../providers/chat_provider.dart';
import '../widgets/message_bubble.dart';

class ChatPage extends StatefulWidget {
  final PeerUser? peer;
  const ChatPage.group({super.key}) : peer = null;
  const ChatPage.private({super.key, required this.peer});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final controller = TextEditingController();
  bool showEmoji = false;
  final emojis = ['😀','😂','😍','🥰','😎','😭','👍','🙏','🔥','🎉','❤️','✅','✨','😅','🤔','🙌','💬','📎','🚀','🌟'];

  String roomId(ChatProvider p) => widget.peer == null ? LanChatService.groupRoomId : p.privateRoomFor(widget.peer!);

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Consumer<ChatProvider>(builder: (context, provider, _) {
        final id = roomId(provider);
        final msgs = provider.messages[id] ?? [];
        return Scaffold(
          appBar: AppBar(
            title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(widget.peer == null ? 'Group Chat' : widget.peer!.name, style: const TextStyle(fontWeight: FontWeight.w800)),
              Text(widget.peer == null ? 'Public LAN room' : widget.peer!.ip, style: const TextStyle(fontSize: 12, color: Colors.black54)),
            ]),
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 950),
              child: Column(
                children: [
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      itemCount: msgs.length,
                      itemBuilder: (context, index) => MessageBubble(message: msgs[index], isMine: msgs[index].senderId == provider.self?.id),
                    ),
                  ),
                  if (showEmoji)
                    Container(
                      height: 110,
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
                      child: GridView.count(
                        crossAxisCount: 10,
                        children: emojis.map((e) => InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => controller.text = '${controller.text}$e',
                          child: Center(child: Text(e, style: const TextStyle(fontSize: 24))),
                        )).toList(),
                      ),
                    ),
                  _composer(provider, id),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _composer(ChatProvider provider, String id) {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        margin: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28), boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(.05), blurRadius: 18, offset: const Offset(0, 6)),
        ]),
        child: Row(
          children: [
            IconButton(onPressed: () => setState(() => showEmoji = !showEmoji), icon: const Icon(Icons.emoji_emotions_outlined)),
            IconButton(onPressed: () => provider.pickAndSendFile(roomId: id, peer: widget.peer), icon: const Icon(Icons.attach_file_rounded)),
            IconButton(
              tooltip: provider.isRecording ? 'Stop and send' : 'Record voice',
              onPressed: () => provider.isRecording ? provider.stopAndSendRecording(roomId: id, peer: widget.peer) : provider.startRecording(),
              icon: Icon(provider.isRecording ? Icons.stop_circle_rounded : Icons.mic_none_rounded, color: provider.isRecording ? Colors.red : null),
            ),
            Expanded(
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: provider.isRecording ? 'Recording...' : 'Type a message',
                  border: InputBorder.none,
                ),
                onSubmitted: (_) => _send(provider, id),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(shape: const CircleBorder(), padding: const EdgeInsets.all(15)),
              onPressed: () => _send(provider, id),
              child: const Icon(Icons.send_rounded),
            ),
          ],
        ),
      ),
    );
  }

  void _send(ChatProvider provider, String id) {
    provider.sendText(roomId: id, text: controller.text, peer: widget.peer);
    controller.clear();
  }
}
