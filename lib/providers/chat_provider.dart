import 'dart:async';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'package:uuid/uuid.dart';
import '../core/network/lan_chat_service.dart';
import '../models/chat_message.dart';
import '../models/peer_user.dart';

class ChatProvider extends ChangeNotifier {
  final LanChatService service = LanChatService();
  final _uuid = const Uuid();
  final AudioRecorder recorder = AudioRecorder();

  bool isConnected = false;
  bool isRecording = false;
  String? recordingPath;
  PeerUser? self;
  final Map<String, PeerUser> onlineUsers = {};
  final Map<String, List<ChatMessage>> messages = {LanChatService.groupRoomId: []};
  final Map<String, int> unread = {};
  String currentRoomId = LanChatService.groupRoomId;

  StreamSubscription? _peerSub;
  StreamSubscription? _goneSub;
  StreamSubscription? _msgSub;

  Future<void> connect(String name) async {
    await Permission.microphone.request();
    await Permission.storage.request();
    await Permission.photos.request();
    await service.start(name.trim());
    self = service.self;
    isConnected = true;
    _listen();
    _system(LanChatService.groupRoomId, 'You joined the LAN chat');
    notifyListeners();
  }

  void _listen() {
    _peerSub = service.peerSeen.listen((peer) {
      final isNew = !onlineUsers.containsKey(peer.id);
      onlineUsers[peer.id] = peer;
      if (isNew) _system(LanChatService.groupRoomId, '${peer.name} joined');
      notifyListeners();
    });
    _goneSub = service.peerGone.listen((id) {
      final old = onlineUsers.remove(id);
      if (old != null) _system(LanChatService.groupRoomId, '${old.name} left');
      notifyListeners();
    });
    _msgSub = service.messageReceived.listen((message) {
      final roomId = message.roomType == ChatRoomType.private ? _privateRoomId(message.senderId) : LanChatService.groupRoomId;
      messages.putIfAbsent(roomId, () => []);
      messages[roomId]!.add(message);
      if (currentRoomId != roomId) unread[roomId] = (unread[roomId] ?? 0) + 1;
      notifyListeners();
    });
  }

  String privateRoomFor(PeerUser peer) => _privateRoomId(peer.id);
  String _privateRoomId(String peerId) => 'private_$peerId';

  void openRoom(String roomId) {
    currentRoomId = roomId;
    unread[roomId] = 0;
    notifyListeners();
  }

  void _system(String roomId, String text) {
    messages.putIfAbsent(roomId, () => []);
    messages[roomId]!.add(ChatMessage(
      id: _uuid.v4(),
      senderId: 'system',
      senderName: 'System',
      roomId: roomId,
      roomType: roomId == LanChatService.groupRoomId ? ChatRoomType.group : ChatRoomType.private,
      type: ChatMessageType.system,
      text: text,
      createdAt: DateTime.now(),
    ));
  }

  Future<void> sendText({required String roomId, required String text, PeerUser? peer}) async {
    if (text.trim().isEmpty || self == null) return;
    final msg = ChatMessage(
      id: _uuid.v4(),
      senderId: self!.id,
      senderName: self!.name,
      roomId: roomId,
      roomType: peer == null ? ChatRoomType.group : ChatRoomType.private,
      type: ChatMessageType.text,
      text: text.trim(),
      createdAt: DateTime.now(),
      targetPeerId: peer?.id,
    );
    messages.putIfAbsent(roomId, () => []);
    messages[roomId]!.add(msg);
    notifyListeners();
    await service.sendMessage(msg);
  }

  Future<void> pickAndSendFile({required String roomId, PeerUser? peer}) async {
    final result = await FilePicker.pickFiles(withData: true);
    if (result == null || result.files.isEmpty || self == null) return;
    final picked = result.files.single;
    final bytes = picked.bytes ?? await File(picked.path!).readAsBytes();
    final type = _isAudio(picked.name) ? ChatMessageType.voice : ChatMessageType.file;
    final msg = ChatMessage(
      id: _uuid.v4(),
      senderId: self!.id,
      senderName: self!.name,
      roomId: roomId,
      roomType: peer == null ? ChatRoomType.group : ChatRoomType.private,
      type: type,
      text: '',
      createdAt: DateTime.now(),
      fileName: picked.name,
      fileSize: bytes.length,
      localPath: picked.path,
      targetPeerId: peer?.id,
    );
    messages.putIfAbsent(roomId, () => []);
    messages[roomId]!.add(msg);
    notifyListeners();
    await service.sendMessage(msg, fileBytes: bytes);
  }

  bool _isAudio(String name) {
    final n = name.toLowerCase();
    return n.endsWith('.m4a') || n.endsWith('.aac') || n.endsWith('.mp3') || n.endsWith('.wav');
  }

  Future<void> startRecording() async {
    if (!await recorder.hasPermission()) return;
    final dir = await getTemporaryDirectory();
    recordingPath = '${dir.path}/${DateTime.now().millisecondsSinceEpoch}.m4a';
    await recorder.start(const RecordConfig(encoder: AudioEncoder.aacLc), path: recordingPath!);
    isRecording = true;
    notifyListeners();
  }

  Future<void> stopAndSendRecording({required String roomId, PeerUser? peer}) async {
    final path = await recorder.stop();
    isRecording = false;
    notifyListeners();
    if (path == null || self == null) return;
    final file = File(path);
    final bytes = await file.readAsBytes();
    final name = 'voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
    final msg = ChatMessage(
      id: _uuid.v4(),
      senderId: self!.id,
      senderName: self!.name,
      roomId: roomId,
      roomType: peer == null ? ChatRoomType.group : ChatRoomType.private,
      type: ChatMessageType.voice,
      text: '',
      createdAt: DateTime.now(),
      fileName: name,
      fileSize: bytes.length,
      localPath: path,
      targetPeerId: peer?.id,
    );
    messages.putIfAbsent(roomId, () => []);
    messages[roomId]!.add(msg);
    notifyListeners();
    await service.sendMessage(msg, fileBytes: bytes);
  }

  @override
  void dispose() {
    _peerSub?.cancel();
    _goneSub?.cancel();
    _msgSub?.cancel();
    recorder.dispose();
    service.stop();
    super.dispose();
  }
}
