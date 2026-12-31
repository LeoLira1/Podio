// Teste do caminho completo, com Cloudflare e Turso de verdade: o celular marca,
// a TV pergunta e recebe. Usa uma cópia de teste da API, com tabelas "teste_".
import assert from 'node:assert/strict';

const api = process.env.API_TESTE;
const PIN = { leo: process.env.PIN_LEO, fran: process.env.PIN_FRAN, flavio: process.env.PIN_FLAVIO, tv: process.env.PIN_TV };
const SEG = Date.parse('2027-03-08T12:00:00-03:00');
const DIA = 86400000;

/**
 * Leitura que cai por falha da rede ou do servidor é repetida, sempre avisando.
 * A API sempre responde em JSON: uma resposta sem JSON veio da Cloudflare, que
 * pode ainda não ter o endereço novo em todos os servidores. Uma recusa da
 * própria API nunca é repetida.
 */
async function pedir(metodo, rota, opcoes) {
  for (let i = 0; ; i++) {
    const r = await umaVez(metodo, rota, opcoes);
    if (r.status > 0 && r.status < 500 && !r.fora || rota === '/saude') return r;
    console.log(`aviso: ${metodo} ${rota} respondeu ${r.status} (${r.erro ?? r.fora ?? 'sem texto'})`);
    // 404 sem JSON não chegou à API: pode repetir até uma marcação.
    if (metodo !== 'GET' && !(r.fora && r.status === 404) || i === 4) return r;
    await new Promise((f) => setTimeout(f, 2000));
  }
}

async function umaVez(metodo, rota, { chave, corpo, agora = SEG, antigo = false } = {}) {
  const r = await fetch(api + rota, {
    method: metodo,
    headers: { 'content-type': 'application/json', 'x-agora': String(agora), ...(antigo ? {} : { 'x-podio-versao': '2' }), ...(chave ? { authorization: `Bearer ${chave}` } : {}) },
    body: corpo && JSON.stringify(corpo),
  });
  const t = await r.text();
  try { return { status: r.status, ...JSON.parse(t) }; } catch { return { status: r.status || 0, fora: t.replace(/<[^>]*>|\s+/g, ' ').trim().slice(0, 150) || 'vazio' }; }
}

// Um endereço novo da Cloudflare demora um pouco para responder.
for (let i = 0; ; i++) {
  const r = await pedir('GET', '/saude').catch(() => ({}));
  if (r.ok) break;
  if (i === 40) throw new Error(`A API de teste não respondeu (status ${r.status}).`);
  await new Promise((f) => setTimeout(f, 3000));
}

const chave = {};
for (const quem of ['leo', 'fran', 'tv']) {
  const r = await pedir('POST', '/entrar', { corpo: { quem, pin: PIN[quem] } });
  assert.equal(r.status, 200, `entrar como ${quem}`);
  chave[quem] = r.chave;
}
const tv = async (agora) => {
  const r = await pedir('GET', '/estado', { chave: chave.tv, agora });
  assert.equal(r.status, 200, `a TV pediu o estado e recebeu ${r.status} (${r.erro ?? r.fora ?? 'sem texto'})`);
  return r.estado;
};
const lugar = (e, id) => e.podio.find((p) => p.id === id);

let r = await pedir('POST', '/dias', { chave: chave.leo, corpo: { tipo: 'treino' } });
assert.equal(r.status, 200);
let e = await tv(SEG);
assert.equal(lugar(e, 'leo').pontos, 10);
assert.equal(e.dias.leo[0], 'treino');
console.log('ok: o celular do Leo marcou e a TV recebeu +10');

r = await pedir('POST', '/dias', { chave: chave.leo, corpo: { tipo: 'treino' } });
assert.equal(r.ja_marcado, true);
assert.equal(lugar(await tv(SEG), 'leo').pontos, 10);
console.log('ok: marcar de novo não contou duas vezes');

