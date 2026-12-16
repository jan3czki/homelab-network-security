# 2026-12-16 18:38:37 by RouterOS 7.25.3
# software id = REDACTED
#
# model = C52iG-5HaxD2HaxD
# serial number = REDACTED
/interface list
add comment=defconf name=WAN
add comment=defconf name=LAN
add name=MGMT
add name=VLAN
/ip neighbor discovery-settings
set discover-interface-list=MGMT
/ipv6 settings
set disable-ipv6=yes
/ip dhcp-server network
add address=10.10.10.0/24 dns-server=10.10.10.1 gateway=10.10.10.1
add address=10.10.20.0/24 dns-server=10.10.20.1 gateway=10.10.20.1
add address=10.10.30.0/24 dns-server=10.10.30.1 gateway=10.10.30.1
add address=10.10.40.0/24 dns-server=10.10.40.1 gateway=10.10.40.1
add address=192.168.99.0/24 dns-server=1.1.1.1 gateway=192.168.99.1
/ip dns static
add address=10.10.10.1 comment=defconf name=router.lan type=A
/ip firewall address-list
add address=10.0.0.0/8 comment="Private Class A" list=RFC1918
add address=172.16.0.0/12 comment="Private Class B" list=RFC1918
add address=192.168.0.0/16 comment="Private Class C (siec operatora)" list=\
    RFC1918
/ip pool
add name=pool-rescue ranges=192.168.99.10-192.168.99.20
add name=pool-v10 ranges=10.10.10.50-10.10.10.200
add name=pool-v20 ranges=10.10.20.50-10.10.20.200
add name=pool-v30 ranges=10.10.30.50-10.10.30.200
add name=pool-v40 ranges=10.10.40.50-10.10.40.200
/ip service
set ftp disabled=yes
set ssh available-from=192.168.99.0/24,10.10.10.0/24
set telnet disabled=yes
set www disabled=yes
set winbox available-from=192.168.99.0/24,10.10.10.0/24
set api disabled=yes
set api-ssl disabled=yes
/ipv6 firewall address-list
add address=::/128 comment="defconf: unspecified address" list=bad_ipv6
add address=::1/128 comment="defconf: lo" list=bad_ipv6
add address=fec0::/10 comment="defconf: site-local" list=bad_ipv6
add address=::ffff:0.0.0.0/96 comment="defconf: ipv4-mapped" list=bad_ipv6
add address=::/96 comment="defconf: ipv4 compat" list=bad_ipv6
add address=100::/64 comment="defconf: discard only " list=bad_ipv6
add address=2001:db8::/32 comment="defconf: documentation" list=bad_ipv6
add address=2001:10::/28 comment="defconf: ORCHID" list=bad_ipv6
add address=3ffe::/16 comment="defconf: 6bone" list=bad_ipv6
/interface bridge
add admin-mac=REDACTED auto-mac=no comment=defconf name=bridge \
    vlan-filtering=yes
/interface wifi
set [ find default-name=wifi1 ] channel.band=5ghz-ax .skip-dfs-channels=\
    10min-cac .width=20/40/80mhz configuration.country=Poland .mode=station \
    .ssid=ISP_WIFI_5GHZ disabled=no security.authentication-types=\
    wpa2-psk,wpa3-psk .ft=yes .ft-over-ds=yes
set [ find default-name=wifi2 ] channel.band=2ghz-ax .skip-dfs-channels=\
    10min-cac .width=20/40mhz configuration.country=Poland .mode=ap .ssid=\
    Homelab-IoT disabled=no security.authentication-types=wpa2-psk .ft=yes \
    .ft-over-ds=yes .wps=disable
/interface vlan
add interface=bridge name=vlan10-trusted vlan-id=10
add interface=bridge name=vlan20-servers vlan-id=20
add interface=bridge name=vlan30-iot vlan-id=30
add interface=bridge name=vlan40-lab vlan-id=40
/disk settings
set auto-media-interface=bridge
/interface list member
add interface=ether5 list=LAN
add interface=ether5 list=MGMT
add interface=wifi1 list=WAN
add interface=vlan10-trusted list=VLAN
add interface=vlan20-servers list=VLAN
add interface=vlan30-iot list=VLAN
add interface=vlan40-lab list=VLAN
add interface=vlan10-trusted list=LAN
add interface=vlan20-servers list=LAN
add interface=vlan30-iot list=LAN
add interface=vlan40-lab list=LAN
add interface=vlan10-trusted list=MGMT
/ip address
add address=192.168.99.1/24 comment="Off-Bridge Rescue Port" interface=ether5 \
    network=192.168.99.0
