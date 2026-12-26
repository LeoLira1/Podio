import test from 'node:test';
import assert from 'node:assert/strict';
import { calcularEstado, calcularCalendario } from '../src/regras.js';
import * as F from '../src/frases.js';
import { somar, fimDoMes } from '../src/datas.js';

// Semana de referência: segunda 2027-03-08 a domingo 2027-03-14.
const S = ['2027-03-08', '2027-03-09', '2027-03-10', '2027-03-11', '2027-03-12', '2027-03-13', '2027-03-14'];
const as = (dia, hora = '12:00') => Date.parse(`${dia}T${hora}:00-03:00`);
const reg = (pessoa, data, tipo = 'treino', hora = '10:00') => ({ pessoa, data, tipo, marcado_em: as(data, hora) });
const calc = (agora, dias = [], extra = {}) => {
  const { login = S[0], ...resto } = extra;
  return calcularEstado({
    pessoas: ['leo', 'fran'].map((id) => ({ id, primeiro_login: typeof login === 'object' && login ? login[id] : login })),
    dias, desafios: [], configuracoes: [], titulos: [], opcoes: [], ...resto,
  }, agora);
};
const de = (e, id) => e.estado.podio.find((p) => p.id === id);
const desafio = (o = {}) => ({ id: 'x', desafiante: 'fran', desafiado: 'leo', desafio: 'treinar amanhã', prenda: 'lavar a louça', dias: 1, treinos: 1, data_falta: S[0], criado_dia: S[1], criado_em: as(S[1]), ...o });

const cal = (mes, agora, dias = [], extra = {}) => {
  const { login = S[0], ...resto } = extra;
  return calcularCalendario({ pessoas: ['leo', 'fran'].map((id) => ({ id, primeiro_login: login })), dias, desafios: [], configuracoes: [], ...resto }, mes, agora);
};

test('calendário: meses de 28 a 31 dias e virada de ano', () => {
  assert.deepEqual(['2027-02', '2028-02', '2027-04', '2026-12'].map(fimDoMes), ['2027-02-28', '2028-02-29', '2027-04-30', '2026-12-31']);
  // A semana de 28/12 a 03/01 fica dividida entre os dois anos.
  const o = { login: '2026-12-28' };
  const [dez, jan] = ['2026-12', '2027-01'].map((m) => cal(m, as('2027-01-04'), [], o));
  assert.deepEqual([dez.faltas.leo, jan.faltas.leo, jan.primeiro, jan.atual], [4, 2, '2026-12', '2027-01']);
});

test('calendário: futuro, hoje sem marcação e antes do primeiro uso ficam abertos', () => {
  const c = cal('2027-03', as(S[2]), [reg('leo', S[1], 'doente')]);
  const de = (d) => c.dias[Number(d.slice(8)) - 1].leo;
  assert.deepEqual(['2027-03-07', S[0], S[1], S[2], S[3], S[6]].map(de), ['futuro', 'falta', 'doente', 'futuro', 'futuro', 'futuro']);
});

test('calendário e pódio contam as mesmas faltas, todo dia, nos dois modos', () => {
  const dias = [reg('leo', '2027-03-29'), reg('leo', '2027-04-06', 'viagem'), reg('fran', '2027-04-01'), reg('fran', '2027-04-03', 'preguica'), reg('fran', '2027-04-07')];
  for (const modo of ['diario', 'meta']) {
    const o = { login: '2027-03-22', configuracoes: [{ desde: '2027-03-22', modo, meta: 4 }] };
    for (let d = '2027-03-22'; d < '2027-05-01'; d = somar(d, 1)) {
      const c = cal(d.slice(0, 7), as(d), dias, o);
      const { estado } = calc(as(d), dias, o);
      assert.deepEqual(c.faltas, estado.mes, `${modo} ${d}`);
      for (const p of ['leo', 'fran']) assert.equal(c.dias.filter((x) => x[p] === 'falta').length, c.faltas[p]);
    }
  }
});

