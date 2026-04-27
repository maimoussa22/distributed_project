import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/network/lan_chat_service.dart';
import '../providers/chat_provider.dart';
import 'chat_page.dart';

class LobbyPage extends StatelessWidget {
  const LobbyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(title: const Text('Lobby')),
        body: Consumer<ChatProvider>(
          builder: (context, provider, _) {
            final users = provider.onlineUsers.values.toList()..sort((a, b) => a.name.compareTo(b.name));
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFF4F7CFF), Color(0xFF79A7FF)]),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Hello, ${provider.self?.name ?? ''}', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 6),
                            Text('${users.length} online user(s) found on LAN', style: const TextStyle(color: Colors.white70)),
                            const SizedBox(height: 18),
                            FilledButton.tonalIcon(
                              onPressed: () {
                                provider.openRoom(LanChatService.groupRoomId);
                                Navigator.push(context, MaterialPageRoute(builder: (_) => const ChatPage.group()));
                              },
                              icon: const Icon(Icons.groups_rounded),
                              label: const Text('Join Group Chat'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                      const Text('Online users', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 12),
                      Expanded(
                        child: users.isEmpty
                            ? const Center(child: Text('Waiting for users on the same Wi‑Fi...', style: TextStyle(color: Colors.black54)))
                            : ListView.separated(
                                itemCount: users.length,
                                separatorBuilder: (_, __) => const SizedBox(height: 10),
                                itemBuilder: (context, index) {
                                  final user = users[index];
                                  final roomId = provider.privateRoomFor(user);
                                  final unread = provider.unread[roomId] ?? 0;
                                  return ListTile(
                                    tileColor: Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                                    leading: const CircleAvatar(backgroundColor: Color(0xFFEAF0FF), child: Icon(Icons.person, color: Color(0xFF4F7CFF))),
                                    title: Text(user.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                                    subtitle: Text(user.ip),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (unread > 0) Badge(label: Text('$unread')),
                                        const SizedBox(width: 8),
                                        const Icon(Icons.chevron_right),
                                      ],
                                    ),
                                    onTap: () {
                                      provider.openRoom(roomId);
                                      Navigator.push(context, MaterialPageRoute(builder: (_) => ChatPage.private(peer: user)));
                                    },
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
