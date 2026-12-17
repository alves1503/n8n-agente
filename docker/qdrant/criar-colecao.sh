#!/bin/sh
# Cria a coleção vetorial, se ainda não existir. Pode rodar de novo sem perder dados.
set -eu
URL="http://qdrant:6333/collections/$QDRANT_COLLECTION"
pedir() { curl -sS -H "api-key: $QDRANT_API_KEY" -H 'Content-Type: application/json' "$@"; }

i=0
until curl -sf http://qdrant:6333/healthz >/dev/null 2>&1; do
  i=$((i + 1)); [ "$i" -ge 60 ] && { echo "Qdrant não respondeu"; exit 1; }
  sleep 1
done

situacao=$(pedir -o /dev/null -w '%{http_code}' "$URL")
case "$situacao" in
  200) echo "Coleção $QDRANT_COLLECTION já existe" ;;
  # 1536 é o tamanho dos vetores do text-embedding-3-small
  404) pedir --fail-with-body -X PUT "$URL" -d '{"vectors":{"size":1536,"distance":"Cosine"},"on_disk_payload":true}'; echo ;;
  *) echo "Resposta inesperada do Qdrant: $situacao"; exit 1 ;;
esac

for campo in titulo hash categoria; do
  pedir --fail-with-body -o /dev/null -X PUT "$URL/index?wait=true" -d "{\"field_name\":\"metadata.$campo\",\"field_schema\":\"keyword\"}"
done
echo "Coleção pronta"
