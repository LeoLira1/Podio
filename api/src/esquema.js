// Tabelas do Pódio. Rodar de novo não apaga nem duplica nada.
export const TABELAS = ['pessoas', 'dias', 'desafios', 'opcoes', 'titulos', 'configuracoes', 'aparelhos', 'tentativas', 'premios', 'escaladas'];

export const ESQUEMA = [
  `CREATE TABLE IF NOT EXISTS {pessoas} (id TEXT PRIMARY KEY, nome TEXT NOT NULL, primeiro_login TEXT)`,
  // A chave (pessoa, data) garante um único registro por pessoa e dia.
  `CREATE TABLE IF NOT EXISTS {dias} (pessoa TEXT NOT NULL, data TEXT NOT NULL,
     tipo TEXT NOT NULL CHECK (tipo IN ('treino','doente','viagem','preguica')), marcado_em INTEGER NOT NULL, PRIMARY KEY (pessoa, data))`,
  `CREATE TABLE IF NOT EXISTS {desafios} (id TEXT PRIMARY KEY, desafiante TEXT NOT NULL, desafiado TEXT NOT NULL,
     desafio TEXT NOT NULL, prenda TEXT NOT NULL, dias INTEGER NOT NULL, treinos INTEGER NOT NULL,
     data_falta TEXT NOT NULL, criado_dia TEXT NOT NULL, criado_em INTEGER NOT NULL, UNIQUE (desafiado, data_falta))`,
  `CREATE TABLE IF NOT EXISTS {opcoes} (id TEXT PRIMARY KEY, tipo TEXT NOT NULL CHECK (tipo IN ('desafio','prenda')),
     texto TEXT NOT NULL, dias INTEGER, treinos INTEGER, ordem INTEGER NOT NULL, apagado INTEGER NOT NULL DEFAULT 0)`,
  `CREATE TABLE IF NOT EXISTS {titulos} (semana TEXT PRIMARY KEY, campeao TEXT, leo INTEGER NOT NULL, fran INTEGER NOT NULL, sofa INTEGER NOT NULL)`,
  // "desde" é a segunda-feira a partir da qual a regra vale.
  `CREATE TABLE IF NOT EXISTS {configuracoes} (desde TEXT PRIMARY KEY, modo TEXT NOT NULL CHECK (modo IN ('diario','meta')), meta INTEGER NOT NULL)`,
  // Prêmio de cada acampamento e do topo da Escalada; e o vencedor de cada mês encerrado.
  `CREATE TABLE IF NOT EXISTS {premios} (degrau INTEGER PRIMARY KEY, texto TEXT NOT NULL)`,
  `CREATE TABLE IF NOT EXISTS {escaladas} (mes TEXT PRIMARY KEY, vencedor TEXT, leo INTEGER NOT NULL, fran INTEGER NOT NULL, sofa INTEGER NOT NULL)`,
  `CREATE TABLE IF NOT EXISTS {aparelhos} (id TEXT PRIMARY KEY, chave_hash TEXT NOT NULL UNIQUE, quem TEXT NOT NULL, nome TEXT, criado_em INTEGER NOT NULL)`,
  `CREATE TABLE IF NOT EXISTS {tentativas} (quem TEXT PRIMARY KEY, erros INTEGER NOT NULL DEFAULT 0, bloqueado_ate INTEGER NOT NULL DEFAULT 0)`,
];

const DESAFIOS = [
  ['treinar amanhã', 1, 1], ['treinar ainda hoje', 0, 1], ['treinar 2 dias seguidos', 2, 2],
  ['treinar 2 vezes em 3 dias', 3, 2], ['treinar cedo amanhã', 1, 1], ['fazer cardio amanhã', 1, 1],
];
const PRENDAS = ['lavar a louça', 'fazer o café da manhã', 'cozinhar o jantar', 'levar o lixo', 'pagar o açaí', 'lavar o banheiro', 'escolher o filme do outro'];

const PREMIOS = [[4, 'Escolher o filme'], [8, 'Café na cama'], [12, 'Folga da louça'], [16, 'Prêmio à escolha']];

export const SEMENTES = [
  ...PREMIOS.map((p) => ['INSERT OR IGNORE INTO {premios} (degrau, texto) VALUES (?, ?)', ...p]),
  // Todo dia (seg a sex) a partir de 28/12/2026. Não desfaz escolhas já gravadas.
  [`INSERT OR IGNORE INTO {configuracoes} (desde, modo, meta) VALUES ('2026-12-28', 'diario', 4)`],
  ...[['leo', 'Leo'], ['fran', 'Fran'], ['sofa', 'Sofá']].map(([id, n]) => ['INSERT OR IGNORE INTO {pessoas} (id, nome) VALUES (?, ?)', id, n]),
  ...['leo', 'fran', 'tv'].map((q) => ['INSERT OR IGNORE INTO {tentativas} (quem) VALUES (?)', q]),
  ...DESAFIOS.map(([t, d, n], i) => ['INSERT OR IGNORE INTO {opcoes} (id, tipo, texto, dias, treinos, ordem) VALUES (?, ?, ?, ?, ?, ?)', `d${i + 1}`, 'desafio', t, d, n, i]),
  ...PRENDAS.map((t, i) => ['INSERT OR IGNORE INTO {opcoes} (id, tipo, texto, ordem) VALUES (?, ?, ?, ?)', `p${i + 1}`, 'prenda', t, i]),
];

export const criarTabelas = (banco) => banco.lote([...ESQUEMA.map((s) => [s]), ...SEMENTES]);
