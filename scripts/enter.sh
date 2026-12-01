#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "[ERRO] Execute com sudo: sudo ./scripts/enter.sh <host|node2|target>"
  exit 1
fi

NS="${1:-}"
case "${NS}" in
  host)
    COLOR="32" # Verde
    IP_LABEL="192.168.100.122"
    ;;
  node2)
    COLOR="33" # Amarelo
    IP_LABEL="192.168.100.123"
    ;;
  target)
    COLOR="31" # Vermelho
    IP_LABEL="192.168.100.124"
    ;;
  *)
    echo "Uso: sudo ./scripts/enter.sh <host|node2|target>"
    exit 1
    ;;
esac

if ! ip netns list | grep -qE "^${NS}\b"; then
  echo "[ERRO] Namespace '${NS}' não existe. Execute primeiro: sudo ./scripts/lab-up.sh"
  exit 1
fi

echo "==> Entrando no namespace '${NS}' (${IP_LABEL}). Digite 'exit' para sair."
exec ip netns exec "${NS}" bash --rcfile <(cat <<EOF
[ -f ~/.bashrc ] && source ~/.bashrc
export PS1="\[\e[1;${COLOR}m\][${NS} ${IP_LABEL}]\[\e[0m\] \w# "
EOF
)
