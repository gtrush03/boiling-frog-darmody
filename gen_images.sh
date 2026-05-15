#!/bin/bash
set +e
KEY="${GENIE_SERVICE_GEMINI_API_KEY:-$GEMINI_API_KEY}"
HERO_MODEL="gemini-3-pro-image-preview"
FAST_MODEL="gemini-2.5-flash-image"

gen_one() {
  local role="$1" prompt="$2" model="$3"
  local out="assets/${role}.jpg"
  curl -sS -X POST \
    "https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${KEY}" \
    -H "Content-Type: application/json" \
    -d "$(jq -nc --arg p "$prompt" '{contents:[{parts:[{text:$p}]}],generationConfig:{responseModalities:["IMAGE"]}}')" \
    > "assets/${role}.resp.json" 2>/dev/null
  jq -r '.candidates[0].content.parts[]? | select(.inlineData) | .inlineData.data' "assets/${role}.resp.json" 2>/dev/null \
    | base64 -d > "$out" 2>/dev/null
  if [ -s "$out" ]; then
    # Check file actually decoded to an image
    SIZE=$(wc -c < "$out")
    if [ "$SIZE" -lt 2000 ]; then rm -f "$out"; echo "[$role] FAIL (small)"; return; fi
    magick "$out" -quality 78 -strip -resize '1600x>' "$out" 2>/dev/null
    echo "[$role] OK ($(wc -c < "$out") bytes)"
  else
    echo "[$role] FAIL"
  fi
}

HERO_P='Editorial cinematic still: a single empty cast-iron pot on a dark stovetop, steam rising slowly, lit from one warm side like a Caravaggio painting. Background near-black #0f1410, steam catching a warm ember #e8732c rim light, cream highlights #f4ede0. Quiet, ominous, not gory. No frogs, no text, no logos, no people. Shallow depth of field, fine grain, 16:9 wide composition.'

S1_P='Macro photograph of water surface just beginning to simmer, tiny bubbles forming on a dark copper-bottomed pan. Top-down composition. Palette: deep green-black #0f1410 water, warm copper #e8732c reflections, cream highlights #f4ede0. Documentary, restrained, no text, no logos, no people, no animals.'

S2_P='Editorial still life on dark linen surface, warm single-source lamp light from upper left. Composition shows a vintage glass thermometer with mercury rising, a tightly folded newspaper, and a closed cream paper ballot envelope. Palette: near-black #0f1410 background, cream #f4ede0 paper, ember #e8732c thermometer mercury accent. Calm, civic, no text legible, no logos, no people, no animals.'

mkdir -p assets
gen_one "hero" "$HERO_P" "$HERO_MODEL" &
P1=$!
gen_one "section-1" "$S1_P" "$FAST_MODEL" &
P2=$!
gen_one "section-2" "$S2_P" "$FAST_MODEL" &
P3=$!
wait $P1 $P2 $P3
echo "=== DONE ==="
ls -la assets/
