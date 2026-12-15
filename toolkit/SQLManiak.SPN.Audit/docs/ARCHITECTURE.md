# SPN-01 — Architecture & module foundation

## Decyzja architektoniczna

Osobny moduł `SQLManiak.SPN.Audit` w katalogu toolkit, bez zależności od planowanego `SQLManiak.PowerShell`. Pozwala na niezależny import i testy; integracja szkoleniowa przez publiczne funkcje w SPN-07, bez duplikacji logiki. Powiązanie z fazami 06, 07 i 09 repo.

## Granice zaufania

- Rdzeń SPN-01 jest czystym parserem: nie odczytuje katalogu/dysku (poza importem modułu), DNS ani sieci.
- Kolejne adaptery AD działają na istniejących prawach odczytu, z jawnym zakresem (konto, domena, DC, opcjonalnie las). Nie podnoszą uprawnień.
- Próby sieciowe wyłącznie opt-in, zatwierdzone cele, limity i timeouty; nie określają samodzielnie stanu usługi.
- Żadnego zapisu katalogu, DNS, sekretów, automatycznego usuwania SPN ani żądania biletów w imieniu innych osób.
- Raporty mogą zawierać dane infrastruktury: przechowywanie lokalne, ograniczone ACL, żadnych rzeczywistych danych w Git; przykłady jedynie syntetyczne.

## Publiczny kontrakt v1 (SPN-01)

`ConvertFrom-SqlManiakSpn -Spn <string>` przyjmuje również ciąg wejściowy z potoku; zachowuje kolejność i duplikaty, zwraca jeden obiekt na wejście.

| Pole | Typ / znaczenie |
|---|---|
| SchemaVersion | Int32 = 1 |
| RawSpn | string, dokładny tekst (bez trim/normalizacji) |
| ParseStatus | Parsed / Unsupported |
| Reason | null albo kod UnsupportedShape / PortOutOfRange |
| ServiceClass, HostName | string lub null |
| Port | Int32 1–65535 lub null |
| InstanceName, ServiceName | string lub null |

Parser rozpoznaje konserwatywny podzbiór MS-ADTS: serviceclass/hostname[:port lub :instancename][/servicename]. Port składa się wyłącznie z cyfr ASCII. Nazwy hosta ASCII, w tym FQDN/NetBIOS/alias; wielkość liter pozostaje bez zmian. Nie jest pełnym walidatorem DNS, AD ani poszczególnych klas usług. IPv6 z dwukropkami, spacje i inne nierozpoznane formy mają status Unsupported; nie są oznaczane jako błędne rejestracje. Częściowy wynik przy błędnym porcie nie jest podstawą do testów sieciowych.

Parsed to obserwacja syntaktyczna, nie dowód istnienia lub nieużywania usługi. Bez normalizacji na potrzeby porównania w tej fazie.

## Plan modelu dowodów (SPN-02+; niezaimplementowany)

- Inventory: identyfikator obiektu (GUID/DN), typ konta, raw SPN, parser v1, domena, DC, czas UTC i zakres, status kompletności.
- Delegation: osobne wartości klasycznej delegacji i KCD, RBCD z odrębnego obiektu docelowego; nieodczytane atrybuty nie znaczą False.
- Evidence: identyfikator obserwacji, źródło, czas, status Observed/NotObserved/Unknown/Error/NotRequested, ograniczenie, szczegóły. DNS/AD/TCP to niezależne obserwacje.
- Decision: KEEP/INVESTIGATE/REMOVE-CANDIDATE. Domyślne INVESTIGATE, brak automatycznego usuwania. Kandydat tylko z udokumentowanym potwierdzeniem wycofania uwzględniającym aliasy, VNN, właściciela usługi i inne zależności. Zatwierdzenie administratora AD poza modułem.

## Źródła

- [MS-ADTS: Service Principal Name](https://learn.microsoft.com/en-us/openspecs/windows_protocols/ms-adts/cd328386-4d97-4666-be33-056545c1cad2)
- [SQL Server SPN](https://learn.microsoft.com/en-us/sql/database-engine/configure-windows/register-a-service-principal-name-for-kerberos-connections)
- [PBIRS Kerberos](https://learn.microsoft.com/en-us/power-bi/report-server/configure-kerberos-powerbi-reports)
