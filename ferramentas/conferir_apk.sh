#!/usr/bin/env bash
# Confere o APK antes de publicar: TV, celular, processadores e assinatura fixa.
set -euo pipefail
apk=$1
bt=$(ls -d "${ANDROID_HOME:?}"/build-tools/* | sort -V | tail -1)
info=$("$bt/aapt2" dump badging "$apk")
exigir() { grep -q -- "$1" <<<"$info" || { echo "::error::Faltou no APK: $2"; exit 1; }; echo "ok: $2"; }
exigir "^launchable-activity:" "ícone normal de celular"
exigir "^leanback-launchable-activity:" "ícone da TV"
exigir "banner='[^']" "banner da TV"
exigir "uses-feature-not-required: name='android.hardware.touchscreen'" "toque não obrigatório"
exigir "armeabi-v7a" "processador armeabi-v7a"
exigir "arm64-v8a" "processador arm64-v8a"
certificado() { "$bt/apksigner" verify --print-certs "$1" | grep -m1 -oE 'SHA-256 digest: [0-9a-f]+' | cut -d' ' -f3; }
atual=$(certificado "$apk")
if [ -n "${CERTIFICADO:-}" ]; then
  [ "$atual" = "$CERTIFICADO" ] || { echo "::error::O APK não saiu com a assinatura do Pódio."; exit 1; }
  echo "ok: assinatura do Pódio"
  # Se a frase mudou, os aparelhos recusariam a atualização: melhor parar aqui.
  antes=$(mktemp -d)
  if gh release download --repo "$GITHUB_REPOSITORY" --pattern podio.apk --dir "$antes" 2> /dev/null; then
    [ "$(certificado "$antes/podio.apk")" = "$atual" ] || { echo "::error::A ASSINATURA_FRASE mudou. Volte para a frase original."; exit 1; }
    echo "ok: mesma assinatura da versão anterior"
  fi
fi