test('preguiça marcada em dia anterior ao primeiro login conta como falta', () => {
  const dias = S.slice(1, 5).map((d) => reg('leo', d, 'preguica'));
  const e = calc(as(S[4], '22:00'), dias, { login: S[4] });
  assert.deepEqual([de(e, 'leo').faltas, de(e, 'fran').faltas, de(e, 'sofa').pontos], [3, 0, 30]);
  assert.deepEqual(e.estado.dias.leo.slice(0, 5), ['futuro', 'falta', 'falta', 'falta', 'preguica']);
  assert.deepEqual(cal('2027-03', as(S[4], '22:00'), dias, { login: S[4] }).faltas, e.estado.mes);
});

test('com os dois velhinhos a manchete é sempre a mesma', () => {
  assert.equal(calc(as(S[2])).estado.manchete.texto === F.VELHINHOS, false);
  for (const d of [S[3], S[5], S[6]]) assert.equal(calc(as(d)).estado.manchete.texto, 'O sofá venceu os dois velhinhos!');
});

test('treino vale +10 e falta vale -10 para a pessoa e +10 para o Sofá', () => {
  const e = calc(as(S[3]), [reg('leo', S[0]), reg('leo', S[1]), ...S.slice(0, 3).map((d) => reg('fran', d))]);
  assert.equal(de(e, 'leo').pontos, 10);
  assert.equal(de(e, 'fran').pontos, 30);
  assert.equal(de(e, 'sofa').pontos, 10);
  assert.deepEqual(e.estado.dias.leo, ['treino', 'treino', 'falta', 'futuro', 'futuro', 'futuro', 'folga']);
});

test('pontos nunca ficam negativos e a conta segue a ordem dos dias', () => {
  const e = calc(as(S[3]), [reg('leo', S[2]), ...S.slice(0, 3).map((d) => reg('fran', d))]);
  assert.equal(de(e, 'leo').pontos, 10); // 0, 0, +10
  assert.equal(de(e, 'sofa').pontos, 20);
});

test('a falta só conta depois da meia-noite de São Paulo', () => {
  assert.equal(de(calc(as(S[0], '23:59')), 'leo').faltas, 0);
  assert.equal(de(calc(as(S[1], '00:00')), 'leo').faltas, 1);
});

test('domingo é descanso, mas treinar nele pontua', () => {
  const dias = S.slice(0, 6).flatMap((d) => [reg('leo', d), reg('fran', d)]);
  const e = calc(as(S[6], '23:59'), [...dias, reg('fran', S[6])]);
  assert.equal(de(e, 'leo').faltas, 0);
  assert.equal(de(e, 'fran').pontos, 70);
  assert.equal(e.estado.dias.leo[6], 'folga');
});

test('segunda zera os pontos e guarda o título e as faltas do mês', () => {
  const dias = S.slice(0, 5).map((d) => reg('fran', d));
  const e = calc(as('2027-03-15'), dias);
  assert.deepEqual(e.estado.podio.map((p) => p.pontos), [0, 0, 0]);
  assert.deepEqual(e.estado.mes, { leo: 6, fran: 1 });
  assert.deepEqual(e.estado.titulos.contagem, { leo: 0, fran: 0, sofa: 1 });
  assert.deepEqual(e.mudancas, [{ semana: S[0], campeao: 'sofa', leo: 0, fran: 40, sofa: 70 }]);
});

test('semana sem pontos não tem campeão', () => {
  const dias = S.slice(0, 6).flatMap((d) => [reg('leo', d, 'viagem'), reg('fran', d, 'viagem')]);
  assert.equal(calc(as('2027-03-15'), dias).mudancas[0].campeao, null);
});

test('títulos antigos ficam guardados mesmo sem os registros', () => {
  const titulos = [{ semana: '2026-01-05', campeao: 'leo' }, { semana: '2027-03-01', campeao: 'fran', leo: 0, fran: 10, sofa: 0 }];
  const e = calc(as(S[0]), [reg('fran', '2027-03-02')], { titulos, login: { leo: null, fran: null } });
  assert.deepEqual(e.estado.titulos.contagem, { leo: 1, fran: 1, sofa: 0 });
});

