\# Homelab – Segmentacja sieci, WISP \& Firewall Default Deny (MikroTik RouterOS v7)



Dokumentacja techniczna \*\*Etapu 1\*\* budowy domowego laboratorium sieciowo-bezpieczeństwowego (Homelab). Projekt skupia się na zaprojektowaniu i wdrożeniu odseparowanej sieci laboratoryjnej opartej na modelu \*\*Zero Trust / Default Deny\*\*, przygotowanej pod dalszą rozbudowę o wirtualizację (Proxmox VE), DNS Sinkhole oraz centralny monitoring (SIEM).



\## Założenia i cel projektu



\* \*\*Praca bez kabla od routera operatora (tryb WISP):\*\* router odbiera internet bezprzewodowo w paśmie 5 GHz (Wi-Fi 6 / `station`), tworząc całkowicie niezależną, przewodową i bezprzewodową infrastrukturę LAN bez ingerencji w sieć domowników.

\* \*\*Segmentacja Warstwy 2 i 3 (802.1Q):\*\* podział sieci na 4 odizolowane strefy VLAN z wykorzystaniem filtrowania na przełączniku (`Bridge VLAN Filtering`) oraz oddzielnego portu ratunkowego poza bridge'em (\*Off-Bridge Management\*).

\* \*\*Ochrona przed ruchem bocznym (Lateral Movement):\*\* polityka firewalla \*\*Default Deny\*\* w łańcuchach `input` i `forward`, izolacja stref nieufnych od podsieci operatora (lista `RFC1918`) oraz logowanie odrzuconych pakietów pod przyszłą integrację z SIEM.

\* \*\*Bezpieczeństwo zarządzania (Hardening):\*\* ograniczenie powierzchni ataku routera poprzez wyłączenie nieszyfrowanych usług, zawężenie dostępu administracyjnego do strefy `MGMT` i wyłączenie nieużywanego stosu IPv6.



\## Struktura repozytorium



```text

.

├── README.md

├── .gitignore

├── configs/

│   └── mikrotik-hap-ax2-sanitized.rsc   # Zanonimizowany eksport konfiguracji RouterOS

└── docs/

&#x20;   ├── network-topology.jpg             # Schemat topologii sieci (draw.io)

&#x20;   ├── fw-drop-vlan20.png               # Logi blokad firewalla (VLAN 20 + WAN)

&#x20;   └── fw-drop-vlan40.png               # Logi blokad firewalla (VLAN 40 Attack Lab)

```



\## Sprzęt i środowisko



| Parametr | Wartość |

| :--- | :--- |

| \*\*Router / Firewall\*\* | MikroTik hAP ax² (`C52iG-5HaxD2HaxD-TC`) |

| \*\*System operacyjny\*\* | RouterOS `7.25.3` |

| \*\*Hostname\*\* | `MT-Homelab-GW` |

| \*\*Łącze WAN\*\* | WISP – `wifi1` (5 GHz, 802.11ax, `station` + NAT Masquerade) |

| \*\*Okablowanie\*\* | Patchcordy UTP kat. 6 (CU), oznaczone kolorystycznie według ról portów |



\## Topologia sieci



!\[Schemat topologii sieci Homelab](docs/network-topology.jpg)



\## Plan adresacji i przypisanie portów



Adresacja `10.10.X.0/24` pozwala uniknąć konfliktów z podsiecią routera operatora (`192.168.x.x`). W każdym VLAN-ie zakres `.2–.49` został zarezerwowany na statyczne adresy infrastruktury, a pula DHCP obejmuje zakres `.50–.200`.



| Interfejs / Port | Strefa / VLAN | Podsieć (Brama) | Tryb L2 (802.1Q) | Przeznaczenie |

| :--- | :--- | :--- | :--- | :--- |

| \*\*`wifi1` (5 GHz)\*\* | \*\*WAN (WISP)\*\* | DHCP operatora (`dhcp-wan`) | Poza bridge (L3) | Odbiór internetu z routera ISP (Double NAT) |

| \*\*`ether1`\*\* | \*\*VLAN 10 – Trusted\*\* | `10.10.10.0/24` (`.1`) | Access (PVID 10, untagged) | Stacja robocza / PC administratora |

| \*\*`ether2`\*\* | \*\*Trunk 802.1Q\*\* | VLAN `10`, `20`, `40` | Trunk (`admit-only-vlan-tagged`) | Przyszły serwer wirtualizacji (Proxmox VE) |

| \*\*`ether3`\*\* | \*\*VLAN 40 – Attack Lab\*\* | `10.10.40.0/24` (`.1`) | Access (PVID 40, untagged) | Izolowana piaskownica (Kali Linux, podatne VM) |

| \*\*`ether4`\*\* | \*\*VLAN 20 – Servers\*\* | `10.10.20.0/24` (`.1`) | Access (PVID 20, untagged) | Strefa serwerowa / testy usług i zarządzania |

| \*\*`wifi2` (2,4 GHz)\*\* | \*\*VLAN 30 – IoT\*\* | `10.10.30.0/24` (`.1`) | Access (PVID 30, untagged) | Odizolowane Wi-Fi (`Homelab-IoT`, WPA2-PSK, WPS off) |

