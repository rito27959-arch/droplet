#!/usr/bin/env bash
# Copie les emojis animés de Telegram (dépôt saeedtahmtan/telemoji) dans
# assets/telemoji/ POUR LES ESSAIS SEULEMENT.
#
# ⚠️ Ces animations appartiennent à Telegram. Elles ne doivent ni être
# commitées (assets/telemoji/ est ignoré par git) ni partir sur le store.
# Avant une publication :   ./tool/telemoji.sh --retirer
set -euo pipefail
cd "$(dirname "$0")/.."
CIBLE=assets/telemoji

if [[ "${1:-}" == "--retirer" ]]; then
  # Les dossiers restent (pubspec.yaml les déclare) ; seules les
  # animations partent.
  find "$CIBLE" -name '*.tgs' -delete
  echo "Animations Telegram retirées. L'app affiche les emojis du système."
  exit 0
fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
git clone -q --depth 1 --sparse https://github.com/saeedtahmtan/telemoji "$TMP/telemoji"
git -C "$TMP/telemoji" sparse-checkout set tgs/animated tgs/flags
mkdir -p "$CIBLE/animated" "$CIBLE/flags"
cp "$TMP"/telemoji/tgs/animated/*_1.tgs "$CIBLE/animated/"
cp "$TMP"/telemoji/tgs/flags/*.tgs "$CIBLE/flags/"
echo "$(ls "$CIBLE/animated" | wc -l) emojis et $(ls "$CIBLE/flags" | wc -l) drapeaux copiés dans $CIBLE (non versionnés)."
