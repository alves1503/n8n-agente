#!/bin/sh
# Cria o .env com senhas aleatórias, se ainda não existir, e sobe tudo.
set -eu
cd "$(dirname "$0")"
docker info >/dev/null 2>&1 || { echo "ERRO: o Docker não está rodando. Abra o Docker e tente de novo." >&2; exit 1; }

if [ ! -f .env ]; then
  umask 077
  {
    echo "# Senhas reais. Não compartilhe nem envie ao GitHub."
    echo
    sed -n '/^# n8n$/,$p' .env.example | while IFS= read -r linha || [ -n "$linha" ]; do
      case "$linha" in
        *=gerar) printf '%s=%s\n' "${linha%%=*}" "$(od -An -tx1 -N20 /dev/urandom | tr -d ' \n')" ;;
        *) printf '%s\n' "$linha" ;;
      esac
    done
  } > .env.tmp
  mv .env.tmp .env
  echo ".env criado com senhas aleatórias."
fi

docker compose up -d
docker compose logs --no-log-prefix --tail 8 n8n-init
echo "Usuários e senhas do chat e do envio de documentos: arquivo .env"
