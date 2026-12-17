# Agente de atendimento com RAG no n8n

Agente de atendimento ao cliente no n8n, pronto para subir com um comando. O agente responde com base nos seus documentos e abre um chamado para a equipe humana quando não encontra a resposta.

- **n8n:** chat, agente e envio de documentos
- **OpenAI:** respostas (`gpt-5-mini`) e embeddings (`text-embedding-3-small`)
- **Qdrant:** base vetorial
- **MySQL:** chamados, histórico, documentos e erros
- **Redis:** memória da conversa, cache e limite de mensagens

O agente não retreina o modelo. Ele consulta seus documentos a cada pergunta, técnica conhecida como RAG.

## Como funciona

```mermaid
flowchart TD
    A[Chat com a conta do n8n] --> B[Limpa o texto e mascara dados]
    B --> C{Dentro do limite?}
    C -- não --> Z[Resposta ao cliente]
    C -- sim --> D{Está no cache?}
    D -- sim --> L[Registra no MySQL]
    D -- não --> E[Filtro de segurança]
    E -- bloqueado --> L
    E -- liberado --> F[Agente]
    F <--> G[(Qdrant: documentos)]
    F <--> H[(MySQL: chamados)]
    F <--> I[(Redis: memória)]
    F --> J[Filtro de saída]
    J --> L
    L --> Z
```

```mermaid
flowchart LR
    A[Formulário com login] --> B[Valida o arquivo] --> C{Já existe?}
    C -- não --> D[Divide em trechos] --> E[Gera embeddings] --> F[(Qdrant)]
    F --> G[Remove a versão antiga] --> H[(MySQL)]
```

O mesmo workflow também registra erros e apaga dados antigos todo dia às 3h.

## Requisitos

