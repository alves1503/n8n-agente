// Roda dentro do contêiner n8n-init, antes de o n8n abrir.
// Na primeira vez, cria as credenciais e o workflow. Depois, só mostra os endereços.
import { execFileSync } from "node:child_process";
import { randomUUID } from "node:crypto";
import {
  existsSync,
  mkdtempSync,
  readFileSync,
  rmSync,
  writeFileSync,
} from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const e = process.env;
const MARCA = "/home/node/.n8n/agente-importado.json"; // fica no volume do n8n
const BASE = `http://localhost:${e.N8N_PORTA}`;

function mostrar({ chat, documentos }) {
  console.log(`
n8n:         ${BASE}
Chat:        ${BASE}/webhook/${chat}/chat
Documentos:  ${BASE}/form/${documentos}

O chat e o envio de documentos só abrem depois que você publicar o workflow.`);
}

if (existsSync(MARCA)) {
  mostrar(JSON.parse(readFileSync(MARCA, "utf8")));
  process.exit(0);
}

const segredos = [
  "MYSQL_PASSWORD",
  "QDRANT_API_KEY",
  "REDIS_PASSWORD",
  "CHAT_PASSWORD",
  "INGESTAO_PASSWORD",
  "N8N_ENCRYPTION_KEY",
];
const ruins = segredos.filter((k) => !e[k] || e[k] === "gerar");
if (ruins.length) {
  console.error(
    `ERRO: troque "gerar" por senhas reais no .env: ${ruins.join(", ")}`,
  );
  process.exit(1);
}

const credenciais = [
  [
    "agIaMySql0000001",
    "Agente IA - MySQL",
    "mySql",
    {
      host: "mysql",
      port: 3306,
      database: e.MYSQL_DATABASE,
      user: e.MYSQL_USER,
      password: e.MYSQL_PASSWORD,
      connectTimeout: 10000,
      ssl: false,
    },
  ],
  [
    "agIaRedis0000001",
    "Agente IA - Redis",
    "redis",
    {
      host: "redis",
      port: 6379,
      database: 0,
      user: "",
      password: e.REDIS_PASSWORD,
      ssl: false,
    },
  ],
  [
    "agIaQdrant000001",
    "Agente IA - Qdrant",
    "qdrantApi",
    { qdrantUrl: "http://qdrant:6333", apiKey: e.QDRANT_API_KEY },
  ],
  [
    "agIaLoginChat001",
    "Agente IA - Login do Chat",
    "httpBasicAuth",
    { user: e.CHAT_USER, password: e.CHAT_PASSWORD },
  ],
  [
    "agIaLoginBase001",
    "Agente IA - Login da Base",
    "httpBasicAuth",
    { user: e.INGESTAO_USER, password: e.INGESTAO_PASSWORD },
  ],
].map(([id, name, type, data]) => ({ id, name, type, data }));

const wf = JSON.parse(readFileSync("/projeto/agente-atendimento.json", "utf8"));
for (const no of wf.nodes) {
  if (no.webhookId) no.webhookId = randomUUID(); // endereços próprios em cada instalação
  if (no.parameters.qdrantCollection)
    no.parameters.qdrantCollection.value = e.QDRANT_COLLECTION;
  if (no.type === "n8n-nodes-base.httpRequest") {
    no.parameters.url = `http://qdrant:6333/collections/${e.QDRANT_COLLECTION}/points/delete?wait=true`;
  }
  if (no.type.endsWith(".chatTrigger"))
    no.parameters.options.allowedOrigins = BASE;
}

// As senhas ficam em arquivo só durante a importação
const pasta = mkdtempSync(join(tmpdir(), "agente-"));
try {
  for (const [comando, dados] of [
    ["import:credentials", credenciais],
    ["import:workflow", wf],
  ]) {
    const arquivo = join(pasta, "dados.json");
    writeFileSync(arquivo, JSON.stringify(dados), { mode: 0o600 });
    execFileSync("n8n", [comando, `--input=${arquivo}`], {
      stdio: ["ignore", "ignore", "inherit"],
    });
  }
} finally {
  rmSync(pasta, { recursive: true, force: true });
}

const id = (nome) => wf.nodes.find((x) => x.name === nome).webhookId;
const enderecos = {
  chat: id("Chat do Cliente"),
  documentos: id("Enviar Documento"),
};
writeFileSync(MARCA, JSON.stringify(enderecos));
console.log("Credenciais e workflow importados.");
mostrar(enderecos);
