# LAN P2P Chat

A serverless Flutter LAN chat app for Windows and Android.

## Features
- No server required.
- UDP broadcast discovery on the local network.
- TCP peer-to-peer message delivery.
- Group chat and private chats.
- Text messages, emoji picker, file sharing, and voice notes.
- Online users list with join/leave system messages.
- Light theme only and forced LTR layout.

## Run
```bash
flutter pub get
flutter run -d windows
flutter run -d android
```

## Android notes
Use a real device on the same Wi-Fi network. Emulator-to-device LAN discovery is unreliable unless bridged.

## Windows firewall
Allow the app through Windows Defender Firewall when prompted. Without firewall permission, peers may discover each other but TCP transfer may fail.

## Ports
- UDP discovery: `45678`
- TCP chat/file transfer: `45679`

You can change ports from `lib/core/network/lan_chat_service.dart`.
