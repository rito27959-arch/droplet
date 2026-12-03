// ============================================================================
// C'EST QUOI CE FICHIER ?
// ----------------------------------------------------------------------------
// LE LIEN ENTRE DROPLET ET SES TROIS WIDGETS D'ÉCRAN D'ACCUEIL (Android) :
//
//   1. « Non lus »     — la liste des discussions non lues, façon WhatsApp ;
//   2. « Discussions » — quatre avatars, façon widget Chats de Telegram iOS ;
//   3. « Statut »      — publier un statut, dans l'esprit d'iMessage.
//
// Dans un sens, Droplet DÉPOSE un résumé à chaque changement des
// discussions : le widget se redessine aussitôt, sans attendre la
// demi-heure d'Android. Dans l'autre, un widget touché OUVRE Droplet au
// bon endroit.
//
// ⚠️ Le résumé ne contient JAMAIS le texte d'un message : seulement le
// nom de la discussion, le nombre de non-lus et l'heure. Un écran
// d'accueil se lit par-dessus l'épaule.
// ============================================================================

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../providers/mesh_provider.dart';
import 'media_service.dart';

class WidgetsAccueil {
  WidgetsAccueil._();

  static const MethodChannel _canal = MethodChannel('com.droplet.droplet/widgets');

  /// Vrai quand le widget « Statut » a été touché : l'écran des
  /// discussions ouvre alors l'écriture du statut dès qu'il est prêt.
  static final ValueNotifier<bool> statutDemande = ValueNotifier(false);

  static Timer? _attente;
  static String? _dernier;

  /// Le résumé pour les widgets, trié comme la liste des discussions.
  @visibleForTesting
  static String resumer(List<Conversation> discussions) {
    final triees = [...discussions]..sort((a, b) => b.lastTimestamp.compareTo(a.lastTimestamp));
    return jsonEncode([
      for (final c in triees.take(20))
        {
          'cle': c.key,
          'route': c.isGroup
              ? '/group/${c.groupId}'
              : c.isBroadcast
                  ? '/chat/broadcast'
                  : '/chat/${c.peerId}',
          'nom': c.pseudo,
          // Une discussion en sourdine ne réclame pas d'attention : comme
          // dans la liste, ses non-lus ne remontent pas sur l'écran
          // d'accueil.
          'nonLus': c.isMuted ? 0 : c.unreadCount,
          't': c.lastTimestamp.millisecondsSinceEpoch,
          'groupe': c.isGroup,
        },
    ]);
  }

  /// Dépose le résumé, au plus une fois toutes les 400 ms : une rafale de
  /// messages ne doit pas réveiller le lanceur vingt fois.
  static void publier(List<Conversation> discussions) {
    if (!Platform.isAndroid) return;
    _attente?.cancel();
    _attente = Timer(const Duration(milliseconds: 400), () {
      final json = resumer(discussions);
      if (json == _dernier) return;
      _dernier = json;
      unawaited(MediaService.majWidgets(json));
    });
  }

  /// Branche l'ouverture depuis un widget. [ouvrir] reçoit une route
  /// (« /chat/… », « /group/… », « /chats ») ou « statut ».
  static Future<void> brancher(void Function(String route) ouvrir) async {
    if (!Platform.isAndroid) return;
    _canal.setMethodCallHandler((appel) async {
      if (appel.method == 'ouvrir' && appel.arguments is String) {
        _aller(appel.arguments as String, ouvrir);
      }
      return null;
    });
    try {
      final route = await _canal.invokeMethod<String>('routeInitiale');
      if (route != null) _aller(route, ouvrir);
    } catch (e) {
      debugPrint('[Widgets] route initiale indisponible: $e');
    }
  }

  static void _aller(String route, void Function(String) ouvrir) {
    if (route == 'statut') {
      statutDemande.value = true;
      ouvrir('/chats');
      return;
    }
    // Rien d'autre qu'une route interne : un widget ne doit pas pouvoir
    // emmener n'importe où.
    if (route.startsWith('/chat') || route.startsWith('/group/')) ouvrir(route);
  }
}