| \*\*`ether5`\*\* | \*\*Rescue (Off-Bridge)\*\* | `192.168.99.0/24` (`.1`) | Poza bridge (L3) | Port serwisowy/ratunkowy (`192.168.99.10–20`) |



\## Polityka firewalla (Default Deny)



Wszystkie reguły działają w modelu jawnego zezwalania (\*allowlist\*) z domyślną blokadą i logowaniem na końcu obu łańcuchów:



\* \*\*Ochrona samego routera (`input`):\*\*

&#x20; \* Pełny dostęp administracyjny wyłącznie z listy `MGMT` (`ether5` oraz `vlan10-trusted`).

&#x20; \* Zapytania DNS (`UDP/TCP 53`) dozwolone dla listy `VLAN`; wewnętrzne ICMP dozwolone z `!WAN`.

&#x20; \* Reszta ruchu odrzucana i logowana z prefiksem `FW-INPUT-DROP:`.

\* \*\*Segmentacja między VLAN-ami (`forward`):\*\*

&#x20; \* Aktywne `FastTrack` dla połączeń `established,related`.

&#x20; \* `VLAN 10 (Trusted)` → dostęp do Internetu, `VLAN 20 (Servers)` oraz `VLAN 40 (Attack Lab)`.

&#x20; \* `VLAN 20 (Servers)`, `VLAN 30 (IoT)` i `VLAN 40 (Attack Lab)` → wyjście wyłącznie do publicznego internetu (`out-interface-list=WAN`, `dst-address-list=!RFC1918`), co blokuje dostęp zarówno do pozostałych VLAN-ów, jak i do sieci lokalnej operatora.

&#x20; \* `VLAN 40` ma wydzieloną osobną regułę wyjścia do WAN (możliwość szybkiego odcięcia internetu na czas analizy malware).

&#x20; \* Reszta ruchu odrzucana i logowana z prefiksem `FW-FWD-DROP:`.



\### Macierz komunikacji



| Źródło / Cel | Router (`MGMT`) | Internet (Public) | Sieć ISP (`RFC1918`) | VLAN 10 | VLAN 20 | VLAN 30 | VLAN 40 |

| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |

| \*\*VLAN 10 (Trusted)\*\* | Allow | Allow | Allow | — | Allow | Drop | Allow |

| \*\*VLAN 20 (Servers)\*\* | DNS only | Allow | \*\*Drop\*\* | \*\*Drop\*\* | — | \*\*Drop\*\* | \*\*Drop\*\* |

| \*\*VLAN 30 (IoT)\*\* | DNS only | Allow | \*\*Drop\*\* | \*\*Drop\*\* | \*\*Drop\*\* | — | \*\*Drop\*\* |

| \*\*VLAN 40 (Attack Lab)\*\* | DNS only | Allow \*(toggle)\* | \*\*Drop\*\* | \*\*Drop\*\* | \*\*Drop\*\* | \*\*Drop\*\* | — |

| \*\*ether5 (Rescue)\*\* | Allow | Allow | Allow | \*\*Drop\*\* | \*\*Drop\*\* | \*\*Drop\*\* | \*\*Drop\*\* |



\## Hardening urządzenia



\* \*\*Konta użytkowników:\*\* utworzono dedykowane konto administratora z silnym hasłem i wyłączono domyślne konto `admin` \*(ze względów bezpieczeństwa RouterOS nie uwzględnia bazy `/user` w pliku eksportu `.rsc`)\*.

\* \*\*Usługi zarządzania:\*\* wyłączono `telnet`, `ftp`, `www`, `api` oraz `api-ssl`. Dostęp do `winbox` i `ssh` ograniczono parametrem `available-from` wyłącznie do `192.168.99.0/24` i `10.10.10.0/24`.

\* \*\*Warstwa 2 i wykrywanie sąsiadów:\*\* `MAC-Server`, `MAC-WinBox` oraz `Neighbor Discovery (MNDP/LLDP)` ograniczone wyłącznie do listy `MGMT`.

\* \*\*Usługi nieużywane:\*\* globalnie wyłączono stos IPv6 (`disable-ipv6=yes`), aby zapobiec omijaniu reguł segmentacji IPv4, oraz wyłączono automatyczne udostępnianie SMB/media (`/disk settings`).

\* \*\*Synchronizacja czasu:\*\* uruchomiono klienta NTP (`pl.pool.ntp.org`, strefa `Europe/Warsaw`) pod spójną korelację znaczników czasu w logach.



\## Weryfikacja i testy izolacji



Przeprowadzono testy weryfikacyjne na każdym porcie fizycznym i interfejsie radiowym (pobranie dzierżawy DHCP, dostęp do `1.1.1.1`, próba komunikacji między VLAN-ami oraz próba otwarcia portu WinBox `TCP/8291` z odizolowanych stref):



| Testowany port / strefa | Pobrany adres IP | Dostęp do internetu | Ping do `VLAN 10` / sieci ISP | Port `TCP/8291` (WinBox) | Status |

