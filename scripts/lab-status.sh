#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "[ERRO] Execute este script com sudo: sudo ./scripts/lab-status.sh"
  exit 1
fi

BRIDGE="br-dcc042"

echo "============================================================"
echo " Status do Laboratório DCC042"
echo "============================================================"

if ip link show "${BRIDGE}" >/dev/null 2>&1; then
  echo "[Bridge ${BRIDGE}] ATIVA"
  ip -br addr show "${BRIDGE}"
else
  echo "[Bridge ${BRIDGE}] INATIVA (rode: sudo ./scripts/lab-up.sh)"
  exit 0
fi

for ns in host node2 target; do
  echo ""
  echo "--- Namespace: ${ns} ---"
  if ! ip netns list | grep -qE "^${ns}\b"; then
    echo "  (não encontrado)"
    continue
  fi
  ip netns exec "${ns}" ip -br link show eth0
  ip netns exec "${ns}" ip -br addr show eth0
  echo "  Tabela ARP:"
  ip netns exec "${ns}" arp -n | sed 's/^/    /'
done

echo ""
echo "--- Configurações TCP e portas em escuta no target ---"
ip netns exec target sysctl net.ipv4.tcp_syncookies net.ipv4.tcp_max_syn_backlog 2>/dev/null || true
echo "  Portas TCP/UDP (netstat -na):"
ip netns exec target netstat -na | sed 's/^/    /'
