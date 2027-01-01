#!/usr/bin/env bash
# Récupère l'image de gufo et ses poids (gufo model install dans MODELS_BASE/gufo/models/,
# hf download pour les voix et l'encodeur Heretic). Appelé par ./setup-llm.sh --setup <quoi>.
#
# Usage :
#   runtime/gufo/download.sh image       image gufo (IMAGE)
#   runtime/gufo/download.sh 27b         Qwen3.8-27B UD-Q4_K_XL + DFlash2 + mmproj
#   runtime/gufo/download.sh 27blora     LoRA think-pi-adapted pour le 27B (pi), hf download
#   runtime/gufo/download.sh flashnext   Flash-Next UD-Q4_K_XL + DFlash2 + MTP + mmproj
#   runtime/gufo/download.sh inkling     Inkling 2 Mini UD-Q4_K_XL + DFlash2 + mmproj
#   runtime/gufo/download.sh qwen4       Qwen4-35B-A3B UD-Q4_K_XL + DFlash2 + mmproj
#   runtime/gufo/download.sh qwen4omp    LoRA omp-v3 pour Qwen4 Q4 (omp, pi), hf download
#   runtime/gufo/download.sh qwen4q8     Qwen4-35B-A3B UD-Q8_K_XL + DFlash2 + mmproj
#   runtime/gufo/download.sh nemochonk   NemoChonk-Nano-95B-A7B UD-Q4_K_XL + MTP + mmproj
#   runtime/gufo/download.sh nemochonklora LoRA pi-adapted pour NemoChonk (pi), hf download
#   runtime/gufo/download.sh deepseek    DeepSeek V4.1 Flash UD-IQ2_XXS + DSpark + mmproj
#   runtime/gufo/download.sh tts         Qwen3-TTS 12Hz 1.7B, trois variantes (hf download)
#   runtime/gufo/download.sh asr         Qwen3-ASR 1.7B
#   runtime/gufo/download.sh qwen-image  Qwen-Image-2.1 BF16
#   runtime/gufo/download.sh qwen-image-heretic        encodeur Heretic sur Qwen-Image-2.1
#   runtime/gufo/download.sh qwen-image-turbo          Qwen-Image-2.1-Turbo BF16 (8 étapes)
#   runtime/gufo/download.sh qwen-image-turbo-heretic  encodeur Heretic sur Turbo
#   runtime/gufo/download.sh yue2        YuE2 3B (musique) et son décodeur audio
#   runtime/gufo/download.sh clef2       Clef-2 Q4_K_M (décision) + mmproj
#   runtime/gufo/download.sh all         tout ce qui précède
set -euo pipefail
IMG="${GUFO_IMAGE:-$(<"$(dirname "$(realpath "$0")")/IMAGE")}"
PARC="${MODELS_BASE:-$HOME/models}"
DL="$PARC/gufo"
GM="$DL/models"

# gufo_model <id> [--component <rôle>]... [chemin déjà présent]...
# Lie en dur dans GM/blobs/<sha256> les fichiers déjà là pour éviter de les retélécharger.
gufo_model() {
  local id="$1" f s comp=()
  shift
  while [[ "${1:-}" == --component ]]; do comp+=("$1" "$2"); shift 2; done
  mkdir -p "$GM/blobs"
  if ! grep -qs "\"id\": *\"$id\"" "$GM/installed.json"; then
    while IFS= read -r -d '' f; do
      s="$(sha256sum "$f" | cut -d' ' -f1)"
      [[ -e "$GM/blobs/$s" ]] || ln "$f" "$GM/blobs/$s" 2>/dev/null || true
    done < <(for f in "$@"; do [[ -e "$f" ]] && find "$f" -type f -print0; done)
  fi
  docker run --rm --entrypoint gufo -e GUFO_MODELS_DIR="$GM" \
    ${HF_TOKEN:+-e HF_TOKEN} -v "$GM:$GM" "$IMG" model install "$id" ${comp[@]+"${comp[@]}"}
}

# vers_parc <id> <chemin relatif> <dossier parc> - lie en dur un fichier partagé vers MODELS_BASE.
vers_parc() {
  local dst="$PARC/$3/$2"
  [[ -e "$dst" ]] && return 0
  mkdir -p "$(dirname "$dst")"
  ln "$GM/$1/$2" "$dst"
}