test('virada de mês: contador do mês reinicia, faltas da semana continuam', () => {
  // Quinta 2027-04-01; segunda foi 29/03.
  const e = calc(as('2027-04-02'), [], { login: '2027-03-29' });
  assert.equal(de(e, 'leo').faltas, 4);
  assert.equal(e.estado.mes.leo, 1);
});

test('doente e viagem justificam sem tirar pontos', () => {
  const e = calc(as(S[3]), [reg('leo', S[0]), reg('leo', S[1], 'doente'), reg('leo', S[2], 'viagem')]);
  assert.equal(de(e, 'leo').pontos, 10);
  assert.equal(de(e, 'leo').faltas, 0);
  assert.deepEqual(e.estado.dias.leo.slice(0, 3), ['treino', 'doente', 'viagem']);
});

test('preguiça não justifica: vira falta depois da meia-noite', () => {
  const dias = [reg('leo', S[0]), reg('leo', S[1], 'preguica')];
  let e = calc(as(S[1], '23:59'), dias);
  assert.equal(de(e, 'leo').faltas, 0);
  assert.equal(e.estado.dias.leo[1], 'preguica');
  assert.ok(F.PREGUICA.some((f) => F.preencher(f, 'leo') === e.estado.manchete.texto));
  e = calc(as(S[2], '00:00'), dias);
  assert.equal(de(e, 'leo').faltas, 1);
  assert.equal(de(e, 'leo').pontos, 0);
  assert.equal(e.estado.dias.leo[1], 'falta');
  assert.deepEqual(e.estado.desafiaveis, ['leo', 'fran']);
});

test('nada antes do primeiro login conta como falta', () => {
  const e = calc(as(S[4]), [], { login: { leo: S[3], fran: null } });
  assert.equal(de(e, 'leo').faltas, 1);
  assert.equal(de(e, 'fran').faltas, 0);
  assert.deepEqual(e.estado.dias.fran.slice(0, 4), Array(4).fill('futuro'));
});

test('empates: pessoa antes do Sofá; faltas no mês; quem treinou por último', () => {
  // Fran 10, Sofá 10 (uma falta do Leo), Leo 0.
  let e = calc(as(S[1]), [reg('fran', S[0])]);
  assert.deepEqual(e.estado.podio.map((p) => p.id), ['fran', 'sofa', 'leo']);
  // Leo e Fran com 0: Leo tem mais faltas no mês (semana anterior).
  e = calc(as(S[0]), S.slice(0, 6).map((d) => reg('fran', somar(d, -7))), { login: '2027-03-01' });
  assert.deepEqual(e.estado.podio.map((p) => p.id), ['fran', 'leo', 'sofa']);
  // Tudo igual: vale o treino mais recente, até no mesmo dia.
  e = calc(as(S[0]), [reg('leo', S[0], 'treino', '07:00'), reg('fran', S[0], 'treino', '09:00')]);
  assert.equal(e.estado.podio[0].id, 'fran');
  e = calc(as(S[0]), [reg('leo', S[0], 'treino', '11:00'), reg('fran', S[0], 'treino', '09:00')]);
  assert.equal(e.estado.podio[0].id, 'leo');
});

test('meta semanal: só conta quando a meta não dá mais para alcançar', () => {
  const configuracoes = [{ desde: S[0], modo: 'meta', meta: 4 }];
  assert.equal(de(calc(as(S[2]), [], { configuracoes }), 'leo').faltas, 0); // seg e ter: folgas
  assert.equal(de(calc(as(S[3]), [], { configuracoes }), 'leo').faltas, 1);
  assert.equal(de(calc(as(S[6]), [], { configuracoes }), 'leo').faltas, 4);
  const e = calc(as(S[6]), S.slice(0, 4).map((d) => reg('leo', d)), { configuracoes });
  assert.equal(de(e, 'leo').faltas, 0);
  // Doente depois das folgas não vira falta.
  assert.equal(de(calc(as(S[3]), [reg('leo', S[2], 'doente')], { configuracoes }), 'leo').faltas, 0);
});

