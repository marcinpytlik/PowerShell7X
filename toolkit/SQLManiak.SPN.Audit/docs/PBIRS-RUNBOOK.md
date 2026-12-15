# Runbook DBA — SPN i Kerberos dla PBIRS/RDL

## Cel i odpowiedzialność

DBA odczytuje katalog w dozwolonej OU/domenie, sprawdza dowody infrastrukturalne oraz przygotowuje rekomendację. Właściciel usługi potwierdza zależności i stan cyklu życia. Administrator AD niezależnie weryfikuje zlecenie, uzyskuje akceptację, planuje rollback i wykonuje ewentualną zmianę poza modułem. DBA ponownie odczytuje i testuje raporty. Nie potrzeba uprawnień zapisu AD dla audytu; ograniczony odczyt może nie ujawniać wszystkich informacji.

## Tożsamość i przepływ

```mermaid
flowchart LR
  U["Użytkownik raportu"] -->|"HTTP / Windows Auth"| R["PBIRS — konto usługi"]
  R -->|"RDL / źródło ODBC"| D["SQL Server — konto usługi SQL"]
  C["AD / KDC"] -.-> R
  C -.-> D
  S["Poświadczenia źródła RDL"] -.-> R
  P["SQL Agent / proxy SSIS"] -->|"Osobny kontekst wykonania"| D
```

- Uwierzytelnienie użytkownika w PBIRS nie dowodzi przekazania jego tożsamości do SQL.
- Jeżeli źródło korzysta z zapisanych poświadczeń Windows i nie podszywa się pod użytkownika oglądającego raport, połączenie do SQL może korzystać z zapisanej tożsamości; nie należy zakładać klasycznego double hop użytkownika. Przy Windows Integrated Security przekazywanie tożsamości zdalnego użytkownika wymaga odpowiedniej konfiguracji delegacji. Zależy to od trybu źródła i providera.
- `Trusted_Connection=True` wskazuje uwierzytelnianie zintegrowane w obsługującym je sterowniku SQL; nie określa samoistnie, którego tokena Windows użyto. DSN może dostarczać parametry połączenia, a RDL/provider poświadczenia lub własne nadpisania. Sprawdź efektywne ustawienia oraz konkretną sesję SQL; nie zakładaj pierwszeństwa bez weryfikacji sterownika.
- SQL Agent proxy dla SSIS i konto usługi PBIRS to osobne ścieżki. Prawidłowo wykonany job nie potwierdza delegacji PBIRS. `TrustedForDelegation=False` wyłącza bit klasycznej nieograniczonej delegacji, lecz nie jest dowodem braku RBCD na docelowych obiektach. Pusta/niedostępna lista KCD pozostaje obserwacją o ograniczonym zakresie.
- HTTP SPN dla nazwy publikacji PBIRS powinien odpowiadać rzeczywistej tożsamości usługi przyjmującej Kerberos. Dla SQL TCP sprawdzaj rzeczywistą nazwę połączenia (również VNN FCI/listener/alias) i jawny port, nie tylko fizyczny węzeł. KCD jest ograniczeniem celów delegacji; RBCD ma osobną konfigurację na zasobie. Nie włączaj nieograniczonej delegacji jako testu.

### Potwierdź rzeczywistą sesję

W autoryzowanym raporcie diagnostycznym / zapytaniu wykonywanym przez identycznie skonfigurowane źródło, jeśli dozwolone:

```sql
SELECT ORIGINAL_LOGIN() AS original_login,
       SUSER_SNAME() AS current_login,
       @@SERVERNAME AS connected_server,
       c.net_transport,
       c.auth_scheme
FROM sys.dm_exec_connections AS c
WHERE c.session_id = @@SPID;
```

Jeżeli DMV jest niedostępne, poproś DBA o uzgodnioną korelację sesji; nie podnoś uprawnień raportu dla testu. Wynik dotyczy tej sesji SQL, nie połączenia przeglądarki do PBIRS. Testuj dwa różne uprawnione konta oglądające raport, wykonania interaktywne i subskrypcje (jeśli używane), świeże wykonania bez polegania na cache; kontroluj również odrębne zadania Agent. Logi i nazwę użytkownika zachowaj lokalnie zgodnie z polityką. Brak błędu po restarcie usług nie jest sam w sobie dowodem konkretnej ścieżki Kerberos.

## Audyt — krok po kroku

1. Uzgodnij zakres kont, DC, OU, okno testów, źródła CMDB i dozwolone cele DNS/TCP. Sprawdź typ DSN, architekturę sterownika, tryb poświadczeń RDL i konfigurację usługi bez odczytu/udostępniania haseł.
2. Import modułu i inwentaryzacja w aktualnym kontekście Windows. Wartości poniżej są fikcyjne; podstaw zatwierdzone. Nie skanuj automatycznie całej domeny.

```powershell
Import-Module ./toolkit/SQLManiak.SPN.Audit/SQLManiak.SPN.Audit.psd1
$inventory = @(Get-SqlManiakSpnInventory -Account 'svc-pbirs','svc-sql' -Server 'dc.example.test' -SearchBase 'DC=example,DC=test')
$inventory | Get-SqlManiakDelegationState
$duplicates = $inventory | Get-SqlManiakSpnDuplicate
```

