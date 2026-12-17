# SQLManiak.IBMMQ

**0.1.0-preview | IBMMQ-00/01 — Foundation & Client Discovery**

Moduł PowerShell 7.6 (.NET 10) do przyszłej automatyzacji IBM MQ oraz funkcjonalnego zastąpienia niewielkiego narzędzia konsolowego. To niezależna implementacja, nie kopia kodu dostawcy. Nie zakładamy jeszcze zgodności funkcjonalnej ze starszą aplikacją.

## Wymagania i granice

- PowerShell 7.6.x, osobny proces `pwsh -NoProfile`.
- Zatwierdzony, lokalny klient IBM MQ i jego zależności pozyskane legalnie od producenta; nie są dystrybuowane w tym repozytorium.
- Import modułu jest inertny. Odczyt metadanych nie ładuje klienta. Jawny import biblioteki ładuje kod do procesu; używaj tylko zaufanego katalogu i zweryfikowanego SHA-256 pochodzącego z zatwierdzonego artefaktu. Hash sam w sobie nie dowodzi autentyczności.
- Nie instalujemy pakietów, nie łączymy się z Queue Managerem, nie wysyłamy ani nie odczytujemy wiadomości, nie zmieniamy konfiguracji.
- Nie kopiuj rzeczywistych konfiguracji, certyfikatów, poświadczeń, wiadomości, binariów ani logów do publicznego repozytorium.
- IBM dokumentuje wsparcie .NET 10 w runtime od MQ 9.4.5; dokładny klient i jego status wsparcia wymagają weryfikacji. Wynik TypesResolved nie oznacza wsparcia producenta, kompletności zależności ani poprawnego połączenia.

## Funkcje

| Funkcja | Wynik |
|---|---|
| Get-IBMMQClientInfo | Tożsamość assembly, wersje, rozmiar, SHA-256, runtime i architektura procesu |
| Import-IBMMQLibrary | Jawny import zatwierdzonej DLL i rozpoznanie pięciu typów IBM.WMQ |

## Offline — bez klienta MQ

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.IBMMQ/Tests/Test-IBMMQ.ps1
```

## Lokalny probe — bez połączenia MQ

```powershell
Import-Module ./toolkit/SQLManiak.IBMMQ/SQLManiak.IBMMQ.psd1 -Force
$info = Get-IBMMQClientInfo -LiteralPath 'C:\MQ-Lab\amqmdnetstd.dll'
$info | Format-List
```

Porównaj hash z zatwierdzonym artefaktem. Następnie w nowym procesie uruchom:

```powershell
# Ustaw $ApprovedHash na niezależnie zweryfikowane 64 znaki SHA-256.
pwsh -NoProfile -File ./toolkit/SQLManiak.IBMMQ/Tests/Test-IBMMQClientLoad.ps1 `
    -LiteralPath 'C:\MQ-Lab\amqmdnetstd.dll' `
    -ExpectedSHA256 $ApprovedHash
```

Test celowo wymaga nowego procesu; Remove-Module nie usuwa assembly z domyślnego kontekstu ładowania. Przy błędzie ładowania lub konfliktach zależności zakończ proces; nie kopiuj przypadkowych DLL i nie ignoruj błędów. Współładowanie z innymi modułami nie jest celem tego wydania. Nie uruchamiaj testu na nieznanej bibliotece.

## Następne kroki

Zobacz [plan i bramki akceptacyjne](docs/IBMMQ-ROADMAP.md).

## Dokumentacja producentów

- [IBM MQ classes for .NET](https://www.ibm.com/docs/en/ibm-mq/9.4.x?topic=applications-installing-mq-classes-net)
- [IBM MQ 9.4.5](https://www.ibm.com/docs/en/ibm-mq/9.4.x?topic=delivery-whats-new-changed-in-mq-945)
- [PowerShell support lifecycle](https://learn.microsoft.com/powershell/scripting/powershell-support-lifecycle)
