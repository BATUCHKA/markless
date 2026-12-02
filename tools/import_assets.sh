#!/bin/bash
# Copies the few Ninja Adventure (CC0) files the game still uses: sounds, music, shadow, rock icon.
# The art itself comes from 0x72 DungeonTileset II: see tools/import_0x72.py.
# Usage: tools/import_assets.sh "<path to Ninja Adventure - Asset Pack>"
set -e
SRC="$1"
DST="$(dirname "$0")/../assets"
mkdir -p "$DST/sfx" "$DST/music" "$DST/chars" "$DST/ui"
S="$SRC/Audio/Sounds"
cp "$S/Whoosh & Slash/Whoosh.wav" "$S/Whoosh & Slash/Whoosh2.wav" "$DST/sfx/"
cp "$S/Creature/Dog.wav" "$S/Hit & Impact/Hit1.wav" "$S/Hit & Impact/Impact.wav" \
   "$S/Menu/Accept.wav" "$S/Bonus/Bonus.wav" "$S/Jump & Bounce/Bounce.wav" "$S/Alert/Alert2.wav" \
   "$S/Elemental/Explosion.wav" "$S/Elemental/Fireball.wav" "$S/Elemental/Fire.wav" \
   "$S/Bonus/PowerUp1.wav" "$DST/sfx/"
for m in "28 - Tension:tension" "21 - Dungeon:dungeon" "17 - Fight:fight" "19 - Ascension:ascension" \
         "15 - Credit Theme:credits" "7 - Sad Theme:sad" "40 - Crypt:crypt"; do
  cp "$SRC/Audio/Musics/${m%%:*}.ogg" "$DST/music/${m##*:}.ogg"
done
cp "$SRC/Actor/Character/Shadow.png" "$DST/chars/"
cp "$SRC/Items/Resource/Rock.png" "$DST/ui/"
cp "$SRC/LICENSE.txt" "$DST/LICENSE_NinjaAdventure.txt"
echo "assets copied to $DST"
