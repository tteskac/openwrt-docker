#!/bin/bash
set -ex

# Name of the veth that connects to the OpenWRT container
VETH="veth-openwrt0"

# Desired static IP for the Pi host on LAN
#HOST_LAN_IP="172.31.1.5/24"

# Wait for veth-openwrt0
for i in {1..20}; do
    if ip link show $VETH >/dev/null 2>&1; then
        break
    fi
    echo "Waiting for $VETH..."
    sleep 1
done

# Wait long enough for OpenWrt to initialize
sleep 30

# Create bridge with fixed MAC, if it doesn't exist
if ! ip link show br-lan &>/dev/null; then
    ip link add name br-lan address 02:13:37:be:ef:42 type bridge
fi

# Ensure bridge is up
ip link set dev br-lan up

# Add OpenWRT veth to bridge
ip link set dev "$VETH" master br-lan
ip link set dev "$VETH" up

# Flush existing IPs
ip addr flush dev br-lan
ip addr flush dev "$VETH"
ip addr flush dev eth0

# Get host IP via DHCP
dhclient -v br-lan
# Or, assign static IP
#ip addr add "$HOST_LAN_IP" dev br-lan

# Add eth0 to bridge, but only once DHCP assigned IP to br-lan.
# Note: You may need to configure NetworkManager to ignore eth0
# /etc/NetworkManager/conf.d/unmanaged.conf
ip link set dev eth0 master br-lan
ip link set dev eth0 up

# Host traffic should also go through OpenWrt (br-lan).
#ip route add default via 172.31.1.1 dev br-lan || true

echo "Bridge br-lan setup completed."
exit 0
