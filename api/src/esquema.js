// Tabelas do Pódio. Rodar de novo não apaga nem duplica nada.
import { PARTICIPANTES, PESSOAS } from './participantes.js';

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
  // As colunas leo e fran são da primeira versão; "placar" (JSON) tem os pontos de todos.
  `CREATE TABLE IF NOT EXISTS {titulos} (semana TEXT PRIMARY KEY, campeao TEXT, leo INTEGER NOT NULL, fran INTEGER NOT NULL, sofa INTEGER NOT NULL, placar TEXT)`,
  // "desde" é a segunda-feira a partir da qual a regra vale.
  `CREATE TABLE IF NOT EXISTS {configuracoes} (desde TEXT PRIMARY KEY, modo TEXT NOT NULL CHECK (modo IN ('diario','meta')), meta INTEGER NOT NULL)`,
  // Prêmio de cada acampamento e do topo da Escalada; e o vencedor de cada mês encerrado.
  `CREATE TABLE IF NOT EXISTS {premios} (degrau INTEGER PRIMARY KEY, texto TEXT NOT NULL)`,
  `CREATE TABLE IF NOT EXISTS {escaladas} (mes TEXT PRIMARY KEY, vencedor TEXT, leo INTEGER NOT NULL, fran INTEGER NOT NULL, sofa INTEGER NOT NULL, placar TEXT)`,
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
  ...[...PARTICIPANTES.map((p) => [p.id, p.nome]), ['sofa', 'Sofá']].map(([id, n]) => ['INSERT OR IGNORE INTO {pessoas} (id, nome) VALUES (?, ?)', id, n]),
  ...[...PESSOAS, 'tv'].map((q) => ['INSERT OR IGNORE INTO {tentativas} (quem) VALUES (?)', q]),
  ...DESAFIOS.map(([t, d, n], i) => ['INSERT OR IGNORE INTO {opcoes} (id, tipo, texto, dias, treinos, ordem) VALUES (?, ?, ?, ?, ?, ?)', `d${i + 1}`, 'desafio', t, d, n, i]),
  ...PRENDAS.map((t, i) => ['INSERT OR IGNORE INTO {opcoes} (id, tipo, texto, ordem) VALUES (?, ?, ?, ?)', `p${i + 1}`, 'prenda', t, i]),
];

/** Colunas que não existiam na primeira versão. */
const COLUNAS = [['titulos', 'placar'], ['escaladas', 'placar']];

/** Cria o que falta e atualiza tabelas antigas só acrescentando colunas: nenhuma linha é mexida. */
export async function criarTabelas(banco) {
  await banco.lote([...ESQUEMA.map((s) => [s]), ...SEMENTES]);
  const atuais = await banco.lote(COLUNAS.map(([t]) => [`SELECT sql FROM sqlite_master WHERE type = 'table' AND name = '{${t}}'`]));
  const faltam = COLUNAS.filter(([, c], i) => !new RegExp(`\\b${c}\\b`).test(atuais[i][0].sql));
  if (faltam.length) await banco.lote(faltam.map(([t, c]) => [`ALTER TABLE {${t}} ADD COLUMN ${c} TEXT`]));
}

/** Pontos ou degraus de cada um em uma linha de `titulos` ou `escaladas`. */
export function lerPlacar({ placar, leo, fran, sofa, ...resto }) {
  return { ...resto, ...(placar ? JSON.parse(placar) : { leo, fran, sofa }) };
}
/** Comando que grava uma linha. `chave` é "semana" ou "mes"; `quem`, "campeao" ou "vencedor". */
export function gravarPlacar(tabela, chave, quem, { [chave]: quando, [quem]: venceu, ...placar }) {
  return [`INSERT OR REPLACE INTO {${tabela}} (${chave}, ${quem}, leo, fran, sofa, placar) VALUES (?, ?, ?, ?, ?, ?)`,
    quando, venceu, placar.leo ?? 0, placar.fran ?? 0, placar.sofa, JSON.stringify(placar)];
}
