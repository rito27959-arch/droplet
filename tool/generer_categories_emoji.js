// Régénère lib/shared/emoji/categories_emoji.dart.
//   npm i unicode-emoji-json@0.8.0 && node tool/generer_categories_emoji.js
// Catégories et ordre du clavier d'iOS (ceux de Telegram), emojis ≤ 14.0.
const fs = require('fs');
const g = require('unicode-emoji-json/data-by-group.json');
const par = Object.fromEntries(g.map((x) => [x.name, x.emojis]));
const garde = (e) => parseFloat(e.emoji_version) <= 14.0;
const categories = [
  ['smileys', 'Smileys et personnes', '😀', [...par['Smileys & Emotion'], ...par['People & Body']]],
  ['animaux', 'Animaux et nature', '🐻', par['Animals & Nature']],
  ['nourriture', 'Nourriture et boissons', '🍔', par['Food & Drink']],
  ['activites', 'Activités', '⚽', par['Activities']],
  ['voyages', 'Voyages et lieux', '🚗', par['Travel & Places']],
  ['objets', 'Objets', '💡', par['Objects']],
  ['symboles', 'Symboles', '💕', par['Symbols']],
  ['drapeaux', 'Drapeaux', '🏳️', par['Flags']],
];
let s = fs.readFileSync(__dirname + '/../lib/shared/emoji/categories_emoji.dart', 'utf8');
s = s.slice(0, s.indexOf('const List<CategorieEmoji> kCategoriesEmoji'));
s += 'const List<CategorieEmoji> kCategoriesEmoji = [\n';
for (const [id, nom, icone, liste] of categories) {
  const e = liste.filter(garde).map((x) => x.emoji);
  s += `  CategorieEmoji('${id}', '${nom}', '${icone}', [\n`;
  for (let i = 0; i < e.length; i += 12) s += '    ' + e.slice(i, i + 12).map((x) => `'${x}'`).join(', ') + ',\n';
  s += '  ]),\n';
}
s += '];\n';
fs.writeFileSync(__dirname + '/../lib/shared/emoji/categories_emoji.dart', s);
