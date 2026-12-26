import test from 'node:test';
import assert from 'node:assert/strict';
import { tratar } from '../src/index.js';
import { abrirBanco } from '../src/banco.js';
import { criarTabelas } from '../src/esquema.js';
import { tursoFalso } from './turso_falso.js';

const SEG = Date.parse('2027-03-08T12:00:00-03:00');
const DIA = 86400000;

async function ambiente(env = {}) {
  const { buscar, db } = tursoFalso();
  const base = { TURSO_DATABASE_URL: 'libsql://podio-teste.turso.io', TURSO_AUTH_TOKEN: 't', PIN_LEO: '111111', PIN_FRAN: '222222', PIN_TV: '333333', MODO_TESTE: '1', ...env };
  const banco = abrirBanco({ url: base.TURSO_DATABASE_URL, token: 't', prefixo: base.PREFIXO ?? '', buscar });
  await criarTabelas(banco);
  const pedir = async (metodo, rota, { corpo, chave, agora = SEG } = {}) => {
    const r = await tratar(new Request(`https://api${rota}`, {
      method: metodo, body: corpo && JSON.stringify(corpo),
      headers: { 'x-agora': String(agora), ...(chave ? { authorization: `Bearer ${chave}` } : {}) },
    }), base, buscar);
    return { status: r.status, ...(await r.json()) };
  };
  const entrar = async (quem, agora = SEG) => (await pedir('POST', '/entrar', { corpo: { quem, pin: { leo: '111111', fran: '222222', tv: '333333' }[quem] }, agora })).chave;
  return { pedir, entrar, db, banco };
}

test('sem entrar, ninguém vê nem muda nada', async () => {
  const { pedir } = await ambiente();
  for (const [m, r] of [['GET', '/estado'], ['GET', '/calendario?mes=2027-03'], ['GET', '/escalada?mes=2027-03'], ['PUT', '/premios/4'], ['POST', '/dias'], ['POST', '/desafios'], ['PUT', '/configuracoes'], ['POST', '/opcoes'], ['DELETE', '/opcoes/d1']]) {
    assert.equal((await pedir(m, r)).status, 401, r);
  }
  assert.equal((await pedir('GET', '/estado', { chave: 'a'.repeat(64) })).status, 401);
});

test('5 PINs errados bloqueiam por 15 minutos, mesmo com o PIN certo', async () => {
  const { pedir, entrar } = await ambiente();
  const errar = (agora) => pedir('POST', '/entrar', { corpo: { quem: 'leo', pin: '000000' }, agora });
  for (let i = 0; i < 4; i++) assert.equal((await errar()).status, 401);
  assert.equal((await errar()).status, 429);
  assert.equal(await entrar('leo'), undefined);
  assert.ok(await entrar('fran'));
  assert.ok(await entrar('leo', SEG + 15 * 60000));
});

test('tentativas simultâneas não furam o bloqueio', async () => {
  const { pedir } = await ambiente();
  const rs = await Promise.all(Array.from({ length: 30 }, () => pedir('POST', '/entrar', { corpo: { quem: 'tv', pin: '000000' } })));
  assert.equal(rs.filter((r) => r.status === 401).length, 4);
});

test('acertar o PIN zera os erros; sair invalida a chave', async () => {
  const { pedir, entrar } = await ambiente();
  for (let v = 0; v < 3; v++) {
    for (let i = 0; i < 4; i++) await pedir('POST', '/entrar', { corpo: { quem: 'leo', pin: '000000' } });
    assert.ok(await entrar('leo'));
  }
  const chave = await entrar('leo');
  assert.equal((await pedir('POST', '/sair', { chave })).status, 200);
  assert.equal((await pedir('GET', '/estado', { chave })).status, 401);
});

test('um celular não altera os dados do outro; a TV marca para os dois', async () => {
  const { pedir, entrar, db } = await ambiente();
  const leo = await entrar('leo');
  const r = await pedir('POST', '/dias', { chave: leo, corpo: { pessoa: 'fran', tipo: 'treino' } });
  assert.equal(r.status, 403);
  assert.equal((await pedir('POST', '/dias', { chave: leo, corpo: { pessoa: 'fran', tipo: null, corrigir: true } })).status, 403);
  assert.equal(db.prepare('SELECT COUNT(*) n FROM dias').get().n, 0);
  const tv = await entrar('tv');
  for (const pessoa of ['leo', 'fran']) assert.equal((await pedir('POST', '/dias', { chave: tv, corpo: { pessoa, tipo: 'treino' } })).status, 200);
  assert.equal(db.prepare('SELECT COUNT(*) n FROM dias').get().n, 2);
});

