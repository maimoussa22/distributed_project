class PeerUser {
  final String id;
  final String name;
  final String ip;
  final int tcpPort;
  final DateTime lastSeen;

  const PeerUser({
    required this.id,
    required this.name,
    required this.ip,
    required this.tcpPort,
    required this.lastSeen,
  });

  PeerUser copyWith({String? name, String? ip, int? tcpPort, DateTime? lastSeen}) {
    return PeerUser(
      id: id,
      name: name ?? this.name,
      ip: ip ?? this.ip,
      tcpPort: tcpPort ?? this.tcpPort,
      lastSeen: lastSeen ?? this.lastSeen,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'ip': ip,
        'tcpPort': tcpPort,
      };

  factory PeerUser.fromJson(Map<String, dynamic> json, String fallbackIp) {
    return PeerUser(
      id: json['id'] as String,
      name: json['name'] as String,
      ip: (json['ip'] as String?)?.isNotEmpty == true ? json['ip'] as String : fallbackIp,
      tcpPort: json['tcpPort'] as int,
      lastSeen: DateTime.now(),
    );
  }
}
