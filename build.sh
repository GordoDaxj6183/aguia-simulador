#!/bin/bash
# Gera dist/win (jogo) e dist/Aguia_Instalador.exe
set -e; cd "$(dirname "$0")"; mkdir -p dist/win; rm -f dist/win/Aguia.*
godot --headless --path game --import > /tmp/aguia_import.log 2>&1 || true
godot --headless --path game --export-release "Windows" ../dist/win/Aguia.exe > /tmp/aguia_export.log 2>&1
grep -E "ERROR|rcedit" /tmp/aguia_export.log || true
cp installer/LEIA-ME.txt dist/win/; (cd installer && makensis -V2 instalador.nsi); ls -la dist dist/win
