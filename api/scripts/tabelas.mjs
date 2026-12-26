// Cria as tabelas no Turso. Com "apagar-teste", remove só as tabelas "teste_".
import { abrirBanco } from '../src/banco.js';
import { criarTabelas, TABELAS } from '../src/esquema.js';

const url = process.env.TURSO_DATABASE_URL.trim();
const token = process.env.TURSO_AUTH_TOKEN.trim();
const acao = process.argv[2];
if (!/^(libsql|https):\/\/podio-/.test(url)) throw new Error('Este não é o banco "podio". Nada foi alterado.');
const banco = (prefixo) => abrirBanco({ url, token, prefixo });

if (acao === 'apagar-teste') {
  await banco('teste_').lote(TABELAS.map((t) => [`DROP TABLE IF EXISTS {${t}}`]));
  const [r] = await banco('').lote([[`SELECT name FROM sqlite_master WHERE name LIKE 'teste\\_%' ESCAPE '\\'`]]);
  if (r.length) throw new Error('Sobraram tabelas de teste.');
  console.log('Tabelas de teste apagadas.');
} else {
  const [existentes] = await banco('').lote([[`SELECT name FROM sqlite_master WHERE type = 'table'`]]);
  const estranhas = existentes.map((t) => t.name).filter((n) => !n.startsWith('sqlite_') && !n.startsWith('_') && !n.startsWith('libsql_') && !TABELAS.includes(n.replace(/^teste_/, '')));
  if (estranhas.length) throw new Error('Este banco já tem tabelas de outro projeto. Nada foi alterado.');
  if (acao === 'criar-teste') await banco('teste_').lote(TABELAS.map((t) => [`DROP TABLE IF EXISTS {${t}}`]));
  await criarTabelas(banco(acao === 'criar-teste' ? 'teste_' : ''));
  const [regras] = await banco(acao === 'criar-teste' ? 'teste_' : '').lote([['SELECT desde, modo, meta FROM {configuracoes} ORDER BY desde']]);
  console.log(`Tabelas prontas. Regras: ${regras.map((r) => `${r.desde} ${r.modo} ${r.meta}`).join('; ')}`);
}
