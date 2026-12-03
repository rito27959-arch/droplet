// ============================================================================
// C'EST QUOI CE FICHIER ?
// ----------------------------------------------------------------------------
// LE PANNEAU D'EMOJIS DE LA BARRE DE DISCUSSION, à la manière de Telegram.
//
// Ce qu'il reprend de Telegram iOS :
//
//   • IL PREND LA PLACE DU CLAVIER, à la même hauteur. Le bouton emoji
//     devient un bouton clavier ; toucher le champ de texte ramène le
//     clavier. La conversation ne saute pas : elle garde sa hauteur.
//   • TOUCHER UN EMOJI L'INSÈRE dans le message, au curseur. Il ne part
//     pas tout seul — c'est la différence avec un sticker.
//   • UNE SEULE LISTE QUI DÉFILE, découpée par catégories (celles du
//     clavier d'iOS), « Récents » en tête. La rangée d'icônes du haut
//     suit le défilement et y saute quand on la touche.
//   • EN BAS : « Emoji » et « Stickers », et la touche d'effacement.
//
// Quand les animations de Telegram sont installées (voir
// `shared/emoji/emoji_telegram.dart`), chaque case montre leur première
// image, ce qui donne le dessin de Telegram ; sinon, le glyphe du système.
// ============================================================================

import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/services/storage_service.dart';
import '../../design_system/ouro_colors.dart';
import '../../design_system/ouro_haptics.dart';
import '../../shared/emoji/categories_emoji.dart';
import '../../shared/emoji/emoji_telegram.dart';

class PanneauEmoji extends StatefulWidget {
  const PanneauEmoji({
    super.key,
    required this.hauteur,
    required this.controller,
    required this.onStickers,
  });

  /// La hauteur du clavier qu'il remplace.
  final double hauteur;
  final TextEditingController controller;

  /// L'onglet « Stickers » ouvre le panneau de stickers existant.
  final VoidCallback onStickers;

  @override
  State<PanneauEmoji> createState() => _PanneauEmojiState();
}

class _PanneauEmojiState extends State<PanneauEmoji> {
  static const String _cleRecents = 'recent_emojis';
  static const String _separateur = '\u0001';
  static const int _recentsMax = 32;
  static const int _colonnes = 8;
  static const double _entete = 34;

  final _defilement = ScrollController();
  late final List<String> _recents = _lireRecents();
  int _section = 0;

  static const List<IconData> _icones = [
    Icons.access_time_rounded,
    Icons.emoji_emotions_outlined,
    Icons.pets_outlined,
    Icons.lunch_dining_outlined,
    Icons.sports_soccer_outlined,
    Icons.directions_car_outlined,
    Icons.lightbulb_outline_rounded,
    Icons.favorite_border_rounded,
    Icons.flag_outlined,
  ];

  List<({String nom, List<String> emojis})> get _sections => [
        if (_recents.isNotEmpty) (nom: 'Récents', emojis: _recents),
        for (final c in kCategoriesEmoji) (nom: c.nom, emojis: c.emojis),
      ];

  List<IconData> get _iconesVisibles => _recents.isNotEmpty ? _icones : _icones.sublist(1);

  @override
  void initState() {
    super.initState();
    _defilement.addListener(_suivreDefilement);
  }

  @override
  void dispose() {
    _defilement.dispose();
    super.dispose();
  }

  List<String> _lireRecents() {
    final brut = StorageService.getString(_cleRecents) ?? '';
    if (brut.isEmpty) return const [];
    return brut.split(_separateur).where((s) => s.isNotEmpty).toList();
  }

  void _retenir(String e) {
    final suivants = [e, ..._recents.where((x) => x != e)].take(_recentsMax).toList();
    unawaited(StorageService.setString(_cleRecents, suivants.join(_separateur)));
    // On ne réordonne pas la liste sous le doigt : les récents se mettent
    // à jour à la prochaine ouverture, comme chez Telegram.
  }

  // ── Où commence chaque section, en pixels ──────────────────────────
  double _cote(double largeur) => (largeur - 12) / _colonnes;

  List<double> _debuts(double largeur) {
    final cote = _cote(largeur);
    final debuts = <double>[];
    var y = 0.0;
    for (final s in _sections) {
      debuts.add(y);
      y += _entete + (s.emojis.length / _colonnes).ceil() * cote;
    }
    return debuts;
  }

  double _largeur = 360;

  void _suivreDefilement() {
    final debuts = _debuts(_largeur);
    final y = _defilement.offset + 8;
    var i = 0;
    while (i + 1 < debuts.length && debuts[i + 1] <= y) {
      i++;
    }
    if (i != _section) setState(() => _section = i);
  }

