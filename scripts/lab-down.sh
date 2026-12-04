#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "[ERRO] Execute este script com sudo: sudo ./scripts/lab-down.sh"
  exit 1
fi

BRIDGE="br-dcc042"
PID_FILE="/run/dcc042-target-inetd.pid"

if [[ -f "${PID_FILE}" ]]; then
  INETD_PID="$(cat "${PID_FILE}")"
  if kill -0 "${INETD_PID}" 2>/dev/null; then
    echo "==> Encerrando serviço inetd do namespace target (PID ${INETD_PID})..."
    kill "${INETD_PID}" 2>/dev/null || true
  fi
  rm -f "${PID_FILE}"
fi

for ns in host node2 target; do
  if ip netns list | grep -qE "^${ns}\b"; then
    echo "==> Removendo namespace '${ns}'..."
    ip netns pids "${ns}" 2>/dev/null | xargs -r kill -9 2>/dev/null || true
    ip netns delete "${ns}"
  fi
  ip link delete "veth-${ns}" 2>/dev/null || true
done

if command -v iptables >/dev/null 2>&1; then
  iptables -D FORWARD -i "${BRIDGE}" -o "${BRIDGE}" -j ACCEPT 2>/dev/null || true
fi

if [[ -f /run/dcc042-bridge-nf.prev ]] && [[ -f /proc/sys/net/bridge/bridge-nf-call-iptables ]]; then
  PREV_VAL="$(cat /run/dcc042-bridge-nf.prev)"
  sysctl -q -w "net.bridge.bridge-nf-call-iptables=${PREV_VAL}" || true
  rm -f /run/dcc042-bridge-nf.prev
fi

if ip link show "${BRIDGE}" >/dev/null 2>&1; then
  echo "==> Removendo bridge '${BRIDGE}'..."
  ip link set "${BRIDGE}" down || true
  ip link delete "${BRIDGE}" type bridge || true
fi

echo "==> Laboratório desmontado com sucesso."
