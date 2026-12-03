// ============================================================================
// C'EST QUOI CE FICHIER ?
// ----------------------------------------------------------------------------
// LES EMOJIS ANIMÉS, À LA MANIÈRE DE TELEGRAM.
//
// ⚠️ PROVISOIRE — À RETIRER AVANT LA PUBLICATION SUR LE STORE.
//
// Les animations viennent du dépôt « telemoji » (saeedtahmtan/telemoji).
// Ce sont des créations de Telegram : le dépôt lui-même rappelle que leur
// usage relève des conditions de Telegram, et aucune licence ne permet de
// les distribuer dans une autre application. Elles ne sont donc JAMAIS
// versionnées dans ce dépôt public : `tool/telemoji.sh` les copie dans
// `assets/telemoji/`, dossier ignoré par git, pour les essais sur
// téléphone.
//
// Sans ce dossier (dépôt cloné tel quel, ou build du store), tout
// continue de marcher : chaque emoji retombe sur le glyphe du système.
// Retirer les animations = vider `assets/telemoji/`. Rien d'autre.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';

/// L'index des animations présentes sur CET appareil.
class EmojisTelegram {
  EmojisTelegram._();

  static Map<String, String> _index = const {};
  static bool _charge = false;

  /// À appeler une fois au démarrage. Sans animations installées, l'index
  /// reste vide et chaque emoji s'affiche en glyphe.
  static Future<void> charger() async {
    if (_charge) return;
    _charge = true;
    try {
      final manifeste = await AssetManifest.loadFromAssetBundle(rootBundle);
      final index = <String, String>{};
      for (final chemin in manifeste.listAssets()) {
        if (!chemin.startsWith('assets/telemoji/') || !chemin.endsWith('.tgs')) continue;
        final cle = cleDepuisChemin(chemin);
        if (cle != null) index.putIfAbsent(cle, () => chemin);
      }
      _index = index;
    } catch (_) {
      _index = const {};
    }
  }

  /// L'emoji que représente un fichier, ou null s'il ne sert pas.
  @visibleForTesting
  static String? cleDepuisChemin(String chemin) {
    final nom = chemin.split('/').last.replaceAll('.tgs', '');
    return chemin.contains('/flags/') ? _drapeau(nom) : _depuisCodes(nom);
  }

  /// Nombre d'emojis animés disponibles (0 en build du store).
  static int get nombre => _index.length;

  /// Le chemin de l'animation de [emoji], ou null.
  static String? chemin(String emoji) => _index[normaliser(emoji)];

  static bool aUneAnimation(String emoji) => chemin(emoji) != null;

  /// Le sélecteur de variante U+FE0F ne change pas le dessin : on l'ignore
  /// des deux côtés, sinon « ❤️ » et « ❤ » ne se trouveraient pas.
  static String normaliser(String emoji) =>
      String.fromCharCodes(emoji.runes.where((c) => c != 0xFE0F));

  /// « U+2764_U+200D_U+1F525_1 » → la chaîne de ces points de code.
  /// Seule la première variante (`_1`) sert : c'est l'animation standard.
  static String? _depuisCodes(String nom) {
    final morceaux = nom.split('_');
    if (morceaux.length < 2 || morceaux.last != '1') return null;
    final codes = <int>[];
    for (final m in morceaux.sublist(0, morceaux.length - 1)) {
      if (!m.startsWith('U+')) return null;
      final c = int.tryParse(m.substring(2), radix: 16);
      if (c == null) return null;
      if (c != 0xFE0F) codes.add(c);
    }
    return codes.isEmpty ? null : String.fromCharCodes(codes);
  }

  /// « CM » → 🇨🇲 (deux indicateurs régionaux).
  static String? _drapeau(String code) {
    if (code.length != 2) return null;
    final h = code.toUpperCase().codeUnits;
    if (h.any((c) => c < 65 || c > 90)) return null;
    return String.fromCharCodes(h.map((c) => 0x1F1E6 + c - 65));
  }
}

/// Un emoji : animé quand l'animation existe, glyphe sinon.
///
/// Comme Telegram : l'animation se joue UNE FOIS à l'apparition, puis
/// s'arrête sur sa dernière image ; toucher la rejoue. [boucle] sert aux
/// endroits où Telegram fait tourner en continu (grand emoji seul dans
/// un message pendant qu'il est à l'écran, par exemple).
class EmojiAnime extends StatefulWidget {
  const EmojiAnime(
    this.emoji, {
    super.key,
    this.taille = 32,
    this.boucle = false,
    this.jouer = true,
    this.rejouerAuToucher = false,
    this.delai = Duration.zero,
  });

  final String emoji;
  final double taille;
  final bool boucle;

  /// Faux : on montre la première image, immobile.
  final bool jouer;
  final bool rejouerAuToucher;

  /// Pour les cascades (barre de réactions) : chaque emoji démarre un peu
  /// après le précédent.
  final Duration delai;

  @override
  State<EmojiAnime> createState() => EmojiAnimeState();
}

class EmojiAnimeState extends State<EmojiAnime> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(vsync: this);
  bool _prete = false;

  /// Rejoue l'animation depuis le début (tap, nouvelle réaction…).
  void rejouer() {
    if (!_prete || !mounted) return;
    if (widget.boucle) {
      _ctrl.repeat();
    } else {
      _ctrl.forward(from: 0);
    }
  }

  void _surChargement(LottieComposition c) {
    _ctrl.duration = c.duration;
    _prete = true;
    if (!widget.jouer) return;
    Future<void>.delayed(widget.delai, rejouer);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Widget _glyphe() => SizedBox(
        width: widget.taille,
        height: widget.taille,
        child: Center(
          child: Text(
            widget.emoji,
            style: TextStyle(fontSize: widget.taille * 0.8, height: 1.0),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final chemin = EmojisTelegram.chemin(widget.emoji);
    final Widget vue = chemin == null
        ? _glyphe()
        : Lottie.asset(
            chemin,
            controller: _ctrl,
            decoder: LottieComposition.decodeGZip,
            onLoaded: _surChargement,
            width: widget.taille,
            height: widget.taille,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stack) => _glyphe(),
          );
    final avecSens = Semantics(label: widget.emoji, image: true, child: ExcludeSemantics(child: vue));
    if (!widget.rejouerAuToucher) return avecSens;
    return GestureDetector(behavior: HitTestBehavior.opaque, onTap: rejouer, child: avecSens);
  }
}
