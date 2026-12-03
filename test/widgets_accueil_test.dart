import 'dart:convert';

import 'package:droplet/core/providers/mesh_provider.dart';
import 'package:droplet/core/services/widgets_accueil.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('le résumé des widgets ne contient jamais le texte des messages', () {
    final c = Conversation(
      peerId: 'pair1',
      kind: ConversationKind.direct,
      pseudo: 'Awa',
      lastMessage: 'secret à ne pas montrer',
      lastTimestamp: DateTime(2026, 12, 3, 14, 32),
      unreadCount: 3,
    );
    final json = WidgetsAccueil.resumer([c]);
    expect(json, isNot(contains('secret')));
    final d = (jsonDecode(json) as List).single as Map<String, dynamic>;
    expect(d['route'], '/chat/pair1');
    expect(d['nom'], 'Awa');
    expect(d['nonLus'], 3);
  });
}
