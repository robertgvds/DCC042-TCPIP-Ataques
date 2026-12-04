#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "[ERRO] Execute este script com sudo: sudo ./scripts/setup-target-telnet.sh [didatico|protegido|status]"
  exit 1
fi

MODE="${1:-didatico}"
PID_FILE="/run/dcc042-target-inetd.pid"

if ! ip netns list | grep -qE '^target\b'; then
  echo "[ERRO] Namespace 'target' não existe. Execute primeiro: sudo ./scripts/lab-up.sh"
  exit 1
fi

start_telnet() {
  if [[ -f "${PID_FILE}" ]] && kill -0 "$(cat "${PID_FILE}")" 2>/dev/null; then
    echo "==> Serviço Telnet (inetd) já está em execução no namespace target (PID $(cat "${PID_FILE}"))."
    return
  fi

  local inetd_bin
  inetd_bin="$(command -v inetd || echo /usr/sbin/inetd)"
  if [[ ! -x "${inetd_bin}" ]]; then
    echo "[ERRO] Binário inetd não encontrado. Execute: sudo ./scripts/install-deps.sh"
    exit 1
  fi

  # Garante que a linha do telnet está ativa em /etc/inetd.conf
  if [[ -f /etc/inetd.conf ]] && ! grep -qE '^telnet\s' /etc/inetd.conf; then
    echo "telnet stream tcp nowait telnetd /usr/sbin/tcpd /usr/sbin/in.telnetd" >> /etc/inetd.conf
  fi

  echo "==> Iniciando openbsd-inetd (Telnet porta 23) isoladamente no namespace target..."
  ip netns exec target "${inetd_bin}" -d >/tmp/dcc042-target-inetd.log 2>&1 &
  echo $! > "${PID_FILE}"
  sleep 1
}

case "${MODE}" in
  didatico)
    start_telnet
    echo "==> Aplicando parâmetros didáticos dos slides no namespace target:"
    ip netns exec target sysctl -w net.ipv4.tcp_syncookies=0
    ip netns exec target sysctl -w net.ipv4.tcp_max_syn_backlog=256
    ip netns exec target sysctl -q -w net.ipv4.conf.all.rp_filter=0
    ip netns exec target sysctl -q -w net.ipv4.conf.eth0.rp_filter=0
    ;;
  protegido)
    start_telnet
    echo "==> Restaurando proteção padrão do Ubuntu (tcp_syncookies=1) no namespace target:"
    ip netns exec target sysctl -w net.ipv4.tcp_syncookies=1
    ip netns exec target sysctl -w net.ipv4.tcp_max_syn_backlog=1024
    ;;
  status)
    ;;
  *)
    echo "Uso: sudo ./scripts/setup-target-telnet.sh [didatico|protegido|status]"
    exit 1
    ;;
esac

echo ""
echo "==> Parâmetros TCP atuais no namespace target:"
ip netns exec target sysctl net.ipv4.tcp_syncookies net.ipv4.tcp_max_syn_backlog
echo ""
echo "==> Conexões e portas em escuta (netstat -na):"
ip netns exec target netstat -na
