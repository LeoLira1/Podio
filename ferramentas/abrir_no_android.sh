#!/usr/bin/env bash
# Instala o APK no emulador, abre como celular e como TV, tira fotos e falha se
# o app fechar sozinho.
set -euo pipefail
app=br.com.podio.podio
mkdir -p fotos
adb install -r "$1"
adb logcat -c
foto() { adb exec-out screencap -p > "fotos/$1.png"; }
vivo() { adb shell pidof $app > /dev/null || { adb logcat -d -s AndroidRuntime flutter | tail -60; echo "O app fechou sozinho: $1"; exit 1; }; }

adb shell wm size 1080x1920; adb shell wm density 420
adb shell am start -W -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -n $app/.MainActivity
sleep 15; vivo celular; foto celular_1_quem
adb shell input tap 540 1828; sleep 3; foto celular_2_demo
adb shell input keyevent ENTER; sleep 7; foto celular_3_podio
vivo "celular em demonstração"
adb shell am force-stop $app

adb shell wm size 1920x1080; adb shell wm density 320
sleep 3
adb shell am start -W -a android.intent.action.MAIN -c android.intent.category.LEANBACK_LAUNCHER -n $app/.MainActivity
sleep 12; vivo TV; foto tv_1_pin
for i in 1 2 3 4 5; do adb shell input keyevent DPAD_DOWN; sleep 0.5; done
foto tv_2_foco
adb shell input keyevent DPAD_CENTER; sleep 2; adb shell input keyevent DPAD_CENTER; sleep 9; foto tv_3_podio
adb shell input keyevent DPAD_RIGHT; sleep 2; foto tv_calendario; adb shell input keyevent BACK; sleep 2
adb shell input keyevent DPAD_LEFT; sleep 4; foto tv_escalada
adb shell input keyevent DPAD_CENTER; sleep 12; foto tv_escalada_filme
vivo "Escalada na TV"
adb shell input keyevent BACK; sleep 2
adb shell input keyevent DPAD_DOWN; sleep 2; foto tv_4_quem
adb shell input keyevent DPAD_CENTER; sleep 2; foto tv_5_pessoa
adb shell input keyevent BACK; sleep 1; adb shell input keyevent BACK; sleep 2; foto tv_6_volta
vivo "TV em demonstração"
adb shell dumpsys window | grep -c KEEP_SCREEN_ON > /dev/null && echo "ok: tela sempre acesa na TV"
if adb logcat -d -s flutter | grep -iE "exception|error"; then echo "Houve erro no app."; exit 1; fi
echo "ok: o app abriu e respondeu ao controle remoto"
