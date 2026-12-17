-- Tabelas do agente. Pode ser executado de novo sem perder dados.
CREATE TABLE IF NOT EXISTS conversas_log (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  criado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  session_id VARCHAR(64) NOT NULL,
  mensagem TEXT NOT NULL COMMENT 'dados pessoais mascarados',
  resposta TEXT NOT NULL COMMENT 'dados pessoais mascarados',
  origem VARCHAR(20) NOT NULL COMMENT 'ia, cache, bloqueio ou erro',
  motivo VARCHAR(255) NULL,
  KEY idx_sessao (session_id, criado_em),
  KEY idx_data (criado_em)
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS chamados (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  protocolo VARCHAR(20) NOT NULL UNIQUE,
  session_id VARCHAR(64) NOT NULL,
  nome VARCHAR(120) NOT NULL,
  contato VARCHAR(160) NOT NULL,
  assunto VARCHAR(160) NOT NULL,
  resumo TEXT NOT NULL,
  prioridade ENUM('baixa','media','alta') NOT NULL DEFAULT 'media',
  status ENUM('aberto','em_andamento','resolvido') NOT NULL DEFAULT 'aberto',
  criado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  atualizado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  KEY idx_sessao (session_id),
  KEY idx_status (status, criado_em)
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS documentos (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  titulo VARCHAR(160) NOT NULL UNIQUE,
  categoria VARCHAR(60) NOT NULL,
  arquivo VARCHAR(255) NOT NULL,
  hash_sha256 CHAR(64) NOT NULL,
  trechos INT UNSIGNED NOT NULL DEFAULT 0,
  criado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  atualizado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  KEY idx_hash (hash_sha256)
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS erros_log (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  criado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  execucao_id VARCHAR(64) NULL,
  no_com_erro VARCHAR(160) NULL,
  mensagem VARCHAR(1000) NOT NULL,
  KEY idx_data (criado_em)
) ENGINE=InnoDB;
