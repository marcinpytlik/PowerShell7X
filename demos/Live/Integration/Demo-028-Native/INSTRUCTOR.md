# Demo 028 — Native Commands — kod wyjścia i try/catch

Czas: 6 min. Scenariusz dla instruktora. Baseline kodu: b1255f94.

## Cel dydaktyczny

Uczestnik rozumie różnicę między kodem wyjścia procesu natywnego a błędem PowerShell oraz wpływ PSNativeCommandUseErrorActionPreference.

## Przygotowanie

PowerShell 7.6.x, katalog tej demonstracji. Uruchom w PowerShell 7.6.x, osobny proces dla izolacji. Git i Docker są opcjonalne, skrypt nie wymaga działającego silnika Docker. Nie wykonuje operacji na repozytorium ani kontenerach.

## Harmonogram

- 0–1 min — zapytaj, czy każdy niezerowy exit code uruchamia catch.
- 1–2 min — pokaż ścieżkę do pwsh w PSHOME i exit 7.
- 2–4 min — uruchom skrypt, porównaj preference False i True przy ErrorActionPreference Stop.
- 4–5 min — omów LASTEXITCODE i opcjonalne wersje Git/Docker.
- 5–6 min — podsumuj kontrakty kodów wyjścia w automatyzacji.

## Polecenia na żywo

```powershell
pwsh -NoProfile -File ./Demo.ps1
& {
    $PSNativeCommandUseErrorActionPreference = $false
    pwsh -NoProfile -Command 'exit 7'
    $code = $LASTEXITCODE
    "Child exit code: $code"
}
```

Polecenia uzupełniające służą interpretacji i dodatkowej kontroli instruktorskiej.

## Omówienie kodu

Skrypt wskazuje pwsh.exe lub pwsh z PSHOME i uruchamia proces potomny bez profilu. Przy PSNativeCommandUseErrorActionPreference=False niezerowy kod wyjścia jest odczytywany przez LASTEXITCODE, mimo ErrorActionPreference=Stop. Przy True niezerowy kod generuje błąd PowerShell, który przy Stop trafia do catch. Komunikat zależy od lokalizacji i wersji hosta. LASTEXITCODE dotyczy ostatniego odpowiedniego wywołania natywnego/skryptu, dlatego odczytaj go natychmiast; git --version lub docker --version mogą go nadpisać. Skrypt nie wymusza exit 7 dla całej demonstracji; kontrolowane niepowodzenie dziecka nie jest niepowodzeniem demo. Nie wszystkie programy uznają każdy niezerowy kod za błąd biznesowy; sprawdź kontrakt narzędzia.

## Pytania i odpowiedzi

**Czy stderr i exit code to to samo?** Nie, to niezależne sygnały.

**Czy try/catch zawsze przechwyci exit 7?** Nie bez odpowiedniej obsługi kodu lub preference.

**Czy Docker --version dowodzi działającego daemon?** Nie, pokazuje wersję klienta.

**Czy można sprawdzić LASTEXITCODE po dowolnym kolejnym poleceniu natywnym?** Nie, wartość może zostać nadpisana.

## Pułapki i plan awaryjny

Gdy git lub docker nie są dostępne, pomiń ich wersje; to opcjonalne ścieżki. Przy innym zachowaniu sprawdź wersję pwsh i oba ustawienia preference. Nie wyłączaj globalnie obsługi błędów dla całej sesji. W razie niepowodzenia pokaż [oczekiwany wynik](EXPECTED-OUTPUT.md), oznaczając go jako przykład, nie wynik wykonania.

## Zastosowanie administracyjne

Integracja z git, docker, sqlcmd i narzędziami backupu; wymagaj jawnego kontraktu sukcesu, właściwego zakresu preference i zachowania kodu wyjścia.