# heretic <pipeline> <variante> <cible> - monte l'encodeur Heretic sur un pipeline Qwen-Image
# (garde la config du pipeline et génère model.safetensors.index.json exigé par gufo).
heretic() {
  local src="$1" dst="$2" f
  [[ -f "$src/model_index.json" ]] || { echo "$(basename "$src") absent : download.sh $3 d'abord" >&2; exit 1; }
  hf download catplusplus/Qwen21_Text_Encoder_Heretic \
    --revision 7b004403c04dee95a18b959694a3cfdac5b28107 \
    text_encoder/model.safetensors --local-dir "$DL/Qwen21_Text_Encoder_Heretic"
  rm -rf "$dst"; mkdir -p "$dst/text_encoder"
  for f in "$src"/*; do
    [[ "$(basename "$f")" == text_encoder ]] || ln -s "$f" "$dst/"
  done
  ln -s "$src/text_encoder/config.json" "$src/text_encoder/generation_config.json" "$dst/text_encoder/"
  ln -s "$DL/Qwen21_Text_Encoder_Heretic/text_encoder/model.safetensors" "$dst/text_encoder/"
  python3 - "$dst/text_encoder" <<'PY'
import json, struct, sys
d = sys.argv[1]
with open(f"{d}/model.safetensors", "rb") as f:
    h = json.loads(f.read(struct.unpack("<Q", f.read(8))[0]))
h.pop("__metadata__", None)
with open(f"{d}/model.safetensors.index.json", "w") as f:
    json.dump({"metadata": {}, "weight_map": {k: "model.safetensors" for k in sorted(h)}}, f, indent=1)
print(f"index : {len(h)} tenseurs")
PY
}

telecharge() {
  case "$1" in
    image) docker pull "$IMG" ;;
    27b)
      gufo_model qwen27-q4 "$PARC/qwen3.8-27b/Qwen3.8-27B-UD-Q4_K_XL.gguf" "$DL/qwen3.8-27b"
      vers_parc qwen27-q4 Qwen3.8-27B-UD-Q4_K_XL.gguf qwen3.8-27b ;;
    27blora)
      hf download harness-hub/Qwen3.8-27B-think-pi-adapted-GGUF Qwen3.8-27B-think-pi-adapted-lora-F16.gguf \
        --revision 1a685f0af50af03a911e13d67e4ae8ea6ccb78db --local-dir "$DL/loras" ;;
    flashnext)
      # --component dflash non installé par défaut ; mtp gardé pour partage parc et retour arrière.
      gufo_model flash-next-q4 --component dflash --component mtp \
        "$PARC/qwen3.8-flash-next/MTP/mtp-Qwen3.8-Flash-Next-shared-Q8_0.gguf" \
        "$PARC/qwen3.8-flash-next/mmproj-BF16.gguf" "$DL/qwen3.8-flash-next/UD-Q4_K_XL"
      vers_parc flash-next-q4 MTP/mtp-Qwen3.8-Flash-Next-shared-Q8_0.gguf qwen3.8-flash-next
      vers_parc flash-next-q4 mmproj-BF16.gguf qwen3.8-flash-next ;;
    inkling)
      gufo_model inkling-2-mini ;;
    qwen4)
      gufo_model qwen4-35b-a3b-q4 ;;
    qwen4omp)
      hf download wolfiesch/Qwen4-35B-A3B-omp-v3-lora Qwen4-35B-A3B-omp-v3-lora-f16.gguf \
        --revision 06c6afa80e7f9954ed7d77d15aad0127a3293833 --local-dir "$DL/loras" ;;
    qwen4q8)
      gufo_model qwen4-35b-a3b-q8 ;;
    nemochonk)
      gufo_model nemochonk-nano-95b-a7b-q4 ;;
    nemochonklora)
      hf download donghanasd/NemoChonk-Nano-95B-A7B-pi-adapted NemoChonk-Nano-95B-A7B-pi-adapted-lora-F16.gguf \
        --revision 919eeb00bd70ff60823c6efadfa79bc96ea2e8d6 --local-dir "$DL/loras" ;;
    deepseek)
      gufo_model deepseek41 ;;
    tts)
      hf download Qwen/Qwen3-TTS-12Hz-1.7B-CustomVoice \
        --revision 0c0e3051f131929182e2c023b9537f8b1c68adfe \
        --local-dir "$DL/Qwen3-TTS-12Hz-1.7B-CustomVoice"
      hf download Qwen/Qwen3-TTS-12Hz-1.7B-VoiceDesign \
        --revision 5ecdb67327fd37bb2e042aab12ff7391903235d3 \
        --local-dir "$DL/Qwen3-TTS-12Hz-1.7B-VoiceDesign"
      hf download Qwen/Qwen3-TTS-12Hz-1.7B-Base \
        --revision fd4b254389122332181a7c3db7f27e918eec64e3 \
        --local-dir "$DL/Qwen3-TTS-12Hz-1.7B-Base" ;;
    asr)
      gufo_model qwen3-asr "$DL/Qwen3-ASR-1.7B" ;;
    qwen-image)
      gufo_model qwen-image-2.1 "$DL/Qwen-Image-2.1" ;;
    qwen-image-heretic)
      heretic "$GM/qwen-image-2.1" "$DL/Qwen-Image-2.1-heretic" qwen-image ;;
    qwen-image-turbo-heretic)
      heretic "$GM/qwen-image-2.1-turbo" "$DL/Qwen-Image-2.1-Turbo-heretic" qwen-image-turbo ;;
    qwen-image-turbo)
      gufo_model qwen-image-2.1-turbo "$DL/Qwen-Image-2.1-Turbo" ;;
    yue2)
      gufo_model yue2-3b ;;
    clef2)
      gufo_model clef-2-q4 ;;
    *) sed -n '2,/^set -euo/p' "$0" | sed '$d; s/^# \{0,1\}//' >&2; exit 2 ;;
  esac
}

mkdir -p "$DL"
if [[ "${1:-}" == all ]]; then
  for quoi in image 27b 27blora flashnext inkling qwen4 qwen4omp qwen4q8 nemochonk nemochonklora deepseek tts asr qwen-image qwen-image-heretic qwen-image-turbo qwen-image-turbo-heretic yue2 clef2; do telecharge "$quoi"; done
else
  telecharge "${1:-}"
fi
