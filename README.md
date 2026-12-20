name: Build Windows EXE

on:
  workflow_dispatch:
  push:
    branches: [ main ]

jobs:
  build:
    runs-on: windows-latest
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with:
          channel: stable
      - name: Prepare Flutter project
        run: |
          if (!(Test-Path "windows")) {
            flutter create --platforms=windows --project-name cinema_links_app .
          }
      - name: Get dependencies
        run: flutter pub get
      - name: Build Windows release
        run: flutter build windows --release
      - name: Upload EXE artifact
        uses: actions/upload-artifact@v4
        with:
          name: cinema-links-windows-exe
          path: build/windows/x64/runner/Release/
