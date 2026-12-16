[Polski](README.md) | **English**

# Homelab – Network Segmentation, WISP \& Default Deny Firewall (MikroTik RouterOS v7)

Technical documentation for **Stage 1** of building a home networking and cybersecurity lab (Homelab). This stage focuses on designing and implementing an isolated lab network based on a **Zero Trust / Default Deny** model, ready for expansion with virtualization (Proxmox VE), a DNS Sinkhole, and centralized log monitoring (SIEM).

## Goals \& Architecture

* **Cable-free WAN uplink (WISP mode):** The router receives internet wirelessly over 5 GHz (Wi-Fi 6 / `station`), creating an independent wired and wireless LAN infrastructure without modifying the household ISP router.
* **Layer 2 \& Layer 3 segmentation (802.1Q):** Network split into 4 isolated VLAN zones using `Bridge VLAN Filtering`, paired with a dedicated Layer 3 rescue port outside the bridge (*Off-Bridge Management*).
* **Lateral movement protection:** **Default Deny** firewall policy on both `input` and `forward` chains, isolation of untrusted zones from the ISP LAN (`RFC1918` address list), and dropped packet logging ready for future SIEM ingestion.
* **Device hardening:** Reduced attack surface by disabling insecure/unused management services, restricting administrative access to the `MGMT` interface list, and globally disabling unused IPv6.

## Repository Structure

```text
.
├── README.md                              # Polish documentation
├── README.en.md                           # English documentation
├── .gitignore
├── configs/
│   └── mikrotik-homelab-github.rsc        # Sanitized RouterOS configuration export
└── docs/
    ├── network-topology.png               # Network topology diagram (draw.io)
    ├── fw-drop-vlan20.png                 # Firewall drop logs (VLAN 20 \& WAN)
    └── fw-drop-vlan40.png                 # Firewall drop logs (VLAN 40 Attack Lab)
```

## Hardware \& Environment

|Component|Details|
|-|-|
|**Router / Firewall**|MikroTik hAP ax² (`C52iG-5HaxD2HaxD-TC`)|
|**Operating System**|RouterOS `7.25.3`|
|**Hostname**|`MT-Homelab-GW`|
|**WAN Uplink**|WISP – `wifi1` (5 GHz, 802.11ax, `station` + NAT Masquerade)|
|**Cabling**|Cat 6 UTP copper (CU) patch cords, color-coded by port role|

## Network Topology

!\[Homelab Network Topology](docs/network-topology.png)

## Addressing Plan \& Port Assignment

The `10.10.X.0/24` addressing scheme avoids conflicts with the upstream ISP subnet (`192.168.x.x`). In each VLAN, `.2–.49` is reserved for static infrastructure IPs, while DHCP pools cover `.50–.200`.

|Interface / Port|Zone / VLAN|Subnet (Gateway)|L2 Mode (802.1Q)|Purpose|
|-|-|-|-|-|
|**`wifi1` (5 GHz)**|**WAN (WISP)**|ISP DHCP (`dhcp-wan`)|Off-bridge (L3)|Wireless WAN uplink from ISP router (Double NAT)|
|**`ether1`**|**VLAN 10 – Trusted**|`10.10.10.0/24` (`.1`)|Access (PVID 10, untagged)|Admin workstation / PC|
|**`ether2`**|**802.1Q Trunk**|VLAN `10`, `20`, `40`|Trunk (`admit-only-vlan-tagged`)|Future virtualization host (Proxmox VE)|
|**`ether3`**|**VLAN 40 – Attack Lab**|`10.10.40.0/24` (`.1`)|Access (PVID 40, untagged)|Isolated sandbox (Kali Linux, vulnerable VMs)|
|**`ether4`**|**VLAN 20 – Servers**|`10.10.20.0/24` (`.1`)|Access (PVID 20, untagged)|Server zone / service testing \& management|
|**`wifi2` (2.4 GHz)**|**VLAN 30 – IoT**|`10.10.30.0/24` (`.1`)|Access (PVID 30, untagged)|Isolated Wi-Fi (`Homelab-IoT`, WPA2-PSK, WPS disabled)|
|**`ether5`**|**Rescue (Off-Bridge)**|`192.168.99.0/24` (`.1`)|Off-bridge (L3)|Dedicated recovery/management port (`.10–.20`)|

## Firewall Policy (Default Deny)

All filter rules follow an explicit allowlist model with a catch-all drop and logging rule at the end of both chains:

* **Router protection (`input`):**

  * Full management access allowed only from the `MGMT` list (`ether5` and `vlan10-trusted`).
  * DNS queries (`UDP/TCP 53`) permitted from the `VLAN` list; internal ICMP permitted from `!WAN`.
  * All remaining traffic is dropped and logged with the `FW-INPUT-DROP:` prefix.
* **Inter-VLAN segmentation (`forward`):**

  * Software `FastTrack` enabled for `established,related` connections.
  * `VLAN 10 (Trusted)` → allowed to Internet, `VLAN 20 (Servers)`, and `VLAN 40 (Attack Lab)`.
  * `VLAN 20 (Servers)`, `VLAN 30 (IoT)`, and `VLAN 40 (Attack Lab)` → outbound access restricted to public internet only (`out-interface-list=WAN`, `dst-address-list=!RFC1918`), blocking access to both other VLANs and the upstream ISP LAN.
  * `VLAN 40` has a separate internet outbound rule so internet access can be toggled off quickly during malware analysis.
  * All remaining traffic is dropped and logged with the `FW-FWD-DROP:` prefix.

### Communication Matrix