3. Najpierw zbierz dowody z CMDB, właściciela, konfiguracji aplikacji, aliasów i klastrów. Następnie, tylko na wyraźnie zatwierdzonych celach, obserwacje dostawców. Przykład opt-in (adres/port sprawdzone niezależnie):

```powershell
$observations = @(
    Resolve-SqlManiakSpnHost -HostName 'sql-fci.example.test' -Live
    Get-SqlManiakSpnComputer -HostName 'sql-fci.example.test' -Server 'dc.example.test' -SearchBase 'DC=example,DC=test' -Live
    Test-SqlManiakSpnEndpoint -HostName 'sql-fci.example.test' -IPAddress '192.0.2.30' -Port 1520 -Live
)
$evidence = @($inventory | Get-SqlManiakSpnEvidence -Observation $observations)
$evidence | Get-SqlManiakSpnClassification -DuplicateSummary $duplicates
```

4. Bez ręcznej recenzji wynik pozostaje INVESTIGATE. Recenzje przygotuj zgodnie z [kontraktem SPN-04](SPN-04-CONTRACT.md) i przykładowym [fixture szkoleniowym](../Demos/Fixtures/pbirs-scenario.json). Wymagaj aktualnych dokumentów: stan usługi, potwierdzenie właściciela, aliasy/FCI, konsumenci, konflikt własności. Nie kopiuj daty przykładu do produkcji.
5. Użyj rzeczywistej daty oceny (domyślnej) i lokalnego katalogu z kontrolowanym ACL. Każdy eksport ma nową nazwę. Poniżej `$reviews` to rzeczywiście zweryfikowane recenzje lub pusta tablica, nie syntetyczne dane. 

```powershell
$reviews = @() # zastąp lokalnymi, zweryfikowanymi recenzjami, jeśli są
$classification = @($evidence | Get-SqlManiakSpnClassification -Review $reviews -DuplicateSummary $duplicates)
$out = 'C:\Audit\SPN' # istniejący katalog lokalny, poza repo
$classification | Export-SqlManiakSpnReport -Format HTML -Path (Join-Path $out 'report.html')
$inventory | Export-SqlManiakSpnSnapshot -Path (Join-Path $out 'before.json')
$classification | New-SqlManiakSpnChangeRequest -Path (Join-Path $out 'review-packet.json')
```

6. Administrator AD potwierdza aktualny GUID właściciela, dokładny SPN, rzeczywiste zależności, zatwierdzenie, okno oraz ścieżkę przywrócenia. Brak danych, duplikat, błąd DNS/TCP, alias lub niepełny odczyt nie jest dowodem nieużywania. Nie traktuj SHA256 jako podpisu/autentyczności.
7. Po niezależnie wykonanej zmianie i konwergencji AD wykonaj ponowny odczyt identycznego zakresu, zapisz nowy snapshot, porównaj widoczne wartości zgodnie z [SPN-05](SPN-05-CONTRACT.md), potwierdź raporty/Agent i tożsamość rzeczywistej sesji. Pusta/niedostępna właściwość nie dowodzi usunięcia. Porównanie nie obejmuje pełnej semantyki KCD/RBCD.

## Checklista przed użyciem w zatwierdzonej produkcji

- [ ] Zweryfikowany build i odpowiedni runtime/RSAT; operator ma tylko uprawnienia potrzebne do odczytu.
- [ ] Zatwierdzony zakres, jawny DC, cele sieciowe i właściciele usług.
- [ ] Wykonane testy integracyjne w izolowanym labie; nieudokumentowane przypadki oznaczone NOT RUN.
- [ ] Oddzielny ACL katalogu raportów; retencja i zasady przekazywania uzgodnione.
- [ ] Zebrane niezależne dowody i analiza konsumentów (RDL/PBIX, ODBC, SSIS, integracje, FCI/VNN).
- [ ] Zatwierdzona procedura zmiany i rollback należą do administratorów AD; moduł nie wykonuje zmian.
- [ ] Po zmianie: ponowny odczyt, kontrola sesji SQL i testy funkcjonalne.

## Dokumentacja Microsoft

- [Poświadczenia i połączenia źródeł raportów SSRS](https://learn.microsoft.com/en-us/sql/reporting-services/report-data/specify-credential-and-connection-information-for-report-data-sources)
- [PBIRS — Kerberos dla raportów Power BI (scenariusz PBIX; koncepcje dotyczą też innych źródeł)](https://learn.microsoft.com/en-us/power-bi/report-server/configure-kerberos-powerbi-reports)
- [SQL Server — SPN i auth_scheme](https://learn.microsoft.com/en-us/sql/database-engine/configure-windows/register-a-service-principal-name-for-kerberos-connections)
- [KCD i RBCD](https://learn.microsoft.com/en-us/windows-server/security/kerberos/kerberos-constrained-delegation-overview)
