# Demo 027 — Oczekiwane wyniki

Baseline kodu: b1255f94. Kontrakt i interpretacja, nie zapis rzeczywistej sesji.

## Uruchomienie

```powershell
./Demo.ps1
```

## Oczekiwane wyniki

Rows od 1 do 10, Bytes > 0, HasTable=True, HasUtf8=True, HasStyle=True, HasSummary=True, CleanedUp=True. Preview pokazuje tytuł Process report, tabelę i lokalny CSS; instruktor potwierdza wizualnie przed Enter. Preview z PassThru powoduje kontrolowany błąd przed utworzeniem fixture.

## Kryteria akceptacji i zmienność

PASS automatyczny: poprawny zakres Rows, dodatni Bytes, wszystkie flagi True i brak błędu. PASS wizualny: rzeczywisty podgląd potwierdzony przez instruktora i cleanup. Bez GUI podgląd pozostaje NOT_TESTED. Nie wymagaj stałego rozmiaru pliku. FAIL: brak znaczników, błędna prezentacja w wykonanym podglądzie lub pozostawiony katalog.

## W razie błędu

Bez GUI wykonaj tylko PassThru i oznacz podgląd jako NOT_TESTED. Jeśli aplikacja HTML się nie otworzy, nie zmieniaj skojarzeń automatycznie. Jeśli skrypt czeka na Enter, zakończ oglądanie przed potwierdzeniem. Nie publikuj raportu zawierającego rzeczywiste dane bez przeglądu. Zachowaj wyłącznie bezpieczne informacje diagnostyczne; nie oznaczaj niewykonanego testu jako PASS.