add address=10.10.10.1/24 comment="VLAN 10 Trusted GW" interface=\
    vlan10-trusted network=10.10.10.0
add address=10.10.20.1/24 comment="VLAN 20 Servers GW" interface=\
    vlan20-servers network=10.10.20.0
add address=10.10.30.1/24 comment="VLAN 30 IoT GW" interface=vlan30-iot \
    network=10.10.30.0
add address=10.10.40.1/24 comment="VLAN 40 Attack Lab GW" interface=\
    vlan40-lab network=10.10.40.0
/ip dhcp-client
add comment="WAN DHCP Client (WISP)" interface=wifi1 name=dhcp-wan
/ip dhcp-server
# Interface not running
add address-pool=pool-rescue interface=ether5 name=dhcp-rescue
add address-pool=pool-v10 interface=vlan10-trusted name=dhcp-v10
add address-pool=pool-v20 interface=vlan20-servers name=dhcp-v20
add address-pool=pool-v30 interface=vlan30-iot name=dhcp-v30
add address-pool=pool-v40 interface=vlan40-lab name=dhcp-v40
/ip dns
set allow-remote-requests=yes servers=1.1.1.1,9.9.9.9
/ip firewall filter
add action=accept chain=input comment="Allow established/related" \
    connection-state=established,related,untracked
add action=drop chain=input comment="Drop invalid" connection-state=invalid
add action=accept chain=input comment="Allow ICMP from internal" \
    in-interface-list=!WAN protocol=icmp
add action=accept chain=input comment=\
    "Allow admin access from MGMT (ether5 + VLAN10)" in-interface-list=MGMT
add action=accept chain=input comment="Allow DNS UDP from VLANs" dst-port=53 \
    in-interface-list=VLAN protocol=udp
add action=accept chain=input comment="Allow DNS TCP from VLANs" dst-port=53 \
    in-interface-list=VLAN protocol=tcp
add action=drop chain=input comment="Default Deny Input" log=yes log-prefix=\
    FW-INPUT-DROP:
add action=fasttrack-connection chain=forward comment=FastTrack \
    connection-state=established,related
add action=accept chain=forward comment="Allow established/related" \
    connection-state=established,related,untracked
add action=drop chain=forward comment="Drop invalid" connection-state=invalid
add action=accept chain=forward comment="VLAN10 Trusted -> Internet" \
    in-interface=vlan10-trusted out-interface-list=WAN
add action=accept chain=forward comment="VLAN20 Servers -> Internet only" \
    dst-address-list=!RFC1918 in-interface=vlan20-servers out-interface-list=\
    WAN
add action=accept chain=forward comment="VLAN30 IoT -> Internet only" \
    dst-address-list=!RFC1918 in-interface=vlan30-iot out-interface-list=WAN
add action=accept chain=forward comment=\
    "VLAN40 Lab -> Internet only (wylacz przy testach malware)" \
    dst-address-list=!RFC1918 in-interface=vlan40-lab out-interface-list=WAN
add action=accept chain=forward comment="Rescue Port -> Internet" \
    in-interface=ether5 out-interface-list=WAN
add action=accept chain=forward comment="Trusted -> Servers (Proxmox/uslugi)" \
    in-interface=vlan10-trusted out-interface=vlan20-servers
add action=accept chain=forward comment="Trusted -> Attack Lab (dostep z PC)" \
    in-interface=vlan10-trusted out-interface=vlan40-lab
add action=drop chain=forward comment="Default Deny Inter-VLAN & WAN" log=yes \
    log-prefix=FW-FWD-DROP:
/ip firewall nat
add action=masquerade chain=srcnat comment="defconf: masquerade" \
    ipsec-policy=out,none out-interface-list=WAN
