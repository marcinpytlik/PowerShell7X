# SPN-03 — Infrastructure observations

## Granica bezpieczeństwa
Każdy z trzech adapterów jest domyślnie nieaktywny, wymaga wyraźnego -Live i pojedynczego wskazanego celu. Nie skanujemy zakresu adresów ani portów, nie żądamy biletów, nie wysyłamy payloadu, nie pobieramy bannerów, nie logujemy się do usług i nie zmieniamy konfiguracji. Operator zatwierdza host/DC/zakres oraz literal IP/port niezależnie od SPN. W repo tylko syntetyczne dane.

## Obserwacja v3

SchemaVersion=3, ObservationId (GUID dla adapterów), ObservedUtc (UTC), Kind (DNS/ADComputer/TCP; CMDB może być jawnie dostarczonym rekordem zewnętrznym), HostName (etykieta korelacji), Source, Status, Reason, Details. Obserwacje zewnętrzne wymagają sprawdzenia źródła przez operatora; agregator nie uwierzytelnia danych. Statusy: Observed, NotObserved, Unknown, Error, NotRequested. Observed to wynik danej próby, nie dowód używania SPN. NotObserved to brak obserwacji, nie dowód nieistnienia. Error/Unknown nie są wynikiem negatywnym.

## Adaptery

- Resolve-SqlManiakSpnHost: Windows DnsClient; A i AAAA, wyłącznie rekordy Answer (IP/CNAME). Zapytanie o jawny FQDN z końcową kropką, bez hosts file i fallback LLMNR/NetBIOS. Krótka nazwa wymaga osobnego, zatwierdzonego FQDN; nie zgadujemy sufiksu. Optional DnsServer; bez wartości resolver systemowy. QuickTimeout jest kontrolowany przez dostawcę, nie gwarantuje sztywnego czasu; osobne statusy dwóch zapytań. Nie śledzimy aliasów dodatkowymi zapytaniami, CNAME to wskazówka, nie dowód.
- Get-SqlManiakSpnComputer: jawny DC i SearchBase dla Live, dokładne dNSHostName (FQDN) albo sAMAccountName z $ (krótka nazwa), maksymalnie 2 widoczne dopasowania, bez skanu domeny. Timeout ADWS zależny od dostawcy. Obiekt w AD nie oznacza działającego hosta; brak obiektu może oznaczać VNN, alias, AG listener, ACL lub niepełny zakres.
- Test-SqlManiakSpnEndpoint: HostName wyłącznie etykieta, jawny literal IPv4/IPv6, jeden port 1–65535, limit 100–5000 ms, domyślnie 1500 ms, cancellation token i Dispose. Brak automatycznej rezolucji DNS, brak prób dla wszystkich adresów, portów i protokołów. TcpConnected oznacza sukces warstwy TCP; brak sukcesu nie identyfikuje usługi ani przyczyny. Timeout/odmowa nie dowodzą wycofania.
- Get-SqlManiakSpnEvidence: obliczenia offline dla snapshotów v2 i podanych obserwacji v3; jeden wiersz na raw SPN, zachowuje powtórzenia i unsupported. Dokładne porównanie host bez rozróżniania wielkości liter, TCP dodatkowo wymaga zgodnego jawnego portu ze SPN; nie wnioskuje portów z klasy usługi, nie dopasowuje CNAME/short/FQDN automatycznie. Brak dowodów => NoMatchingObservations. Wszystkie decyzje INVESTIGATE (SPN-04 dopiero wprowadzi klasyfikację ręczną). Status portu nie identyfikuje SQL/HTTP/SSPI.

## Referencje
- https://learn.microsoft.com/en-us/powershell/module/dnsclient/resolve-dnsname
- https://learn.microsoft.com/en-us/powershell/module/activedirectory/get-adobject
- https://learn.microsoft.com/en-us/dotnet/api/system.net.sockets.tcpclient.connectasync
