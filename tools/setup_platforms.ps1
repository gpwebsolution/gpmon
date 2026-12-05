# Windows (PowerShell): gera plataformas e ajusta janela para 800x720.
Set-Location (Join-Path $PSScriptRoot "..")
flutter create . --project-name gpmon --org com.gpwebsolution --platforms=android,windows,linux
if (Test-Path "windows\runner\main.cpp") {
  (Get-Content "windows\runner\main.cpp") -replace 'Size size\(1280, 720\)', 'Size size(800, 720)' -replace 'L"gpmon"', 'L"GPMON"' | Set-Content "windows\runner\main.cpp"
}
Write-Host "Plataformas prontas. Rode: flutter pub get; flutter run -d windows"
