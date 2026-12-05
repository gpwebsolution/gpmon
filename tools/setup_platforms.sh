#!/usr/bin/env bash
# Gera as pastas android/windows/linux (se faltarem) e ajusta o tamanho inicial da janela (5x: 800x720).
set -e
cd "$(dirname "$0")/.."
flutter create . --project-name lumina_quest --org com.lumina --platforms=android,windows,linux
if [ -f linux/runner/my_application.cc ]; then
  sed -i 's/gtk_window_set_default_size(window, 1280, 720)/gtk_window_set_default_size(window, 800, 720)/' linux/runner/my_application.cc || true
  sed -i 's/"lumina_quest"/"Lumina Quest"/' linux/runner/my_application.cc || true
fi
if [ -f windows/runner/main.cpp ]; then
  sed -i 's/Size size(1280, 720)/Size size(800, 720)/' windows/runner/main.cpp || true
  sed -i 's/L"lumina_quest"/L"Lumina Quest"/' windows/runner/main.cpp || true
fi
echo "Plataformas prontas. Rode: flutter pub get && flutter run -d linux (ou windows)"
