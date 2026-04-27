import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/chat_provider.dart';
import 'lobby_page.dart';

class JoinPage extends StatefulWidget {
  const JoinPage({super.key});
  @override
  State<JoinPage> createState() => _JoinPageState();
}

class _JoinPageState extends State<JoinPage> {
  final controller = TextEditingController();
  bool loading = false;

  Future<void> connect() async {
    if (controller.text.trim().length < 2) return;
    setState(() => loading = true);
    await context.read<ChatProvider>().connect(controller.text);
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LobbyPage()));
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.06,
              vertical: height * 0.04,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: width < 600 ? double.infinity : 460,
              ),
              child: Card(
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(width * 0.07),
                ),
                child: Padding(
                  padding: EdgeInsets.all(width * 0.07),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: EdgeInsets.all(width * 0.04),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF0FF),
                          borderRadius: BorderRadius.circular(width * 0.06),
                        ),
                        child: Icon(
                          Icons.hub_rounded,
                          size: width < 600 ? width * 0.11 : 42,
                          color: const Color(0xFF4F7CFF),
                        ),
                      ),
                      SizedBox(height: height * 0.03),
                      Text(
                        'LAN P2P Chat',
                        style: TextStyle(
                          fontSize: width < 600 ? width * 0.085 : 34,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: height * 0.01),
                      Text(
                        'Chat with nearby devices without internet or a server.',
                        style: TextStyle(
                          color: Colors.black54,
                          fontSize: width < 600 ? width * 0.038 : 15,
                        ),
                      ),
                      SizedBox(height: height * 0.035),
                      TextField(
                        controller: controller,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => connect(),
                        decoration: InputDecoration(
                          labelText: 'Display name',
                          prefixIcon: const Icon(Icons.person_outline),
                          filled: true,
                          fillColor: const Color(0xFFF7F8FC),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(width * 0.045),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      SizedBox(height: height * 0.025),
                      SizedBox(
                        width: double.infinity,
                        height: width < 600 ? height * 0.065 : 54,
                        child: FilledButton.icon(
                          onPressed: loading ? null : connect,
                          icon: loading
                              ? SizedBox(
                            width: width * 0.045,
                            height: width * 0.045,
                            child: const CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                              : const Icon(Icons.login),
                          label: Text(
                            'Connect',
                            style: TextStyle(
                              fontSize: width < 600 ? width * 0.042 : 16,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
