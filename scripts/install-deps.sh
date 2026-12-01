#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "[ERRO] Execute este script com sudo: sudo ./scripts/install-deps.sh"
  exit 1
fi

echo "==> Atualizando lista de pacotes apt..."
apt-get update -y

echo "==> Instalando ferramentas de rede e serviços do laboratório..."
DEBIAN_FRONTEND=noninteractive apt-get install -y \
  iproute2 \
  net-tools \
  iputils-ping \
  tcpdump \
  netwox \
  inetutils-telnet \
  openbsd-inetd \
  telnetd

echo "==> Garantindo que openbsd-inetd não fique ativo no host fora do laboratório..."
systemctl disable --now inetd.service 2>/dev/null || true
service openbsd-inetd stop 2>/dev/null || true

echo "==> Verificando ferramentas instaladas:"
for bin in ip arp netstat ping tcpdump netwox telnet inetd; do
  if command -v "${bin}" >/dev/null 2>&1; then
    printf "  [OK] %-10s -> %s\n" "${bin}" "$(command -v "${bin}")"
  else
    printf "  [!]  %-10s -> não encontrado no PATH padrão\n" "${bin}"
  fi
done

echo ""
echo "Dependências instaladas com sucesso!"
echo "Próximo passo: sudo ./scripts/lab-up.sh"
