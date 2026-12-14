# LD-03 — Instructor Edition Enhancement backlog

Baseline: [LD-03A](LD-03A-acceptance-baseline.md). Wszystkie pozycje poniżej są planowane, nie zaimplementowane.

| Etap | Demo / zakres | Kryterium akceptacji |
|---|---|---|
| LD-03B | 004, 015 | Warm-up, wielokrotne próby, mediana, różne rozmiary; zgodność wyników; bez zakładania zwycięzcy |
| LD-03C | 016 | Oddzielne czytelne sekcje OS, CPU, RAM, dyski, procesy |
| LD-03C | 017 | Pozytywny i negatywny test TCP lokalnie; cleanup listenera |
| LD-03C | 018 | Oddzielna symulacja i odczyt usług; bez restartów |
| LD-03C | 019 | Grupowanie ProviderName + Id; jawny limit próbki |
| LD-03D | 022 | Porównanie całej zawartości fikcyjnego sekretu bez wyświetlania |
| LD-03D | 023 | Oddzielne magazyny, czytelne daty, status ważności; bez usuwania |
| LD-03D | 024 | Opcjonalny podpis z certyfikatem LAB i kontrola modyfikacji; bez trwałych zmian zaufania |
| LD-03E | 026 | Kod HTTP, JSON, kontrolowany błąd HTTP, cleanup |
| LD-03E | 027 | HTML z CSS, opcjonalny podgląd, domyślny cleanup |
| LD-03E | 029 | Pester testuje funkcję, w tym przypadki negatywne |
| LD-03E | 030 | Scenariusz TLS i SQL Authentication; Windows Authentication oznaczone NOT_TESTED do czasu osobnego LAB |
| LD-03F | 001–030 | INSTRUCTOR.md i EXPECTED-OUTPUT.md, 5–7 minut, pytania, pułapki, wymagania |
| LD-03G | Runner / Preflight | Wykrywanie Start-ThreadJob po poleceniu, zależności i bezpieczne przekazywanie parametrów |
| LD-03H | Training tracks | Ścieżki szkoleniowe, zgodność katalogu i instrukcji |
| LD-04 | Regresja | Asercje semantyczne, powtórzenie 001–005, ponowna walidacja wszystkich zmienionych demo, jawne SKIP/NOT_TESTED |
| LD-05 | Final acceptance | Review, czysty working tree, zatwierdzenie przed merge |

## Zasady

Brak produkcyjnych endpointów, sekretów i surowych logów w publicznym repo. Brak automatycznej instalacji modułów, podwyższania uprawnień lub trwałych zmian polityk bezpieczeństwa. Wyniki wydajności nie mają sztywnych progów zależnych od sprzętu. Materiały instruktorskie w publicznym repo nie są prywatne. Nie zmieniamy skryptów w LD-03A.