|Source / Destination|Router (`MGMT`)|Internet (Public)|ISP LAN (`RFC1918`)|VLAN 10|VLAN 20|VLAN 30|VLAN 40|
|-|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
|**VLAN 10 (Trusted)**|Allow|Allow|Allow|—|Allow|Drop|Allow|
|**VLAN 20 (Servers)**|DNS only|Allow|**Drop**|**Drop**|—|**Drop**|**Drop**|
|**VLAN 30 (IoT)**|DNS only|Allow|**Drop**|**Drop**|**Drop**|—|**Drop**|
|**VLAN 40 (Attack Lab)**|DNS only|Allow *(toggle)*|**Drop**|**Drop**|**Drop**|**Drop**|—|
|**ether5 (Rescue)**|Allow|Allow|Allow|**Drop**|**Drop**|**Drop**|**Drop**|

## Device Hardening

* **User accounts:** Created a dedicated administrator account with a strong password and disabled the default `admin` account *(by design, RouterOS omits `/user` entries from `.rsc` exports)*.
* **Management services:** Disabled `telnet`, `ftp`, `www`, `api`, and `api-ssl`. Restricted `winbox` and `ssh` via `available-from` to `192.168.99.0/24` and `10.10.10.0/24` only.
* **Layer 2 \& discovery:** Restricted `MAC-Server`, `MAC-WinBox`, and `Neighbor Discovery (MNDP/LLDP)` exclusively to the `MGMT` interface list.
* **Unused protocols \& services:** Disabled IPv6 globally (`disable-ipv6=yes`) to prevent bypassing IPv4 segmentation rules, and disabled automatic SMB/media sharing (`/disk settings`).
* **Time synchronization:** Enabled NTP client (`pl.pool.ntp.org`, timezone `Europe/Warsaw`) for accurate log correlation.

## Verification \& Isolation Tests

Each physical port and wireless interface was tested for DHCP lease assignment, internet connectivity (`1.1.1.1`), inter-VLAN / ISP LAN isolation, and blocked WinBox access (`TCP/8291`) from non-management zones:

|Tested Port / Zone|Assigned IP|Internet Access|Ping to `VLAN 10` / ISP LAN|Port `TCP/8291` (WinBox)|Result|
|-|-|:-:|:-:|:-:|:-:|
|`ether1` (VLAN 10)|`10.10.10.x`|OK|OK|`TcpTestSucceeded: True`|PASS|
|`ether4` (VLAN 20)|`10.10.20.x`|OK|Timeout (`FW-FWD-DROP`)|`TcpTestSucceeded: False`|PASS|
|`wifi2` (VLAN 30)|`10.10.30.x`|OK|Timeout (`FW-FWD-DROP`)|`TcpTestSucceeded: False`|PASS|
|`ether3` (VLAN 40)|`10.10.40.x`|OK|Timeout (`FW-FWD-DROP`)|`TcpTestSucceeded: False`|PASS|
|`ether2` (802.1Q Trunk)|None (untagged host)|None|None|None|PASS|

### Firewall Log Evidence

**Blocked traffic from the server zone (`vlan20-servers`) and unauthorized inbound WAN traffic (`wifi1`):**

!\[Firewall drop logs for VLAN 20 and WAN](docs/fw-drop-vlan20.png)

**Blocked traffic from the isolated sandbox (`vlan40-lab`):**

!\[Firewall drop logs for VLAN 40 Attack Lab](docs/fw-drop-vlan40.png)

## Configuration

Sanitized RouterOS export (`software id`, `serial number`, `admin-mac`, and ISP Wi-Fi SSID redacted):

* [`configs/mikrotik-homelab-github.rsc`](configs/mikrotik-homelab-github.rsc)

> \*\*Import notice:\*\* This `.rsc` file is provided as a reference configuration and should not be imported directly without adjustment. Before applying, populate real credentials under `/interface wifi` (`ssid`, `passphrase`), create a custom admin account before disabling `admin`, and apply sections in safe order (set up the `ether5` rescue port first, then enable `vlan-filtering=yes` and firewall rules).

## Lessons Learned

* **Default IPv6 firewall exposure (`defconf`):** Auditing the exported `.rsc` revealed that default `/ipv6 firewall filter` rules allowed traffic from the `LAN` interface list, which included isolated VLANs 20, 30, and 40. Since the network currently runs IPv4 only, IPv6 was disabled globally (`disable-ipv6=yes`) to eliminate potential segmentation bypass.
* **FastTrack `hw-offload` limitation:** Adding `hw-offload=yes` to the IPv4 FastTrack rule failed on RouterOS 7.25.3 because the hAP ax² does not include L3 Hardware Offloading (available on select CRS/CCR models). FastTrack was deployed in software mode instead.
* **ISP LAN isolation under Double NAT (WISP):** Standard inter-VLAN drop rules alone do not block untrusted zones from reaching the upstream ISP router's private subnet over `wifi1`. Adding an `RFC1918` address list and filtering outbound WAN rules with `dst-address-list=!RFC1918` closed this gap.
* **Off-bridge rescue port (`ether5`):** Separating an L3 management port from the bridge before enabling `vlan-filtering=yes` allowed safe L2 and firewall testing without lockout risk (when unplugged, RouterOS normally flags its DHCP server with `I – Interface not running`).

## Roadmap – Stage 2

* \[ ] Connect a **Proxmox VE** virtualization host to the prepared `ether2` 802.1Q trunk port (VLANs 10, 20, 40).
* \[ ] Deploy **Pi-hole + Unbound (DNSSEC)** with threat intelligence (IOC) blocklists in `VLAN 20`, enforced by **DST-NAT (DNS Anti-Bypass)** rules on MikroTik.
* \[ ] Forward MikroTik firewall **Syslog** events (`FW-INPUT-DROP:` / `FW-FWD-DROP:`) to **Wazuh SIEM** and build custom detection rules.
* \[ ] Set up remote access via **Tailscale / WireGuard** without exposing ports through Double NAT.