test('dia duplicado não conta duas vezes; corrigir troca; null apaga', async () => {
  const { pedir, entrar } = await ambiente();
  const chave = await entrar('leo');
  const marcar = (corpo) => pedir('POST', '/dias', { chave, corpo });
  assert.equal((await marcar({ tipo: 'treino' })).ja_marcado, false);
  let r = await marcar({ tipo: 'treino' });
  assert.equal(r.ja_marcado, true);
  assert.equal(r.estado.podio.find((p) => p.id === 'leo').pontos, 10);
  r = await marcar({ tipo: 'doente' });
  assert.deepEqual([r.ja_marcado, r.tipo], [true, 'treino']);
  r = await marcar({ tipo: 'doente', corrigir: true });
  assert.equal(r.estado.dias.leo[0], 'doente');
  r = await marcar({ tipo: null, corrigir: true });
  assert.equal(r.estado.dias.leo[0], 'futuro');
});

test('preguiça pode virar treino no mesmo dia, mas o treino não vira preguiça', async () => {
  const { pedir, entrar } = await ambiente();
  const chave = await entrar('leo');
  const marcar = (tipo) => pedir('POST', '/dias', { chave, corpo: { tipo } });
  assert.equal((await marcar('preguica')).ja_marcado, false);
  assert.equal((await marcar('preguica')).ja_marcado, true);
  const r = await marcar('treino');
  assert.deepEqual([r.ja_marcado, r.estado.dias.leo[0]], [false, 'treino']);
  assert.deepEqual([(await marcar('preguica')).ja_marcado, (await marcar('preguica')).tipo], [true, 'treino']);
});

test('datas: futuro e mais de 7 dias recusados; marcação sem internet guarda a data certa', async () => {
  const { pedir, entrar } = await ambiente();
  const chave = await entrar('leo');
  const agora = SEG + 9 * DIA;
  const marcar = (corpo) => pedir('POST', '/dias', { chave, corpo: { tipo: 'treino', ...corpo }, agora });
  assert.equal((await marcar({ data: '2027-03-18' })).status, 400);
  assert.equal((await marcar({ data: '2027-03-10' })).status, 400);
  assert.equal((await marcar({ data: '2027-02-31' })).status, 400);
  assert.equal((await marcar({ data: '2027-03-11' })).status, 200);
  const antes = (await pedir('GET', '/estado', { chave, agora })).estado.mes.leo;
  const r = await marcar({ data: '2027-03-09', atrasada: true, marcado_em: SEG + DIA });
  assert.equal(r.status, 200);
  assert.equal(r.estado.mes.leo, antes - 1);
  assert.equal(r.estado.titulos.semanas[0].sofa, 30); // sobraram 3 faltas: seg, qua e sex
});

test('desafio completo, do celular da Fran até o Leo cumprir', async () => {
  const { pedir, entrar } = await ambiente();
  const [leo, fran, tv] = [await entrar('leo'), await entrar('fran'), await entrar('tv')];
  await pedir('POST', '/dias', { chave: fran, corpo: { tipo: 'treino' } });
  const ter = SEG + DIA;
  const corpo = { desafiado: 'leo', desafio: 'd1', prenda: 'p1' };
  assert.equal((await pedir('POST', '/desafios', { chave: fran, corpo })).status, 409); // ainda sem falta
  assert.equal((await pedir('POST', '/desafios', { chave: leo, corpo, agora: ter })).status, 403);
  let r = await pedir('POST', '/desafios', { chave: fran, corpo, agora: ter });
  assert.equal(r.estado.botao.texto, 'Leo: treinar amanhã ou lavar a louça');
  assert.equal((await pedir('POST', '/desafios', { chave: tv, corpo, agora: ter })).status, 409); // já tem um ativo
  r = await pedir('POST', '/dias', { chave: leo, corpo: { tipo: 'treino' }, agora: ter + DIA });
  const leoFinal = r.estado.podio.find((p) => p.id === 'leo');
  assert.deepEqual([leoFinal.pontos, leoFinal.faltas], [20, 2]);
  assert.equal(r.estado.desafios[0].situacao, 'cumprido');
});