| :--- | :--- | :---: | :---: | :---: | :---: |

| `ether1` (VLAN 10) | `10.10.10.x` | OK | OK | `TcpTestSucceeded: True` | PASS |

| `ether4` (VLAN 20) | `10.10.20.x` | OK | Timeout (`FW-FWD-DROP`) | `TcpTestSucceeded: False` | PASS |

| `wifi2` (VLAN 30) | `10.10.30.x` | OK | Timeout (`FW-FWD-DROP`) | `TcpTestSucceeded: False` | PASS |

| `ether3` (VLAN 40) | `10.10.40.x` | OK | Timeout (`FW-FWD-DROP`) | `TcpTestSucceeded: False` | PASS |

| `ether2` (Trunk 802.1Q) | Brak (dla nietagowanego hosta) | Brak | Brak | Brak | PASS |



\### Dowód działania reguł w logach routera



\*\*Blokada ruchu ze strefy serwerowej (`vlan20-servers`) oraz nieautoryzowanego ruchu z `WAN` (`wifi1`):\*\*



!\[Logi blokad firewalla VLAN 20 i WAN](docs/fw-drop-vlan20.png)



\*\*Blokada ruchu z odizolowanej piaskownicy (`vlan40-lab`):\*\*



!\[Logi blokad firewalla VLAN 40 Attack Lab](docs/fw-drop-vlan40.png)



\## Konfiguracja



Zanonimizowany eksport konfiguracji RouterOS (usunięto `software id`, `serial number`, adres `admin-mac` oraz SSID operatora):



\* \[`configs/mikrotik-hap-ax2-sanitized.rsc`](configs/mikrotik-hap-ax2-sanitized.rsc)



> \*\*Uwaga przed importem:\*\* Plik `.rsc` ma charakter referencyjny i nie należy wgrywać go bezpośrednio na router bez wcześniejszego dostosowania. Przed zastosowaniem należy uzupełnić własne dane w sekcji `/interface wifi` (`ssid`, `passphrase`), utworzyć własne konto administratora przed wyłączeniem `admin` oraz zachować kolejność konfiguracji (najpierw port ratunkowy `ether5`, dopiero potem `vlan-filtering=yes` i reguły firewalla).



\## Napotkane problemy i wnioski (Lessons Learned)



\* \*\*Potencjalna luka w domyślnym firewallu IPv6 (`defconf`):\*\* Podczas audytu wyeksportowanej konfiguracji `.rsc` okazało się, że fabryczne reguły `/ipv6 firewall filter` zezwalały na ruch ze wszystkich interfejsów przypisanych do listy `LAN` (w tym izolowanych VLAN-ów 20, 30 i 40). Ponieważ sieć działa obecnie wyłącznie w IPv4, globalnie wyłączyłem stos IPv6 (`disable-ipv6=yes`), aby uniknąć obejścia segmentacji.

\* \*\*Brak sprzętowego odciążania FastTrack (`hw-offload`):\*\* Próba dodania parametru `hw-offload=yes` do reguły FastTrack w RouterOS 7.25.3 zwróciła błąd składni. MikroTik hAP ax² realizuje FastTrack programowo (bez L3 Hardware Offloading znanego z wyższych serii CRS/CCR), dlatego regułę wdrożono bez tej opcji.

\* \*\*Izolacja sieci operatora przy Double NAT (WISP):\*\* W trybie WISP sama blokada ruchu między VLAN-ami nie chroniła sieci lokalnej routera ISP przed strefami nieufnymi (VLAN 20/30/40). Rozwiązaniem było dodanie listy adresów prywatnych `RFC1918` i ograniczenie wyjścia tych stref do `out-interface-list=WAN` z warunkiem `dst-address-list=!RFC1918`.

\* \*\*Port ratunkowy `ether5` (Off-Bridge Management):\*\* Wydzielenie osobnego portu L3 poza `bridge` przed włączeniem `vlan-filtering=yes` pozwoliło bezpiecznie testować reguły L2 i firewalla bez ryzyka odcięcia dostępu (przy wypiętym kablu serwer DHCP na tym porcie normalnie zgłasza flagę `I – Interface not running`).



\## Plan rozbudowy (Roadmap – Etap 2)



\- \[ ] Podłączenie serwera wirtualizacji \*\*Proxmox VE\*\* do przygotowanego portu Trunk `ether2` (VLAN 10, 20, 40).

\- \[ ] Wdrożenie kontenera \*\*Pi-hole + Unbound (DNSSEC)\*\* z listami IOC w `VLAN 20` oraz reguł \*\*DST-NAT (DNS Anti-Bypass)\*\* na MikroTiku.

\- \[ ] Konfiguracja eksportu logów \*\*Syslog\*\* (`FW-INPUT-DROP:` / `FW-FWD-DROP:`) z MikroTika do systemu \*\*Wazuh SIEM\*\* oraz tworzenie własnych reguł detekcji.

\- \[ ] Zestawienie bezpiecznego dostępu zdalnego przez \*\*Tailscale / WireGuard\*\* (obejście Double NAT bez otwierania portów na zewnątrz).