  void _allerA(int i) {
    OuroHaptics.selection();
    final debuts = _debuts(_largeur);
    final cible = debuts[i].clamp(0.0, _defilement.position.maxScrollExtent);
    _defilement.animateTo(cible, duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
    setState(() => _section = i);
  }

  // ── Écrire et effacer, au curseur ──────────────────────────────────
  void _inserer(String e) {
    OuroHaptics.light();
    final c = widget.controller;
    final texte = c.text;
    final sel = c.selection;
    final debut = sel.isValid ? sel.start : texte.length;
    final fin = sel.isValid ? sel.end : texte.length;
    final nouveau = texte.replaceRange(debut, fin, e);
    c.value = TextEditingValue(
      text: nouveau,
      selection: TextSelection.collapsed(offset: debut + e.length),
    );
    _retenir(e);
  }

  void _effacer() {
    final c = widget.controller;
    final texte = c.text;
    if (texte.isEmpty) return;
    OuroHaptics.light();
    final sel = c.selection;
    final fin = sel.isValid ? sel.end : texte.length;
    if (sel.isValid && !sel.isCollapsed) {
      c.value = TextEditingValue(
        text: texte.replaceRange(sel.start, sel.end, ''),
        selection: TextSelection.collapsed(offset: sel.start),
      );
      return;
    }
    // Un emoji peut faire plusieurs unités de code (❤️‍🔥 en fait sept) :
    // on retire le dernier GRAPHÈME, pas le dernier caractère.
    final avant = texte.substring(0, fin).characters;
    if (avant.isEmpty) return;
    final reste = avant.skipLast(1).toString();
    c.value = TextEditingValue(
      text: reste + texte.substring(fin),
      selection: TextSelection.collapsed(offset: reste.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fond = OuroColors.isDark ? const Color(0xFF1C1C1D) : const Color(0xFFF2F2F6);
    final bas = MediaQuery.paddingOf(context).bottom;
    return Container(
      height: widget.hauteur,
      color: fond,
      padding: EdgeInsets.only(bottom: bas),
      child: LayoutBuilder(
        builder: (context, c) {
          _largeur = c.maxWidth;
          return Column(
            children: [
              _rangeeDesCategories(),
              Expanded(child: _grille()),
              _barreDuBas(),
            ],
          );
        },
      ),
    );
  }

  Widget _rangeeDesCategories() {
    final icones = _iconesVisibles;
    return SizedBox(
      height: 40,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (var i = 0; i < icones.length; i++)
            Semantics(
              button: true,
              selected: i == _section,
              label: _sections[i].nom,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _allerA(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i == _section ? OuroColors.accent.withValues(alpha: 0.14) : Colors.transparent,
                  ),
                  child: Icon(icones[i], size: 21, color: i == _section ? OuroColors.accent : OuroColors.textSecondary),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _grille() {
    final cote = _cote(_largeur);
    return CustomScrollView(
      controller: _defilement,
      slivers: [
        for (final s in _sections) ...[
          SliverToBoxAdapter(
            child: SizedBox(
              height: _entete,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                child: Text(
                  s.nom,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: OuroColors.textSecondary),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: _colonnes,
                mainAxisExtent: cote,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, i) => _Case(emoji: s.emojis[i], cote: cote, onTap: _inserer),
                childCount: s.emojis.length,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _barreDuBas() {
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          const SizedBox(width: 12),
          _Onglet(texte: 'Emoji', actif: true, onTap: () {}),
          const SizedBox(width: 6),
          _Onglet(texte: 'Stickers', actif: false, onTap: widget.onStickers),
          const Spacer(),
          Semantics(
            button: true,
            label: 'Effacer',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _effacer,
              onLongPress: () {
                // Maintenir efface tout, comme la touche d'un clavier
                // qu'on garde enfoncée — en une fois, pour rester simple.
                OuroHaptics.medium();
                widget.controller.clear();
              },
              child: SizedBox(
                width: 56,
                height: 44,
                child: Icon(Icons.backspace_outlined, size: 22, color: OuroColors.textSecondary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Onglet extends StatelessWidget {
  const _Onglet({required this.texte, required this.actif, required this.onTap});
  final String texte;
  final bool actif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: actif,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: actif ? OuroColors.textTertiary.withValues(alpha: 0.18) : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            texte,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: actif ? OuroColors.label : OuroColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _Case extends StatefulWidget {
  const _Case({required this.emoji, required this.cote, required this.onTap});
  final String emoji;
  final double cote;
  final ValueChanged<String> onTap;

  @override
  State<_Case> createState() => _CaseState();
}

class _CaseState extends State<_Case> {
  bool _appuye = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _appuye = true),
      onTapCancel: () => setState(() => _appuye = false),
      onTap: () {
        setState(() => _appuye = false);
        widget.onTap(widget.emoji);
      },
      child: AnimatedScale(
        scale: _appuye ? 0.8 : 1,
        duration: const Duration(milliseconds: 100),
        child: Center(
          // Immobile dans la grille, comme chez Telegram : 60 animations à
          // la fois feraient saccader le défilement.
          child: EmojiAnime(widget.emoji, taille: widget.cote * 0.74, jouer: false),
        ),
      ),
    );
  }
}