test('títulos são gravados uma vez e corrigidos se um dia mudar', async () => {
  const { pedir, entrar, db } = await ambiente();
  const chave = await entrar('leo');
  const agora = SEG + 7 * DIA;
  await pedir('GET', '/estado', { chave, agora });
  assert.equal(db.prepare('SELECT campeao FROM titulos').get().campeao, 'sofa');
  for (let i = 1; i < 6; i++) await pedir('POST', '/dias', { chave, agora, corpo: { tipo: 'treino', corrigir: true, data: `2027-03-${String(8 + i).padStart(2, '0')}` } });
  assert.deepEqual({ ...db.prepare('SELECT campeao, leo FROM titulos').get() }, { campeao: 'leo', leo: 40 });
});

test('calendário: os números batem com o pódio e o desafio aparece no dia', async () => {
  const { pedir, entrar } = await ambiente();
  const [leo, fran] = [await entrar('leo'), await entrar('fran')];
  await pedir('POST', '/dias', { chave: fran, corpo: { tipo: 'treino' } });
  await pedir('POST', '/desafios', { chave: fran, corpo: { desafiado: 'leo', desafio: 'd1', prenda: 'p1' }, agora: SEG + DIA });
  await pedir('POST', '/dias', { chave: leo, corpo: { tipo: 'treino' }, agora: SEG + 2 * DIA });
  const agora = SEG + 4 * DIA;
  const { estado } = await pedir('GET', '/estado', { chave: leo, agora });
  const { calendario: c } = await pedir('GET', '/calendario?mes=2027-03', { chave: leo, agora });
  assert.deepEqual(c.faltas, estado.mes);
  assert.deepEqual([c.primeiro, c.atual, c.dias.length, c.treinos.leo], ['2027-03', '2027-03', 31, 1]);
  assert.deepEqual(c.dias.filter((d) => d.desafios.length).map((d) => d.data), ['2027-03-08', '2027-03-09', '2027-03-10']);
  assert.equal(c.dias[9].desafios[0].situacao, 'cumprido');
  for (const m of ['2027-04', '2027-13', 'x', '']) assert.equal((await pedir('GET', `/calendario?mes=${m}`, { chave: leo, agora })).status, 400);
});

test('escalada: rota, prêmios e vencedor gravado', async () => {
  const { pedir, entrar, db } = await ambiente();
  const tv = await entrar('tv', SEG - 7 * DIA);
  for (const quem of ['leo', 'fran']) await entrar(quem, SEG - 7 * DIA);
  await pedir('POST', '/dias', { chave: tv, corpo: { pessoa: 'fran', tipo: 'treino' } });
  let r = await pedir('GET', '/escalada?mes=2027-03', { chave: tv });
  const { estado } = await pedir('GET', '/estado', { chave: tv });
  assert.deepEqual(r.escalada.degraus, { leo: 0, fran: 1, sofa: estado.mes.leo + estado.mes.fran });
  assert.deepEqual(r.escalada.premios.map((p) => [p.degrau, p.texto]), [[4, 'Escolher o filme'], [8, 'Café na cama'], [12, 'Folga da louça'], [16, 'Prêmio à escolha']]);
  assert.equal((await pedir('PUT', '/premios/8', { chave: tv, corpo: { texto: 'x'.repeat(31) } })).status, 400);
  assert.equal((await pedir('PUT', '/premios/9', { chave: tv, corpo: { texto: 'x' } })).status, 404);
  r = await pedir('PUT', '/premios/8', { chave: tv, corpo: { texto: ' Jantar  fora ' } });
  assert.equal(r.estado.premios[1].texto, 'Jantar fora');
  assert.equal((await pedir('GET', '/escalada?mes=2027-04', { chave: tv })).status, 400);
  assert.equal((await pedir('GET', '/escalada?mes=2027-03')).status, 401);
  await pedir('GET', '/estado', { chave: tv, agora: SEG + 25 * DIA });
  assert.deepEqual({ ...db.prepare('SELECT mes, vencedor FROM escaladas').get() }, { mes: '2027-03', vencedor: 'sofa' });
});