r = await pedir('POST', '/dias', { chave: chave.leo, corpo: { pessoa: 'fran', tipo: 'treino' } });
assert.equal(r.status, 403);
console.log('ok: o celular do Leo não altera os dados da Fran');

e = await tv(SEG + DIA);
assert.equal(lugar(e, 'fran').faltas, 1);
assert.equal(lugar(e, 'sofa').pontos, 10);
assert.equal(e.manchete.falta, true);
console.log('ok: virou o dia, a falta da Fran apareceu na TV e o Sofá subiu');

r = await pedir('POST', '/desafios', { chave: chave.leo, corpo: { desafiado: 'fran', desafio: 'd1', prenda: 'p1' }, agora: SEG + DIA });
assert.equal(r.status, 409);
assert.deepEqual((await tv(SEG + DIA)).desafios, []);
console.log('ok: com os desafios escondidos, a API recusa um novo');
await pedir('POST', '/dias', { chave: chave.fran, corpo: { tipo: 'treino' }, agora: SEG + DIA });
await pedir('POST', '/dias', { chave: chave.tv, corpo: { pessoa: 'fran', tipo: 'treino' }, agora: SEG + 2 * DIA });
e = await tv(SEG + 2 * DIA);
assert.equal(lugar(e, 'fran').pontos, 20);
console.log('ok: a Fran marcou pelo celular e pela TV');

r = await pedir('GET', '/calendario?mes=2027-03', { chave: chave.tv, agora: SEG + 2 * DIA });
assert.deepEqual(r.calendario?.faltas, e.mes);
console.log('ok: o calendário tem as mesmas faltas do pódio');

r = await pedir('GET', '/escalada?mes=2027-03', { chave: chave.tv, agora: SEG + 2 * DIA });
assert.deepEqual(r.escalada?.degraus, { leo: 1, fran: 2, sofa: e.mes.leo + e.mes.fran });
console.log('ok: a Escalada tem os mesmos números');

r = await pedir('POST', '/dias', { chave: chave.leo, corpo: { tipo: 'treino' }, agora: SEG + 5 * DIA });
assert.deepEqual([r.estado.dias.leo[5], r.estado.dias.fran[5]], ['bonus', 'folga']);
assert.equal(lugar(r.estado, 'leo').pontos, lugar(await tv(SEG + 5 * DIA), 'leo').pontos);
assert.equal(lugar(r.estado, 'leo').pontos, 0);
console.log('ok: treino de sábado deu estrela, sem ponto');

r = await pedir('GET', '/estado', { chave: chave.tv, agora: SEG + 7 * DIA });
assert.equal(r.estado.titulos.semanas.length, 1);
assert.equal(r.estado.podio.length, 3);
console.log('ok: semana fechada com título guardado');

r = await pedir('POST', '/entrar', { corpo: { quem: 'flavio', pin: PIN.flavio }, agora: SEG + 7 * DIA });
assert.equal(r.status, 200);
assert.deepEqual([r.estado.podio.length, r.estado.pessoas], [4, ['leo', 'fran', 'flavio']]);
r = await pedir('POST', '/dias', { chave: r.chave, corpo: { tipo: 'treino' }, agora: SEG + 7 * DIA });
assert.equal(lugar(r.estado, 'flavio').pontos, 10);
console.log('ok: o Flávio entrou, o pódio ficou com 4 lugares e o treino dele contou');

r = await pedir('GET', '/estado', { chave: chave.tv, agora: SEG + 7 * DIA, antigo: true });
assert.deepEqual([r.estado.podio.length, lugar(r.estado, 'flavio')], [3, undefined]);
console.log('ok: um app ainda não atualizado continua com o pódio de 3');
for (let i = 0; i < 5; i++) r = await pedir('POST', '/entrar', { corpo: { quem: 'leo', pin: PIN.leo === '000000' ? '111111' : '000000' } });
assert.equal(r.status, 429);
console.log('ok: cinco PINs errados bloqueiam');
