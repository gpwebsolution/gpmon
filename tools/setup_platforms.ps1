# Windows (PowerShell): gera plataformas e ajusta janela para 800x720.
Set-Location (Join-Path $PSScriptRoot "..")
flutter create . --project-name lumina_quest --org com.lumina --platforms=android,windows,linux
if (Test-Path "windows\runner\main.cpp") {
  (Get-Content "windows\runner\main.cpp") -replace 'Size size\(1280, 720\)', 'Size size(800, 720)' -replace 'L"lumina_quest"', 'L"Lumina Quest"' | Set-Content "windows\runner\main.cpp"
}
Write-Host "Plataformas prontas. Rode: flutter pub get; flutter run -d windows"