test('listas e configurações', async () => {
  const { pedir, entrar } = await ambiente();
  const chave = await entrar('tv');
  let r = await pedir('POST', '/opcoes', { chave, corpo: { tipo: 'desafio', texto: ' treinar  3 dias ', dias: 3, treinos: 3 } });
  const novo = r.estado.opcoes.desafio.at(-1);
  assert.equal(novo.texto, 'treinar 3 dias');
  assert.equal((await pedir('PUT', `/opcoes/${novo.id}`, { chave, corpo: { texto: 'x', dias: 1, treinos: 2 } })).status, 400);
  r = await pedir('DELETE', `/opcoes/${novo.id}`, { chave });
  assert.ok(!r.estado.opcoes.desafio.some((o) => o.id === novo.id));
  assert.equal((await pedir('POST', '/opcoes', { chave, corpo: { tipo: 'prenda', texto: 'x'.repeat(31) } })).status, 400);
  r = await pedir('PUT', '/configuracoes', { chave, corpo: { modo: 'meta', meta: 4 } });
  assert.deepEqual(r.estado.regra, { modo: 'meta', meta: 4 });
  assert.equal((await pedir('PUT', '/configuracoes', { chave, corpo: { modo: 'meta', meta: 6 } })).status, 400);
});

test('a partir de 28/12/2026 vale "todo dia"; publicar de novo não desfaz a escolha', async () => {
  const { pedir, entrar, db, banco } = await ambiente();
  const seg = Date.parse('2026-12-28T12:00:00-03:00');
  const antes = seg - 3 * DIA;
  const chave = await entrar('tv', antes);
  const regra = async (agora) => (await pedir('GET', '/estado', { chave, agora })).estado.regra.modo;
  await pedir('PUT', '/configuracoes', { chave, corpo: { modo: 'meta', meta: 5 }, agora: antes });
  assert.deepEqual([await regra(antes), await regra(seg)], ['meta', 'diario']);
  await pedir('PUT', '/configuracoes', { chave, corpo: { modo: 'meta', meta: 5 }, agora: seg });
  await criarTabelas(banco);
  assert.equal(await regra(seg), 'meta');
  assert.equal(db.prepare('SELECT COUNT(*) n FROM configuracoes').get().n, 2);
});

test('no fim de semana não dá para desafiar para hoje, e "amanhã" vira "na segunda"', async () => {
  const { pedir, entrar, db } = await ambiente();
  await entrar('leo');
  const [fran] = [await entrar('fran')];
  const agora = SEG + 5 * DIA;
  const { estado } = await pedir('GET', '/estado', { chave: fran, agora });
  const hoje = estado.opcoes.desafio.filter((o) => !o.agora);
  assert.deepEqual(hoje.map((o) => o.dias), [0]);
  assert.ok(estado.opcoes.desafio.some((o) => o.mostrar === 'treinar na segunda'));
  const desafiar = (desafio) => pedir('POST', '/desafios', { chave: fran, corpo: { desafiado: 'leo', desafio, prenda: 'p1' }, agora });
  assert.equal((await desafiar(hoje[0].id)).status, 409);
  const r = await desafiar('d1');
  assert.deepEqual([r.estado.desafios[0].prazo, r.estado.botao.texto], ['2027-03-15', 'Leo: treinar na segunda ou lavar a louça']);
  assert.equal(db.prepare('SELECT COUNT(*) n FROM desafios').get().n, 1);
});

test('semana empatada grava um título para os dois', async () => {
  const { pedir, entrar, db } = await ambiente();
  await entrar('leo'); await entrar('fran');
  const tv = await entrar('tv');
  for (const pessoa of ['leo', 'fran']) for (let i = 0; i < 5; i++) await pedir('POST', '/dias', { chave: tv, corpo: { pessoa, tipo: 'treino' }, agora: SEG + i * DIA });
  const { estado } = await pedir('GET', '/estado', { chave: tv, agora: SEG + 7 * DIA });
  assert.deepEqual(estado.titulos.contagem, { leo: 1, fran: 1, sofa: 0 });
  assert.equal(db.prepare('SELECT campeao FROM titulos').get().campeao, 'empate');
});

test('a hora inventada só funciona em modo de teste', async () => {
  const { pedir } = await ambiente({ MODO_TESTE: undefined });
  const r = await pedir('POST', '/entrar', { corpo: { quem: 'leo', pin: '111111' } });
  assert.ok(Math.abs(r.agora - Date.now()) < 5000);
});

test('erro no banco não vaza detalhes', async () => {
  const { pedir, db } = await ambiente();
  db.exec('DROP TABLE aparelhos');
  const r = await pedir('GET', '/estado', { chave: 'a'.repeat(64) });
  assert.equal(r.status, 500);
  assert.doesNotMatch(r.erro, /aparelhos|SQL/i);
});
