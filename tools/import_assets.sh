#!/bin/bash
# Copies the Ninja Adventure files Markless uses into assets/.
# The game only reads from assets/, never from Downloads.
set -e
SRC="${1:-$HOME/Downloads/Ninja Adventure - Asset Pack}"
DST="$(cd "$(dirname "$0")/.." && pwd)/assets"
mkdir -p "$DST"/{chars,tiles,ui,sfx,music}

for c in NinjaMasked OldWoman OldMan3 FighterRed Sultan Sultan2 Noble RedGladiator Woman; do
  mkdir -p "$DST/chars/$c"
  cp "$SRC/Actor/Character/$c/SpriteSheet.png" "$SRC/Actor/Character/$c/Faceset.png" "$DST/chars/$c/"
done
mkdir -p "$DST/chars/Hyena"
cp "$SRC/Actor/Animal/Hyena/SpriteSheet.png" "$SRC/Actor/Animal/Hyena/Faceset.png" "$DST/chars/Hyena/"

for t in TilesetDesert TilesetFloor TilesetDungeon TilesetHole TilesetRelief; do
  cp "$SRC/Backgrounds/Tilesets/$t.png" "$DST/tiles/"
done

cp "$SRC/Ui/Dialog/DialogBoxFaceset.png" "$SRC/Ui/Dialog/DialogueBoxSimple.png" "$SRC/Ui/Font/NormalFont.ttf" "$DST/ui/"

S="$SRC/Audio/Sounds"
cp "$S/Whoosh & Slash/"*.wav "$DST/sfx/" 2>/dev/null || true
cp "$S/Creature/Dog.wav" "$S/Hit & Impact/Hit1.wav" "$S/Hit & Impact/Impact.wav" \
   "$S/Menu/Accept.wav" "$S/Bonus/Bonus.wav" "$S/Jump & Bounce/Bounce.wav" "$S/Alert/Alert.wav" "$DST/sfx/"
cp "$SRC/Audio/Musics/28 - Tension.ogg" "$DST/music/tension.ogg"
cp "$SRC/Audio/Musics/6 - Story.ogg" "$DST/music/story.ogg"
cp "$SRC/Actor/Character/Shadow.png" "$DST/chars/"
cp "$SRC/Ui/Receptacle/IconHeart.png" "$SRC/Items/Resource/Rock.png" "$DST/ui/"
cp "$S/Elemental/Explosion.wav" "$S/Elemental/Fireball.wav" "$S/Elemental/Fire.wav" "$S/Bonus/PowerUp1.wav" "$S/Alert/Alert2.wav" "$S/Menu/Move1.wav" "$DST/sfx/"
for m in "21 - Dungeon:dungeon" "17 - Fight:fight" "19 - Ascension:ascension" "15 - Credit Theme:credits" "7 - Sad Theme:sad" "40 - Crypt:crypt"; do
  cp "$SRC/Audio/Musics/${m%%:*}.ogg" "$DST/music/${m##*:}.ogg"
done
cp "$SRC/LICENSE.txt" "$DST/LICENSE_NinjaAdventure.txt"
echo "assets copied to $DST"
