# SQLManiak.IBMMQ

**0.2.0-preview | IBMMQ-02 — Connection Management**

Moduł PowerShell 7.6 (.NET 10) do przyszłej automatyzacji IBM MQ oraz funkcjonalnego zastąpienia niewielkiego narzędzia konsolowego. To niezależna implementacja, nie kopia kodu dostawcy. Nie zakładamy jeszcze zgodności funkcjonalnej ze starszą aplikacją.

## Wymagania i granice

- PowerShell 7.6.x, osobny proces `pwsh -NoProfile`.
- Zatwierdzony, lokalny klient IBM MQ i jego zależności pozyskane legalnie od producenta; nie są dystrybuowane w tym repozytorium.
- Import modułu jest inertny. Odczyt metadanych nie ładuje klienta. Jawny import biblioteki ładuje kod do procesu; używaj tylko zaufanego katalogu i zweryfikowanego SHA-256 pochodzącego z zatwierdzonego artefaktu. Hash sam w sobie nie dowodzi autentyczności.
- Nie instalujemy pakietów ani nie zmieniamy konfiguracji MQ. Jawne Connect/Test nawiązuje połączenie, Disconnect je zamyka. Nie otwieramy kolejek, nie wysyłamy ani nie odczytujemy wiadomości.
- Nie kopiuj rzeczywistych konfiguracji, certyfikatów, poświadczeń, wiadomości, binariów ani logów do publicznego repozytorium.
- IBM dokumentuje wsparcie .NET 10 w runtime od MQ 9.4.5; dokładny klient i jego status wsparcia wymagają weryfikacji. Wynik TypesResolved nie oznacza wsparcia producenta, kompletności zależności ani poprawnego połączenia.

## Funkcje

| Funkcja | Wynik |
|---|---|
| Get-IBMMQClientInfo | Tożsamość assembly, wersje, rozmiar, SHA-256, runtime i architektura procesu |
| Import-IBMMQLibrary | Jawny import zatwierdzonej DLL i rozpoznanie pięciu typów IBM.WMQ |
| Connect-IBMMQ | Jawne połączenie, identyfikator procesu/modułu bez natywnego uchwytu |
| Disconnect-IBMMQ | Zamknięcie połączenia po identyfikatorze |
| Test-IBMMQConnection | Nowe połączenie i rozłączenie; brak operacji na wiadomościach |

## Offline — bez klienta MQ

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.IBMMQ/Tests/Test-IBMMQ.ps1
pwsh -NoProfile -File ./toolkit/SQLManiak.IBMMQ/Tests/Test-IBMMQConnection.ps1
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

## Connection Management — preview

W nowym dedykowanym procesie zaimportuj moduł i zatwierdzony klient; dopiero potem użyj funkcji Connect/Test. Nie przeładowuj modułu w trakcie używania połączenia. Nie współdziel procesu z innymi klientami MQ.

```powershell
# Tylko własny lokalny lab; nie jest to konfiguracja produkcyjna.
$cred = Get-Credential -UserName app -Message 'Local MQ lab'
$conn = Connect-IBMMQ -HostName 127.0.0.1 -Port 15444 `
    -QueueManager SQLMANIAK.QM -Channel DEV.APP.SVRCONN `
    -Credential $cred -Security InsecureLoopback
try {
    $conn | Format-List
} finally {
    Disconnect-IBMMQ -ConnectionId $conn.ConnectionId
}
```

- Domyślnie TLS, jawny CipherSpec z ograniczonej listy, literalny DN serwera (bez wildcard), systemowy lub użytkownika magazyn certyfikatów. Klient i serwer wymagają poprawnie skonfigurowanego zaufania. Przykład TLS nie oznacza potwierdzonej negocjacji TLS; test rzeczywisty pozostaje wymagany.
- InsecureLoopback wymaga jawnego trybu i literalnego 127.0.0.1; do jednorazowego lokalnego labu z nieprodukcyjnymi hasłami.
- Credential przekazujemy jako PSCredential; API IBM wymaga hasła jako string w pamięci na czas wywołania. Nie loguj surowych obiektów wyjątków, zmiennych ani diagnostyki klienta. Nie zapisujemy poświadczeń w rejestrze uchwytów. Wyjątki wrappera podają typ i/lub MQ CompletionCode/ReasonCode, bez surowych komunikatów.
- Używamy hashtable per connection (managed transport, MQCSP, reconnect disabled), bez modyfikacji globalnego MQEnvironment; jawnie odrzucamy wybrane zmienne środowiskowe, które mogą przekierować połączenie. Nie jest to pełna izolacja dostawcy od wszystkich konfiguracji klienta.
- Test oznacza nowe połączenie i potwierdzone rozłączenie, nie ciągłą dostępność ani test put/get. Nie polegamy na IsConnected jako aktywnym teście sieci.
- Timeout: operacje synchroniczne IBM MQ mogą blokować. IBM dokumentuje, że Connect_Timeout z konfiguracji TCP nie obejmuje managed .NET. Nie deklarujemy twardego limitu czasu, nie uruchamiamy porzuconych zadań w tle; do czasu wdrożenia i zweryfikowania watchdog używaj dedykowanego procesu, który można zakończyć. Wymóg timeoutu pozostaje otwarty.
- Przy failed disconnect uchwyt pozostaje do jawnej ponownej próby, a przy braku możliwości potwierdzenia zamknięcia zakończ dedykowany proces. Usunięcie modułu tylko próbuje sprzątnąć uchwyty.

[Izolowane laboratorium Docker i live probe](Lab/README.md).

## Następne kroki

Zobacz [plan i bramki akceptacyjne](docs/IBMMQ-ROADMAP.md).

## Dokumentacja producentów

- [IBM MQ classes for .NET](https://www.ibm.com/docs/en/ibm-mq/9.4.x?topic=applications-installing-mq-classes-net)
- [IBM MQ 9.4.5](https://www.ibm.com/docs/en/ibm-mq/9.4.x?topic=delivery-whats-new-changed-in-mq-945)
- [PowerShell support lifecycle](https://learn.microsoft.com/powershell/scripting/powershell-support-lifecycle)
