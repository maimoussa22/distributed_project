enum ChatMessageType { text, system, file, voice }
enum ChatRoomType { group, private }

class ChatMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String roomId;
  final ChatRoomType roomType;
  final ChatMessageType type;
  final String text;
  final DateTime createdAt;
  final String? fileName;
  final int? fileSize;
  final String? localPath;
  final String? targetPeerId;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.roomId,
    required this.roomType,
    required this.type,
    required this.text,
    required this.createdAt,
    this.fileName,
    this.fileSize,
    this.localPath,
    this.targetPeerId,
  });

  bool get isSystem => type == ChatMessageType.system;

  Map<String, dynamic> toJson({String? base64Data}) => {
        'kind': 'message',
        'id': id,
        'senderId': senderId,
        'senderName': senderName,
        'roomId': roomId,
        'roomType': roomType.name,
        'type': type.name,
        'text': text,
        'createdAt': createdAt.toIso8601String(),
        'fileName': fileName,
        'fileSize': fileSize,
        'targetPeerId': targetPeerId,
        'base64Data': base64Data,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json, {String? localPath}) {
    return ChatMessage(
      id: json['id'] as String,
      senderId: json['senderId'] as String,
      senderName: json['senderName'] as String,
      roomId: json['roomId'] as String,
      roomType: ChatRoomType.values.firstWhere((e) => e.name == json['roomType']),
      type: ChatMessageType.values.firstWhere((e) => e.name == json['type']),
      text: (json['text'] as String?) ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      fileName: json['fileName'] as String?,
      fileSize: json['fileSize'] as int?,
      targetPeerId: json['targetPeerId'] as String?,
      localPath: localPath,
    );
  }
}
