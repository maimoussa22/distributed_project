import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../../models/chat_message.dart';
import '../../models/peer_user.dart';

class LanChatService {
  static const int udpPort = 45678;
  static const int tcpPort = 45679;
  static const String groupRoomId = 'group';

  final StreamController<PeerUser> _peerSeen = StreamController.broadcast();
  final StreamController<ChatMessage> _messageReceived = StreamController.broadcast();
  final StreamController<String> _peerGone = StreamController.broadcast();

  Stream<PeerUser> get peerSeen => _peerSeen.stream;
  Stream<ChatMessage> get messageReceived => _messageReceived.stream;
  Stream<String> get peerGone => _peerGone.stream;

  RawDatagramSocket? _udp;
  ServerSocket? _server;
  Timer? _broadcastTimer;
  Timer? _cleanupTimer;
  late PeerUser self;
  final Map<String, PeerUser> peers = {};

  Future<void> start(String displayName) async {
    final id = '${DateTime.now().microsecondsSinceEpoch}-${Platform.localHostname}';
    final ip = await _localIp() ?? '0.0.0.0';
    self = PeerUser(id: id, name: displayName, ip: ip, tcpPort: tcpPort, lastSeen: DateTime.now());

    _server = await ServerSocket.bind(InternetAddress.anyIPv4, tcpPort, shared: true);
    _server!.listen(_handleClient, onError: (_) {});

    _udp = await RawDatagramSocket.bind(InternetAddress.anyIPv4, udpPort, reuseAddress: true, reusePort: true);
    _udp!.broadcastEnabled = true;
    _udp!.listen((event) {
      if (event == RawSocketEvent.read) {
        final datagram = _udp!.receive();
        if (datagram == null) return;
        _handleDiscovery(datagram);
      }
    });

    _broadcastPresence();
    _broadcastTimer = Timer.periodic(const Duration(seconds: 2), (_) => _broadcastPresence());
    _cleanupTimer = Timer.periodic(const Duration(seconds: 4), (_) => _cleanupPeers());
  }

  Future<void> stop() async {
    _broadcast({'kind': 'bye', ...self.toJson()});
    _broadcastTimer?.cancel();
    _cleanupTimer?.cancel();
    _udp?.close();
    await _server?.close();
  }

  void _broadcastPresence() => _broadcast({'kind': 'hello', ...self.toJson()});

  void _broadcast(Map<String, dynamic> data) {
    final bytes = utf8.encode(jsonEncode(data));
    _udp?.send(bytes, InternetAddress('255.255.255.255'), udpPort);
  }

  void _handleDiscovery(Datagram datagram) {
    try {
      final json = jsonDecode(utf8.decode(datagram.data)) as Map<String, dynamic>;
      final kind = json['kind'];
      final id = json['id'];
      if (id == null || id == self.id) return;
      if (kind == 'bye') {
        peers.remove(id);
        _peerGone.add(id as String);
        return;
      }
      if (kind == 'hello') {
        final peer = PeerUser.fromJson(json, datagram.address.address);
        peers[peer.id] = peer;
        _peerSeen.add(peer);
      }
    } catch (_) {}
  }

  void _cleanupPeers() {
    final now = DateTime.now();
    final expired = peers.values.where((p) => now.difference(p.lastSeen).inSeconds > 7).toList();
    for (final peer in expired) {
      peers.remove(peer.id);
      _peerGone.add(peer.id);
    }
  }

  Future<void> sendMessage(ChatMessage message, {List<int>? fileBytes}) async {
    final payload = message.toJson(base64Data: fileBytes == null ? null : base64Encode(fileBytes));
    if (message.roomType == ChatRoomType.group) {
      for (final peer in peers.values) {
        await _sendPayload(peer, payload);
      }
    } else {
      final peer = peers[message.targetPeerId];
      if (peer != null) await _sendPayload(peer, payload);
    }
  }

  Future<void> _sendPayload(PeerUser peer, Map<String, dynamic> payload) async {
    try {
      final socket = await Socket.connect(peer.ip, peer.tcpPort, timeout: const Duration(seconds: 3));
      socket.add(utf8.encode('${jsonEncode(payload)}\n'));
      await socket.flush();
      await socket.close();
    } catch (_) {}
  }

  void _handleClient(Socket socket) {
    String buffer = '';

    socket.cast<List<int>>().transform(utf8.decoder).listen(
          (chunk) async {
        buffer += chunk;

        while (buffer.contains('\n')) {
          final index = buffer.indexOf('\n');
          final line = buffer.substring(0, index).trim();

          buffer = buffer.substring(index + 1);

          if (line.isNotEmpty) {
            await _handleIncomingLine(line);
          }
        }
      },
      onError: (_) {},
      onDone: () => socket.destroy(),
    );
  }
  Future<void> _handleIncomingLine(String line) async {
    try {
      final json = jsonDecode(line) as Map<String, dynamic>;
      if (json['kind'] != 'message') return;
      String? savedPath;
      final base64Data = json['base64Data'] as String?;
      final fileName = json['fileName'] as String?;
      if (base64Data != null && fileName != null) {
        final dir = await getApplicationDocumentsDirectory();
        final safeName = fileName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
        final file = File('${dir.path}/${DateTime.now().millisecondsSinceEpoch}_$safeName');
        await file.writeAsBytes(base64Decode(base64Data), flush: true);
        savedPath = file.path;
      }
      _messageReceived.add(ChatMessage.fromJson(json, localPath: savedPath));
    } catch (_) {}
  }

  Future<String?> _localIp() async {
    final interfaces = await NetworkInterface.list(type: InternetAddressType.IPv4, includeLoopback: false);
    for (final interface in interfaces) {
      for (final addr in interface.addresses) {
        if (!addr.isLoopback) return addr.address;
      }
    }
    return null;
  }
}
