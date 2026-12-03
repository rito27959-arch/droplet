import 'package:droplet/shared/emoji/emoji_telegram.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('EmojisTelegram.cleDepuisChemin', () {
    test('un emoji simple', () {
      expect(EmojisTelegram.cleDepuisChemin('assets/telemoji/animated/U+1F44D_1.tgs'), '👍');
    });
    test('le sélecteur de variante est ignoré', () {
      expect(EmojisTelegram.cleDepuisChemin('assets/telemoji/animated/U+2764_U+FE0F_1.tgs'), EmojisTelegram.normaliser('❤️'));
    });
    test('une séquence ZWJ', () {
      expect(EmojisTelegram.cleDepuisChemin('assets/telemoji/animated/U+2764_U+FE0F_U+200D_U+1F525_1.tgs'), EmojisTelegram.normaliser('❤️‍🔥'));
    });
    test('seule la première variante sert', () {
      expect(EmojisTelegram.cleDepuisChemin('assets/telemoji/animated/U+1F44D_2.tgs'), isNull);
    });
    test('un drapeau', () {
      expect(EmojisTelegram.cleDepuisChemin('assets/telemoji/flags/CM.tgs'), '🇨🇲');
    });
    test('un nom inconnu', () {
      expect(EmojisTelegram.cleDepuisChemin('assets/telemoji/flags/EU-ORG.tgs'), isNull);
    });
  });
}
