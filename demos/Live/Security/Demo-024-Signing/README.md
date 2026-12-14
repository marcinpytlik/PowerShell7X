# Demo 024 — Signing

Czas: 7 min. Status: draft, wymaga próby na PowerShell 7.6.x.

Cel: Sprawdź podpis pliku systemowego i pliku bez podpisu; opcjonalny podpis wymaga certyfikatu testowego.

## Przebieg

1. (1 min) Przedstaw problem i oczekiwany wynik.
2. (1–2 min) Omów kod w Demo.ps1 i wymagania.
3. (2 min) Uruchom skrypt w osobnym procesie: `pwsh -NoProfile -File ./Demo.ps1`.
4. (1–2 min) Omów obserwowany wynik i ograniczenia.

## Bezpieczeństwo

Nie uruchamiaj na produkcji. Skrypty używające plików tworzą unikalny katalog tymczasowy i sprzątają go w finally. Nie instalują modułów. Demo SQL wymaga jawnego wskazania laboratorium i zaufanego certyfikatu. Demo podpisu nie tworzy certyfikatu ani nie podpisuje pliku. Demo watchdog symuluje reakcję. Wyniki pomiarów zależą od sprzętu.
