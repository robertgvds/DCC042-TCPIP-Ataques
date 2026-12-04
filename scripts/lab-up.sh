#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "[ERRO] Execute este script com sudo: sudo ./scripts/lab-up.sh"
  exit 1
fi

BRIDGE="br-dcc042"
GW_IP="192.168.100.1"
SUBNET_MASK="24"

# Limpa qualquer instância anterior para garantir estado previsível
if ip link show "${BRIDGE}" >/dev/null 2>&1 || ip netns list | grep -qE '^(host|node2|target)\b'; then
  echo "==> Limpando laboratório anterior..."
  "$(dirname "$0")/lab-down.sh" >/dev/null 2>&1 || true
fi

echo "==> Criando bridge virtual isolada (${BRIDGE} - ${GW_IP}/${SUBNET_MASK})..."
ip link add name "${BRIDGE}" type bridge
ip link set "${BRIDGE}" type bridge stp_state 0
ip addr add "${GW_IP}/${SUBNET_MASK}" dev "${BRIDGE}"
ip link set "${BRIDGE}" up

# Permite encaminhamento L2 puro dentro da bridge isolada quando
# net.bridge.bridge-nf-call-iptables=1 (ex.: Docker presente no WSL2)
if [[ -f /proc/sys/net/bridge/bridge-nf-call-iptables ]]; then
  if [[ ! -f /run/dcc042-bridge-nf.prev ]]; then
    cat /proc/sys/net/bridge/bridge-nf-call-iptables > /run/dcc042-bridge-nf.prev
  fi
  sysctl -q -w net.bridge.bridge-nf-call-iptables=0 || true
fi

if command -v iptables >/dev/null 2>&1; then
  iptables -C FORWARD -i "${BRIDGE}" -o "${BRIDGE}" -j ACCEPT 2>/dev/null || \
    iptables -I FORWARD 1 -i "${BRIDGE}" -o "${BRIDGE}" -j ACCEPT
fi

create_node() {
  local ns="$1"
  local ip_addr="$2"
  local mac_addr="$3"
  local veth_host="veth-${ns}"
  local veth_ns="eth0"

  echo "==> Criando nó '${ns}' (IP: ${ip_addr}, MAC: ${mac_addr})..."
  ip netns add "${ns}"
  ip link add "${veth_host}" type veth peer name "${veth_ns}" netns "${ns}"

  ip link set "${veth_host}" master "${BRIDGE}"
  ip link set "${veth_host}" up

  ip netns exec "${ns}" ip link set lo up
  ip netns exec "${ns}" ip link set "${veth_ns}" address "${mac_addr}"
  ip netns exec "${ns}" ip addr add "${ip_addr}/${SUBNET_MASK}" dev "${veth_ns}"
  ip netns exec "${ns}" ip link set "${veth_ns}" up
  ip netns exec "${ns}" ip route add default via "${GW_IP}"
}

create_node "host"   "192.168.100.122" "02:42:ac:10:00:22"
create_node "node2"  "192.168.100.123" "02:42:ac:10:00:23"
create_node "target" "192.168.100.124" "02:42:ac:10:00:24"

echo ""
echo "============================================================"
echo " Laboratório DCC042 (WSL2 Ubuntu / ip netns) pronto!"
echo "============================================================"
echo " Bridge / Gateway : ${BRIDGE} -> ${GW_IP}/${SUBNET_MASK}"
echo " Machine 1 (host) : 192.168.100.122  MAC: 02:42:ac:10:00:22"
echo " Machine 2 (node2): 192.168.100.123  MAC: 02:42:ac:10:00:23"
echo " Machine 3 (target): 192.168.100.124 MAC: 02:42:ac:10:00:24"
echo "============================================================"
echo ""
echo "Use em terminais separados:"
echo "  sudo ./scripts/enter.sh host"
echo "  sudo ./scripts/enter.sh node2"
echo "  sudo ./scripts/enter.sh target"
