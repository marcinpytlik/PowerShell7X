# Bezpieczeństwo

Nie zgłaszaj publicznie podatności zawierających sekrety lub dane środowisk. Skontaktuj się prywatnie z właścicielem repozytorium (profil GitHub).

- Nie zapisujemy haseł, tokenów, kluczy prywatnych, plików .env ani danych produkcyjnych.
- Tylko izolowane środowiska laboratoryjne i syntetyczne dane.
- Operacje zmieniające stan wymagają jawnego wskazania celu; funkcje administracyjne powinny używać SupportsShouldProcess tam, gdzie ma zastosowanie.
- Bez domyślnego ExecutionPolicy Bypass, wyłączania TLS, globalnego TrustedHosts * lub szerokich uprawnień tenantowych.
- Chmura: identyfikacja tenantu/subskrypcji, kontrola kosztów, sprzątanie tylko własnych zasobów.
- Materiały instruktorskie wymagające poufności przechowujemy poza tym publicznym repozytorium.