- [Docker](https://docs.docker.com/get-docker/) com Docker Compose
- Uma chave de API da OpenAI com créditos
- Cerca de 2 GB de memória e 5 GB de disco livres

## Instalação

**1. Suba tudo com um comando**, na pasta do projeto.

Windows (PowerShell):

```powershell
.\iniciar.cmd
```

Linux e macOS:

```bash
sh iniciar.sh
```

Na primeira vez, o comando cria o `.env` com senhas aleatórias, baixa as imagens, prepara os bancos e importa as credenciais e o workflow para o n8n. No fim, ele mostra os endereços do n8n, do chat e do envio de documentos.

**2. Crie sua conta** em <http://localhost:5678>. O n8n pode levar até um minuto para abrir.

**3. Termine no n8n:**

1. Abra o workflow **Agente de Atendimento com RAG**.
2. Crie a credencial da OpenAI e selecione-a nos nós **Modelo do Filtro**, **Modelo do Agente** e **Embeddings OpenAI**.
3. No nó **Configurações**, troque `empresa` e `dominios_permitidos`.
4. Clique em **Publish**.

Nas próximas vezes, use o mesmo comando ou `docker compose up -d`. Para ver os endereços de novo:

```bash
docker compose logs --no-log-prefix n8n-init
```

Os serviços `n8n-init` e `qdrant-init` só preparam o ambiente. É normal aparecerem como `Exited (0)`.

## Uso

### Enviar documentos

Abra o endereço do formulário e entre com `INGESTAO_USER` e `INGESTAO_PASSWORD`, do seu `.env`.

- Aceita PDF, DOCX, TXT, MD e CSV de até 15 MB.
- Para atualizar um documento, envie o novo com **o mesmo título**. A versão antiga é removida.
- PDF digitalizado como imagem não tem texto. Passe por um OCR antes.

### Conversar

Abra o endereço do chat. Ele usa a sua conta do n8n: se você já entrou no n8n nesse navegador, o chat abre direto. Para testar sem publicar, use o botão **Open chat** no editor.

**Para atender clientes sem conta no n8n**, mude *Authentication* para *None* no nó **Chat do Cliente** e publique. Assim, qualquer pessoa com o endereço conversa com o agente e gasta seus créditos da OpenAI. O limite de mensagens continua valendo.

### Ver os chamados

Os chamados ficam na tabela `chamados` do MySQL. O projeto **não envia aviso** quando um chamado é aberto. Para receber, adicione ao workflow um nó de e-mail, Slack ou similar.

```bash
docker compose exec mysql mysql -u agente_n8n -p agente_ia -e "SELECT protocolo, nome, contato, assunto, prioridade, status FROM chamados ORDER BY id DESC LIMIT 20"
```

A senha pedida é a `MYSQL_PASSWORD`.

## Configuração

### Nó Configurações

| Campo | Padrão | Para que serve |
|---|---|---|
| `empresa` | `SUA EMPRESA` | Nome que o agente usa |
| `dominios_permitidos` | `suaempresa.com.br` | Domínios aceitos nos links das respostas, separados por vírgula. Os demais são removidos |
| `max_caracteres` | 2000 | Tamanho máximo da mensagem |
| `limite_por_sessao_minuto` | 10 | Mensagens por minuto em cada conversa |
| `limite_global_minuto` | 120 | Mensagens por minuto somando todas as conversas |
| `cache_segundos` | 3600 | Tempo que uma resposta fica no cache |

### Outros ajustes

| O que mudar | Onde |
|---|---|
| Tom e regras do agente | Nó **Agente de Atendimento**, em *System Message* |
| Modelo de IA | Nós **Modelo do Agente** e **Modelo do Filtro** |
| Rigor do filtro | Nó **Filtro de Segurança** |
| Tamanho dos trechos | Nó **Dividir em Trechos** |
| Prazo para apagar dados | Nó **Apagar Dados Antigos** |
| Portas, usuários e senhas | `.env` |

Se trocar o modelo de embeddings, recrie a coleção com o novo tamanho de vetor e envie os documentos de novo.

## Segurança

**O que já vem pronto**

- O n8n, o MySQL, o Qdrant e o Redis só aceitam conexão do próprio computador, e cada instalação gera as próprias senhas.
- O usuário do n8n no MySQL lê e grava dados, mas não altera nem apaga tabelas.
- CPF, CNPJ, cartão e chaves de API são mascarados antes de ir para a OpenAI.
- O histórico é salvo também sem e-mails e telefones.
- Há filtro contra manipulação do agente. Se o filtro falhar, a mensagem é bloqueada.
- Um chamado só aparece na conversa que o abriu, ou para quem informar o protocolo e o mesmo contato.
- O conteúdo do arquivo enviado é conferido, não só a extensão.
- Conversas e erros são apagados após 90 dias. Chamados resolvidos, após 1 ano.

**O que você precisa saber**

- E-mails e telefones digitados no chat **vão para a OpenAI**, porque o agente precisa deles para abrir chamados. Eles também ficam até 24 horas na memória do Redis.
- O mascaramento usa padrões de texto e pode deixar passar formatos incomuns.
- Nenhum filtro impede todas as tentativas de manipulação. Não coloque na base nada que o cliente não possa ler.
- Quando uma execução falha, o n8n guarda os dados dela, sem máscara, conforme a retenção configurada no n8n.
- Para uso na internet, coloque o n8n atrás de HTTPS, ajuste `WEBHOOK_URL` e `N8N_EDITOR_BASE_URL` no `docker-compose.yml` e **Allowed Origins** no nó **Chat do Cliente**.
- Crie sua conta no n8n logo após instalar: a primeira pessoa a abrir a tela vira a dona.
- O chat não verifica a identidade de quem escreve. Não faça o agente mostrar dados pessoais com base só no que a pessoa diz.

**Nunca envie o `.env` ao GitHub.** Ele já está no `.gitignore`. Se uma senha vazar, troque-a: apagar o arquivo não a remove do histórico do Git.

## Manutenção

**Backup do MySQL**, com a senha `MYSQL_ROOT_PASSWORD`:

```bash
docker compose exec mysql mysqldump -u root -p --single-transaction --result-file=/tmp/backup.sql agente_ia
docker compose cp mysql:/tmp/backup.sql ./backup-agente.sql
docker compose exec mysql rm /tmp/backup.sql
```

O backup contém nomes e contatos de clientes. Guarde-o em local seguro, junto com o `.env`: sem a `N8N_ENCRYPTION_KEY`, as credenciais salvas no n8n ficam ilegíveis. Para o Qdrant, guarde os documentos originais e envie-os de novo se precisar.

**Parar sem perder dados:**

```bash
docker compose down
```

**Apagar tudo e recomeçar.** Esta ação não tem volta: remove chamados, histórico, documentos e tudo o que está neste n8n, inclusive outros workflows.

```bash
docker compose down -v
```

**Trocar senhas.** Não mude a `N8N_ENCRYPTION_KEY` depois de instalar. Redis e Qdrant: altere no `.env`, rode `docker compose up -d` e atualize a credencial no n8n. MySQL: mudar o `.env` não basta depois da primeira inicialização, então use `ALTER USER` no banco e atualize o `.env` e a credencial.

## Usar um n8n já instalado

Se você já tem o n8n fora deste projeto e quer aproveitá-lo:

1. Crie o `.env` a partir do `.env.example`, trocando cada `gerar` por uma senha.
2. Suba só os bancos: `docker compose up -d mysql redis qdrant-init`.
3. Importe `workflow/agente-atendimento.json` pela tela do n8n.
4. Crie as credenciais com os valores do `.env`, usando `127.0.0.1` como endereço, e selecione-as nos nós.
5. Nos nós **Limpar Tentativa Anterior** e **Remover Versão Antiga**, troque `qdrant` por `127.0.0.1` na URL.

Para rodar os dois n8n ao mesmo tempo, mude `N8N_PORT` no `.env` antes da primeira subida.

## Problemas comuns

| Sintoma | Solução |
|---|---|
| `port is already allocated` | Outro programa usa a porta. Troque `N8N_PORT`, `MYSQL_PORT`, `QDRANT_PORT` ou `REDIS_PORT` no `.env` e suba de novo. Se mudar a `N8N_PORT` depois da primeira subida, atualize também **Allowed Origins** no nó **Chat do Cliente** |
| `Access denied` no MySQL | O volume foi criado com outra senha. Veja [Trocar senhas](#manutenção) |
| Apaguei o workflow e quero de volta | Importe `workflow/agente-atendimento.json` pela tela do n8n e selecione as credenciais nos nós |
| Chat diz `Authorization is required!` ou `Authorization data is wrong!` | No nó **Chat do Cliente**, mude *Authentication* para *n8n User Auth*, salve e publique |
| Chat ou formulário dá 404 | Publique o workflow |
| Chat responde "instabilidade no momento" | Confira a credencial e os créditos da OpenAI. Os detalhes ficam em **Executions**, no n8n, quando a execução falha |
| Agente diz que não encontrou a resposta | Confira se o documento foi enviado e se o texto dele pode ser selecionado |

## Estrutura

```
├── iniciar.cmd / iniciar.sh      cria o .env e sobe tudo
├── docker-compose.yml            n8n, MySQL, Qdrant e Redis
├── .env.example                  modelo de configuração, sem senhas
├── docker/mysql/                 tabelas e usuário com permissão mínima
├── docker/n8n/                   importa credenciais e workflow
├── docker/qdrant/                cria a coleção vetorial
├── scripts/iniciar.ps1           usado pelo iniciar.cmd
└── workflow/agente-atendimento.json
```

Testado com n8n 2.27.5, MySQL 8.4, Qdrant 1.18.3 e Redis 7.
