import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import '../models/chat_message.dart';
import '../utils/file_utils.dart';

class MessageBubble extends StatefulWidget {
  final ChatMessage message;
  final bool isMine;
  const MessageBubble({super.key, required this.message, required this.isMine});

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble> {
  final player = AudioPlayer();
  bool playing = false;

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final msg = widget.message;
    if (msg.isSystem) {
      return Center(
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(color: const Color(0xFFE9ECF5), borderRadius: BorderRadius.circular(100)),
          child: Text(msg.text, style: const TextStyle(color: Colors.black54, fontSize: 12)),
        ),
      );
    }

    final bg = widget.isMine ? const Color(0xFF4F7CFF) : Colors.white;
    final fg = widget.isMine ? Colors.white : Colors.black87;
    return Align(
      alignment: widget.isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 520),
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(22),
            topRight: const Radius.circular(22),
            bottomLeft: Radius.circular(widget.isMine ? 22 : 6),
            bottomRight: Radius.circular(widget.isMine ? 6 : 22),
          ),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(.04), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(msg.senderName, style: TextStyle(fontWeight: FontWeight.w800, color: fg.withOpacity(.85), fontSize: 12)),
            const SizedBox(height: 6),
            _content(msg, fg),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.bottomRight,
              child: Text(DateFormat('HH:mm').format(msg.createdAt), style: TextStyle(color: fg.withOpacity(.65), fontSize: 11)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(ChatMessage msg, Color fg) {
    switch (msg.type) {
      case ChatMessageType.text:
        return Text(msg.text, style: TextStyle(color: fg, fontSize: 15, height: 1.35));
      case ChatMessageType.file:
        return InkWell(
          onTap: msg.localPath == null ? null : () => OpenFilex.open(msg.localPath!),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.insert_drive_file_rounded, color: fg),
            const SizedBox(width: 10),
            Flexible(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(msg.fileName ?? 'File', style: TextStyle(color: fg, fontWeight: FontWeight.w700)),
              Text(FileUtils.formatBytes(msg.fileSize ?? 0), style: TextStyle(color: fg.withOpacity(.75), fontSize: 12)),
            ])),
          ]),
        );
      case ChatMessageType.voice:
        return InkWell(
          onTap: () async {
            if (msg.localPath == null) return;
            if (playing) {
              await player.stop();
            } else {
              await player.play(DeviceFileSource(msg.localPath!));
              player.onPlayerComplete.first.then((_) { if (mounted) setState(() => playing = false); });
            }
            if (mounted) setState(() => playing = !playing);
          },
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(playing ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded, color: fg, size: 34),
            const SizedBox(width: 10),
            Text('Voice message', style: TextStyle(color: fg, fontWeight: FontWeight.w700)),
            const SizedBox(width: 8),
            Text(FileUtils.formatBytes(msg.fileSize ?? 0), style: TextStyle(color: fg.withOpacity(.75), fontSize: 12)),
          ]),
        );
      case ChatMessageType.system:
        return const SizedBox.shrink();
    }
  }
}