test('trocar o modo não muda o resultado de semanas passadas', () => {
  const configuracoes = [{ desde: '2027-03-15', modo: 'meta', meta: 1 }];
  const e = calc(as('2027-03-16'), [], { configuracoes });
  assert.equal(e.estado.mes.leo, 6);
});

test('desafio cumprido devolve 10 pontos, tira 10 do Sofá e mantém o X', () => {
  const fran = S.map((d) => reg('fran', d));
  const e = calc(as(S[2]), [...fran.slice(0, 3), reg('leo', S[1]), reg('leo', S[2])], { desafios: [desafio()] });
  assert.equal(e.estado.desafios[0].situacao, 'cumprido');
  assert.equal(de(e, 'leo').pontos, 30);
  assert.equal(de(e, 'sofa').pontos, 0);
  assert.equal(de(e, 'leo').faltas, 1);
  assert.equal(e.estado.botao.ativo, false);
});

test('desafio: ativo no prazo, vencido depois, e a mesma falta não repete', () => {
  let e = calc(as(S[1]), [reg('leo', S[1])], { desafios: [desafio()] });
  assert.equal(e.estado.botao.texto, 'Leo: treinar amanhã ou lavar a louça');
  e = calc(as(S[2]), [reg('leo', S[1])], { desafios: [desafio()] });
  assert.equal(e.estado.botao.texto, 'Leo: treinar hoje ou lavar a louça');
  e = calc(as(S[3]), [reg('leo', S[1])], { desafios: [desafio()] });
  assert.equal(e.estado.desafios[0].situacao, 'vencido');
  assert.equal(e.estado.faltas_desafiaveis.leo, S[2]);
});

test('desafio: dia justificado e domingo não gastam o prazo; falta corrigida anula', () => {
  let e = calc(as(S[3]), [reg('leo', S[2], 'doente')], { desafios: [desafio()] });
  assert.equal(e.estado.desafios[0].situacao, 'ativo');
  e = calc(as(S[6]), [], { desafios: [desafio({ criado_dia: S[5], data_falta: S[4] })] });
  assert.equal(e.estado.desafios[0].prazo, '2027-03-15');
  e = calc(as(S[2]), [reg('leo', S[0], 'doente'), reg('leo', S[1]), reg('leo', S[2])], { desafios: [desafio()] });
  assert.equal(de(e, 'leo').pontos, 20);
});

test('desafio de sábado cumprido na segunda pontua na semana nova', () => {
  const dias = [reg('leo', '2027-03-15')];
  const e = calc(as('2027-03-15'), dias, { desafios: [desafio({ criado_dia: S[6], data_falta: S[5] })] });
  assert.equal(de(e, 'leo').pontos, 20);
  assert.equal(e.mudancas[0].leo, 0);
});

test('manchete: vermelha com falta, verde sem falta e campeão no domingo', () => {
  assert.equal(calc(as(S[0])).estado.manchete.falta, false);
  assert.equal(calc(as(S[1]), [reg('fran', S[0])]).estado.manchete.falta, true);
  const e = calc(as(S[6]), S.slice(0, 6).map((d) => reg('fran', d)));
  assert.equal(de(e, 'sofa').pontos, 60); // empate: a Fran fica na frente
  assert.ok(F.CAMPEAO.some((f) => F.preencher(f, 'fran') === e.estado.manchete.texto));
});

test('frases: pelo menos 20 por situação, curtas e diferentes a cada dia', () => {
  for (const lista of [F.SOFA_PASSOU, F.FALTOU, F.SEM_FALTA]) {
    assert.ok(lista.length >= 20);
    assert.equal(new Set(lista).size, lista.length);
  }
  for (const f of Object.entries(F).filter(([, v]) => Array.isArray(v)).flatMap(([, v]) => v)) {
    for (const id of ['leo', 'fran']) {
      const t = F.preencher(f, id, 6);
      assert.ok(t.length <= 37, t);
      assert.ok(!/[{}]/.test(t), t);
    }
  }
  let antes = '';
  for (let d = S[0]; d < '2027-09-01'; d = somar(d, 1)) {
    const t = calc(as(d), [], { login: null }).estado.manchete.texto;
    assert.notEqual(t, antes);
    antes = t;
  }
});