/ipv6 firewall filter
add action=accept chain=input comment=\
    "defconf: accept established,related,untracked" connection-state=\
    established,related,untracked
add action=drop chain=input comment="defconf: drop invalid" connection-state=\
    invalid
add action=accept chain=input comment="defconf: accept ICMPv6" protocol=\
    icmpv6
add action=accept chain=input comment="defconf: accept UDP traceroute" \
    dst-port=33434-33534 protocol=udp
add action=accept chain=input comment=\
    "defconf: accept DHCPv6-Client prefix delegation." dst-port=546 protocol=\
    udp src-address=fe80::/10
add action=accept chain=input comment="defconf: accept IKE" dst-port=500,4500 \
    protocol=udp
add action=accept chain=input comment="defconf: accept ipsec AH" protocol=\
    ipsec-ah
add action=accept chain=input comment="defconf: accept ipsec ESP" protocol=\
    ipsec-esp
add action=accept chain=input comment=\
    "defconf: accept all that matches ipsec policy" ipsec-policy=in,ipsec
add action=drop chain=input comment=\
    "defconf: drop everything else not coming from LAN" in-interface-list=\
    !LAN
add action=fasttrack-connection chain=forward comment="defconf: fasttrack6" \
    connection-state=established,related
add action=accept chain=forward comment=\
    "defconf: accept established,related,untracked" connection-state=\
    established,related,untracked
add action=drop chain=forward comment="defconf: drop invalid" \
    connection-state=invalid
add action=drop chain=forward comment=\
    "defconf: drop packets with bad src ipv6" src-address-list=bad_ipv6
add action=drop chain=forward comment=\
    "defconf: drop packets with bad dst ipv6" dst-address-list=bad_ipv6
add action=drop chain=forward comment="defconf: rfc4890 drop hop-limit=1" \
    hop-limit=equal:1 protocol=icmpv6
add action=accept chain=forward comment="defconf: accept ICMPv6" protocol=\
    icmpv6
add action=accept chain=forward comment="defconf: accept HIP" protocol=139
add action=accept chain=forward comment="defconf: accept IKE" dst-port=\
    500,4500 protocol=udp
add action=accept chain=forward comment="defconf: accept ipsec AH" protocol=\
    ipsec-ah
add action=accept chain=forward comment="defconf: accept ipsec ESP" protocol=\
    ipsec-esp
add action=accept chain=forward comment=\
    "defconf: accept all that matches ipsec policy" ipsec-policy=in,ipsec
add action=drop chain=forward comment=\
    "defconf: drop everything else not coming from LAN" in-interface-list=\
    !LAN
/system clock
set time-zone-name=Europe/Warsaw
/system identity
set name=MT-Homelab-GW
/system ntp client
set enabled=yes
/system ntp client servers
add address=pl.pool.ntp.org
/tool mac-server
set allowed-interface-list=MGMT
/tool mac-server mac-winbox
set allowed-interface-list=MGMT
/interface bridge port
add bridge=bridge comment=defconf frame-types=admit-only-vlan-tagged \
    interface=ether2
add bridge=bridge comment=defconf frame-types=\
    admit-only-untagged-and-priority-tagged interface=ether3 pvid=40
add bridge=bridge comment=defconf frame-types=\
    admit-only-untagged-and-priority-tagged interface=ether4 pvid=20
add bridge=bridge comment=defconf frame-types=\
    admit-only-untagged-and-priority-tagged interface=wifi2 pvid=30
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether1 pvid=10
/interface bridge vlan
add bridge=bridge comment="VLAN 10 Trusted" tagged=bridge,ether2 untagged=\
    ether1 vlan-ids=10
add bridge=bridge comment="VLAN 20 Servers" tagged=bridge,ether2 untagged=\
    ether4 vlan-ids=20
add bridge=bridge comment="VLAN 30 IoT" tagged=bridge untagged=wifi2 \
    vlan-ids=30
add bridge=bridge comment="VLAN 40 Attack Lab" tagged=bridge,ether2 untagged=\
    ether3 vlan-ids=40
