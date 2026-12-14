# Demo 030 — Oczekiwane wyniki

Baseline kodu: b1255f94. Kontrakt i interpretacja, nie zapis rzeczywistej sesji.

## Uruchomienie

Użyj parametrów zatwierdzonego LAB opisanych w [INSTRUCTOR.md](INSTRUCTOR.md). Nie uruchamiaj bez kontroli endpointu.

## Oczekiwane wyniki

Jeden obiekt Connection oraz niepusta VisibleDatabases. Dla zatwierdzonego LAB SQL Authentication: AuthenticationRequested=SQL, rzeczywisty AuthScheme=SQL, NetTransport=TCP, SessionId dodatni; oczekiwane IsSysadmin=0 i IsDbOwner=0 dla przygotowanego loginu. EncryptionRequested=Mandatory; CertificateValidationRequested=False przy świadomym wyjątku, True bez niego. Wersja, edycja, login, SessionId oraz widoczne bazy zależą od LAB. Konsola bez PassThru kończy się SQL HEALTH CHECK: PASS.

## Kryteria akceptacji i zmienność

PASS podstawowy: poprawny kształt raportu i zgodność rzeczywistego kontekstu z zatwierdzonym LAB, bez nieobsłużonego błędu. PASS TLS wymaga osobnego odczytu sys.dm_exec_connections dla tej samej żywej sesji: encrypt_option=TRUE; nie myl go z flagami klienta. Negatywne przypadki: błędne hasło odrzucone, niezaufany certyfikat odrzucony bez wyjątku, TrustLabCertificate dla nie-loopback odrzucony przed połączeniem. Windows Authentication i pozytywna walidacja zaufanego certyfikatu nie były objęte wcześniejszą akceptacją LAB. FAIL: błędny kontekst, nieoczekiwany sukces negatywnego testu lub błąd. Brak dowodu DMV oznacz jako NOT_TESTED, nie jako PASS TLS.

## W razie błędu

Jeśli nie ma zatwierdzonego LAB lub modułu, oznacz test jako NOT_TESTED. Przy błędzie logowania lub certyfikatu nie ujawniaj haseł i nie wyłączaj walidacji na zdalnym endpoint. Negatywne testy wykonuj tylko w dedykowanym LAB; nie próbuj wielokrotnie błędnego hasła. Jeśli sesja zniknęła przed odczytem DMV, brak wiersza nie jest dowodem braku szyfrowania; potrzebna jest osobna żywa sesja kontrolna. Zachowaj wyłącznie bezpieczne informacje diagnostyczne; nie oznaczaj niewykonanego testu jako PASS.
