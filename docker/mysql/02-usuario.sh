#!/bin/bash
# Roda uma única vez, quando o volume do MySQL ainda está vazio.
# Cria o usuário do n8n só com leitura e escrita de dados: ele não altera nem apaga tabelas.
for valor in "$MYSQL_APP_USER" "$MYSQL_APP_PASSWORD"; do
  case "$valor" in
    ''|*[!A-Za-z0-9_-]*) echo "ERRO: MYSQL_USER e MYSQL_PASSWORD aceitam só letras, números, _ e -" >&2; exit 1 ;;
  esac
done

MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mysql -uroot <<SQL
CREATE USER IF NOT EXISTS '$MYSQL_APP_USER'@'%' IDENTIFIED BY '$MYSQL_APP_PASSWORD';
GRANT SELECT, INSERT, UPDATE, DELETE ON \`$MYSQL_DATABASE\`.* TO '$MYSQL_APP_USER'@'%';
FLUSH PRIVILEGES;
SQL
