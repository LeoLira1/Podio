import test from 'node:test';
import assert from 'node:assert/strict';
import { calcularEstado, calcularCalendario, calcularEscalada } from '../src/regras.js';
import * as F from '../src/frases.js';
import { somar, fimDoMes, descanso, feriado, intervalo } from '../src/datas.js';
import { chaves } from '../src/participantes.js';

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

/** Roda um teste com os desafios ligados: o código deles continua guardado. */
const comDesafios = (nome, f) => test(nome, () => { chaves.desafios = true; try { f(); } finally { chaves.desafios = false; } });

const cal = (mes, agora, dias = [], extra = {}) => {
  const { login = S[0], ...resto } = extra;
  return calcularCalendario({ pessoas: ['leo', 'fran'].map((id) => ({ id, primeiro_login: login })), dias, desafios: [], configuracoes: [], ...resto }, mes, agora);
};

test('calendário: meses de 28 a 31 dias e virada de ano', () => {
  assert.deepEqual(['2027-02', '2028-02', '2027-04', '2026-12'].map(fimDoMes), ['2027-02-28', '2028-02-29', '2027-04-30', '2026-12-31']);
  // A semana de 28/12 a 03/01 fica dividida entre os dois anos.
  const o = { login: '2026-12-28' };
  const [dez, jan] = ['2026-12', '2027-01'].map((m) => cal(m, as('2027-01-04'), [], o));
  // 01/01 é feriado: só dezembro tem faltas.
  assert.deepEqual([dez.faltas.leo, jan.faltas.leo, jan.primeiro, jan.atual], [4, 0, '2026-12', '2027-01']);
});

test('calendário: futuro, hoje sem marcação e antes do primeiro uso ficam abertos; fim de semana é descanso', () => {
  const c = cal('2027-03', as(S[2]), [reg('leo', S[1], 'doente')]);
  const de = (d) => c.dias[Number(d.slice(8)) - 1].leo;
  assert.deepEqual(['2027-03-07', S[0], S[1], S[2], S[3], S[6]].map(de), ['folga', 'falta', 'doente', 'futuro', 'futuro', 'folga']);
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
  assert.equal(calc(as(S[2])).estado.manchete.texto.includes('velhinhos'), false);
  for (const d of [S[3], S[5], S[6]]) assert.equal(calc(as(d)).estado.manchete.texto, 'O sofá venceu os dois velhinhos!');
});

test('treino vale +10 e falta vale -10 para a pessoa e +10 para o Sofá', () => {
  const e = calc(as(S[3]), [reg('leo', S[0]), reg('leo', S[1]), ...S.slice(0, 3).map((d) => reg('fran', d))]);
  assert.equal(de(e, 'leo').pontos, 10);
  assert.equal(de(e, 'fran').pontos, 30);
  assert.equal(de(e, 'sofa').pontos, 10);
  assert.deepEqual(e.estado.dias.leo, ['treino', 'treino', 'falta', 'futuro', 'futuro', 'folga', 'folga']);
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

test('fim de semana é descanso; treinar nele dá só uma estrela', () => {
  const dias = S.slice(0, 5).flatMap((d) => [reg('leo', d), reg('fran', d)]);
  const e = calc(as(S[6], '23:59'), [...dias, reg('leo', S[5], 'preguica'), reg('fran', S[5]), reg('fran', S[6])]);
  assert.deepEqual(e.estado.dias.fran.slice(5), ['bonus', 'bonus']);
  assert.equal(e.estado.dias.leo[5], 'folga');
  assert.equal(de(e, 'sofa').pontos, 0);
  assert.equal(de(e, 'leo').faltas, 0);
  assert.equal(de(e, 'fran').pontos, 50);
  // As estrelas não desempatam.
  assert.deepEqual([de(e, 'leo').colocacao, de(e, 'fran').colocacao], [1, 1]);
  assert.equal(e.estado.dias.leo[6], 'folga');
});

test('segunda zera os pontos e guarda o título e as faltas do mês', () => {
  const dias = S.slice(0, 5).map((d) => reg('fran', d));
  const e = calc(as('2027-03-15'), dias);
  assert.deepEqual(e.estado.podio.map((p) => p.pontos), [0, 0, 0]);
  assert.deepEqual(e.estado.mes, { leo: 5, fran: 0 });
  assert.deepEqual(e.estado.titulos.contagem, { leo: 0, fran: 1, sofa: 0 });
  assert.deepEqual(e.mudancas, [{ semana: S[0], campeao: 'fran', leo: 0, fran: 50, sofa: 50 }]);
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

comDesafios('preguiça não justifica: vira falta depois da meia-noite', () => {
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

test('empates: Leo e Fran juntos; pessoa antes do Sofá', () => {
  const lugares = (e) => e.estado.podio.map((p) => [p.id, p.colocacao]);
  // Fran 10, Sofá 10 (uma falta do Leo), Leo 0.
  let e = calc(as(S[1]), [reg('fran', S[0])]);
  assert.deepEqual(lugares(e), [['fran', 1], ['sofa', 2], ['leo', 3]]);
  // Nem as faltas do mês nem o treino mais recente desempatam.
  e = calc(as(S[0]), [reg('leo', S[0], 'treino', '07:00'), reg('fran', S[0], 'treino', '09:00'), ...S.slice(0, 5).map((d) => reg('fran', somar(d, -7)))], { login: '2027-03-01' });
  assert.deepEqual(lugares(e), [['leo', 1], ['fran', 1], ['sofa', 3]]);
  // Os dois faltaram: o Sofá fica na frente e os dois dividem o 2º lugar.
  e = calc(as(S[1]));
  assert.deepEqual(lugares(e), [['sofa', 1], ['leo', 2], ['fran', 2]]);
  // Todos zerados: a pessoa continua na frente do Sofá.
  assert.deepEqual(lugares(calc(as(S[0]))), [['leo', 1], ['fran', 1], ['sofa', 3]]);
});

test('semana empatada: título para os dois e manchete de domingo', () => {
  const dias = S.slice(0, 5).flatMap((d) => [reg('leo', d), reg('fran', d)]);
  assert.ok(F.CAMPEOES.map((f) => F.preencherGrupo(f, ['leo', 'fran'])).includes(calc(as(S[6]), dias).estado.manchete.texto));
  const e = calc(as('2027-03-15'), dias);
  assert.equal(e.mudancas[0].campeao, 'leo+fran');
  assert.deepEqual(e.estado.titulos.contagem, { leo: 1, fran: 1, sofa: 0 });
  // Empatados atrás do Sofá não ganham.
  assert.equal(calc(as('2027-03-15'), dias.slice(0, 4)).mudancas[0].campeao, 'sofa');
});

test('sexta sem marcação vira falta; sábado e domingo nunca viram falta nem ponto', () => {
  const dias = S.slice(0, 4).map((d) => reg('leo', d));
  assert.equal(de(calc(as(S[4], '23:59'), dias), 'leo').faltas, 0);
  for (const d of [S[5], S[6]]) {
    const e = calc(as(d, '23:59'), [...dias, reg('leo', d, 'preguica'), reg('fran', d)]);
    assert.deepEqual([de(e, 'leo').faltas, e.estado.dias.leo[4], de(e, 'leo').pontos, de(e, 'fran').pontos, de(e, 'sofa').pontos], [1, 'falta', 30, 0, 60]);
    assert.ok(!F.PREGUICA.some((f) => F.preencher(f, 'leo') === e.estado.manchete.texto));
  }
  const c = cal('2027-03', as('2027-03-31'), [reg('fran', S[5])]);
  const fds = c.dias.filter((d) => new Date(d.data).getUTCDay() % 6 === 0);
  assert.equal(fds.length, 8);
  assert.ok(fds.every((d) => d.leo === 'folga' && d.fran === (d.data === S[5] ? 'bonus' : 'folga')));
  assert.deepEqual([c.treinos.fran, c.estrelas.fran, c.estrelas.leo], [0, 1, 0]);
});

test('a semana de 21/12/2026 não tem falta; a partir de 28/12 tem', () => {
  const dias = [reg('leo', '2026-12-22', 'preguica'), reg('leo', '2026-12-24')];
  const o = { login: '2026-12-21', configuracoes: [{ desde: '2026-12-21', modo: 'meta', meta: 4 }, { desde: '2026-12-28', modo: 'diario', meta: 4 }] };
  const e = calc(as('2026-12-27'), dias, o);
  assert.deepEqual([de(e, 'leo').faltas, de(e, 'fran').faltas, de(e, 'sofa').pontos, e.estado.dias.leo[1]], [0, 0, 0, 'preguica']);
  assert.equal(calc(as('2026-12-28'), dias, o).estado.mes.leo, 0);
  assert.equal(calc(as('2026-12-29'), dias, o).estado.mes.leo, 1);
});

comDesafios('desafio que atravessa o fim de semana', () => {
  // Lançado na sexta, no sábado ou no domingo: vale para a segunda.
  for (const criado_dia of [S[4], S[5], S[6]]) {
    const o = { desafios: [desafio({ criado_dia, data_falta: S[3] })] };
    let e = calc(as(criado_dia), [], o);
    assert.deepEqual([e.estado.desafios[0].prazo, e.estado.botao.texto], ['2027-03-15', 'Leo: treinar na segunda ou lavar a louça']);
    // Treinar no fim de semana não cumpre.
    e = calc(as('2027-03-15'), [reg('leo', S[5]), reg('leo', S[6])], o);
    assert.deepEqual([e.estado.desafios[0].situacao, e.estado.botao.texto], ['ativo', 'Leo: treinar hoje ou lavar a louça']);
    e = calc(as('2027-03-16'), [reg('leo', '2027-03-15')], o);
    assert.deepEqual([e.estado.desafios[0].situacao, e.estado.desafios[0].desafio], ['cumprido', 'treinar na segunda']);
  }
  // Dois dias seguidos a partir de quinta: sexta e segunda.
  const o = { desafios: [desafio({ criado_dia: S[3], data_falta: S[2], dias: 2, treinos: 2, desafio: 'treinar 2 dias seguidos' })] };
  assert.equal(calc(as('2027-03-15'), [reg('leo', S[4])], o).estado.desafios[0].prazo, '2027-03-15');
  assert.equal(calc(as('2027-03-15'), [reg('leo', S[4]), reg('leo', '2027-03-15')], o).estado.desafios[0].situacao, 'cumprido');
});

test('meta semanal: só conta quando a meta não dá mais para alcançar', () => {
  const configuracoes = [{ desde: S[0], modo: 'meta', meta: 4 }];
  assert.equal(de(calc(as(S[1]), [], { configuracoes }), 'leo').faltas, 0); // seg: folga
  assert.equal(de(calc(as(S[2]), [], { configuracoes }), 'leo').faltas, 1);
  assert.equal(de(calc(as(S[6]), [], { configuracoes }), 'leo').faltas, 4);
  const e = calc(as(S[6]), S.slice(0, 4).map((d) => reg('leo', d)), { configuracoes });
  assert.equal(de(e, 'leo').faltas, 0);
  // Doente depois das folgas não vira falta.
  assert.equal(de(calc(as(S[2]), [reg('leo', S[1], 'doente')], { configuracoes }), 'leo').faltas, 0);
});

test('trocar o modo não muda o resultado de semanas passadas', () => {
  const configuracoes = [{ desde: '2027-03-15', modo: 'meta', meta: 1 }];
  const e = calc(as('2027-03-16'), [], { configuracoes });
  assert.equal(e.estado.mes.leo, 5);
});

comDesafios('desafio cumprido devolve 10 pontos, tira 10 do Sofá e mantém o X', () => {
  const fran = S.map((d) => reg('fran', d));
  const e = calc(as(S[2]), [...fran.slice(0, 3), reg('leo', S[1]), reg('leo', S[2])], { desafios: [desafio()] });
  assert.equal(e.estado.desafios[0].situacao, 'cumprido');
  assert.equal(de(e, 'leo').pontos, 30);
  assert.equal(de(e, 'sofa').pontos, 0);
  assert.equal(de(e, 'leo').faltas, 1);
  assert.equal(e.estado.botao.ativo, false);
});

comDesafios('desafio: ativo no prazo, vencido depois, e a mesma falta não repete', () => {
  let e = calc(as(S[1]), [reg('leo', S[1])], { desafios: [desafio()] });
  assert.equal(e.estado.botao.texto, 'Leo: treinar amanhã ou lavar a louça');
  e = calc(as(S[2]), [reg('leo', S[1])], { desafios: [desafio()] });
  assert.equal(e.estado.botao.texto, 'Leo: treinar hoje ou lavar a louça');
  e = calc(as(S[3]), [reg('leo', S[1])], { desafios: [desafio()] });
  assert.equal(e.estado.desafios[0].situacao, 'vencido');
  assert.equal(e.estado.faltas_desafiaveis.leo, S[2]);
});

comDesafios('desafio: dia justificado e domingo não gastam o prazo; falta corrigida anula', () => {
  let e = calc(as(S[3]), [reg('leo', S[2], 'doente')], { desafios: [desafio()] });
  assert.equal(e.estado.desafios[0].situacao, 'ativo');
  e = calc(as(S[6]), [], { desafios: [desafio({ criado_dia: S[5], data_falta: S[4] })] });
  assert.equal(e.estado.desafios[0].prazo, '2027-03-15');
  e = calc(as(S[2]), [reg('leo', S[0], 'doente'), reg('leo', S[1]), reg('leo', S[2])], { desafios: [desafio()] });
  assert.equal(de(e, 'leo').pontos, 20);
});

comDesafios('desafio de sábado cumprido na segunda pontua na semana nova', () => {
  const dias = [reg('leo', '2027-03-15')];
  const e = calc(as('2027-03-15'), dias, { desafios: [desafio({ criado_dia: S[6], data_falta: S[5] })] });
  assert.equal(de(e, 'leo').pontos, 20);
  assert.equal(e.mudancas[0].leo, 0);
});

test('manchete: vermelha com falta, verde sem falta e campeão no domingo', () => {
  assert.equal(calc(as(S[0])).estado.manchete.falta, false);
  assert.equal(calc(as(S[1]), [reg('fran', S[0])]).estado.manchete.falta, true);
  const e = calc(as(S[6]), S.slice(0, 5).map((d) => reg('fran', d)));
  assert.equal(de(e, 'sofa').pontos, 50); // empate: a Fran fica na frente
  assert.ok(F.CAMPEAO.some((f) => F.preencher(f, 'fran') === e.estado.manchete.texto));
});

test('frases: pelo menos 20 por situação, curtas e diferentes a cada dia', () => {
  for (const lista of [F.SOFA_PASSOU, F.FALTOU, F.SEM_FALTA]) {
    assert.ok(lista.length >= 20);
    assert.equal(new Set(lista).size, lista.length);
  }
  const lista = Object.entries(F).filter(([, v]) => Array.isArray(v)).flatMap(([, v]) => v).concat(F.VELHINHOS);
  const usos = [];
  for (const f of lista) {
    const grupo = /\{(Ns|de Ns|Nomes|os dois|Os dois|dois|Dois|Dupla|Dupla falta|esta dupla)\}/.test(f);
    if (!grupo) usos.push(...['leo', 'fran', 'flavio'].map((id) => F.preencher(f, id, 6)));
    else for (const ids of [['leo', 'fran'], ['fran', 'flavio'], ['leo', 'fran', 'flavio']]) usos.push(F.preencherGrupo(f, ids));
  }
  for (const t of usos) {
    {
      assert.ok(t.length <= (t.includes('Flávio') ? 40 : 37), t);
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

// ------------------------------------------------------------- Escalada

const esc = (mes, agora, dias = [], extra = {}) => {
  const { login = `${mes}-01`, ...resto } = extra;
  return calcularEscalada({ pessoas: ['leo', 'fran'].map((id) => ({ id, primeiro_login: login })), dias, desafios: [], configuracoes: [], ...resto }, mes, agora);
};
const uteis = (mes) => Array.from({ length: Number(fimDoMes(mes).slice(8)) }, (_, i) => `${mes}-${String(i + 1).padStart(2, '0')}`).filter((d) => new Date(d).getUTCDay() % 6);
const treinou = (p, ds) => ds.map((d) => reg(p, d));

comDesafios('escalada: treino sobe 1, falta sobe o Sofá, desafio cumprido sobe 1 extra, resto não mexe', () => {
  const dias = [reg('leo', '2027-03-01'), reg('leo', '2027-03-03'), reg('leo', '2027-03-04', 'doente'), reg('leo', '2027-03-05', 'viagem'), reg('leo', '2027-03-06'), ...treinou('fran', uteis('2027-03').slice(0, 5))];
  const e = esc('2027-03', as('2027-03-07'), dias, { desafios: [desafio({ data_falta: '2027-03-02', criado_dia: '2027-03-02' })] });
  assert.deepEqual(e.degraus, { leo: 3, fran: 5, sofa: 1 });
  assert.deepEqual(e.dias[2].cumpridos, ['leo']);
  assert.deepEqual(e.dias[1].desafios, [{ desafiante: 'fran', desafiado: 'leo', desafio: 'treinar amanhã' }]);
  assert.deepEqual([e.estrelas, e.alcancados], [{ leo: 1, fran: 0 }, { leo: [], fran: [4] }]);
  assert.equal(e.vencedor, null);
  assert.deepEqual(e.dias.at(-1).degraus, e.degraus); // dias futuros não mexem em ninguém
});

test('escalada: os números são os mesmos do calendário e do pódio, todo dia', () => {
  const dias = uteis('2027-04').flatMap((d, i) => [i % 3 && reg('leo', d), i % 4 !== 1 && reg('fran', d, i % 5 ? 'treino' : 'viagem')]).filter(Boolean).concat(reg('leo', '2027-04-10'));
  for (const modo of ['diario', 'meta']) {
    const o = { login: '2027-04-01', configuracoes: [{ desde: '2027-03-29', modo, meta: 4 }] };
    for (let d = '2027-04-01'; d <= '2027-05-02'; d = somar(d, 1)) {
      const ate = dias.filter((x) => x.data <= d);
      const [e, c] = [esc('2027-04', as(d), ate, o), cal('2027-04', as(d), ate, o)];
      assert.deepEqual([e.degraus.leo, e.degraus.fran, e.degraus.sofa], [Math.min(16, c.treinos.leo), Math.min(16, c.treinos.fran), Math.min(16, c.faltas.leo + c.faltas.fran)], `${modo} ${d}`);
      assert.deepEqual([e.estrelas, e.dias.map((x) => x.leo)], [c.estrelas, c.dias.map((x) => x.leo)]);
      if (d < '2027-05') assert.deepEqual(calc(as(d), ate, o).estado.mes, c.faltas);
    }
  }
});

test('escalada: vence quem chega primeiro ao topo, e isso não muda depois', () => {
  const u = uteis('2027-03');
  const leo = treinou('leo', u.slice(0, 16)), fran = treinou('fran', [...u.slice(0, 5), ...u.slice(6, 20)]);
  let e = esc('2027-03', as('2027-03-31'), [...leo, ...fran]);
  assert.deepEqual([e.vencedor, e.venceu_em, e.degraus.leo, e.degraus.fran], ['leo', u[15], 16, 16]);
  // No mesmo dia: vencem juntos.
  e = esc('2027-03', as(u[15]), [...leo, ...treinou('fran', u.slice(0, 16))]);
  assert.deepEqual([e.vencedor, e.venceu_em], ['leo+fran', u[15]]);
  // Corrigir um dia recalcula.
  e = esc('2027-03', as(u[15]), [...leo.slice(1), ...treinou('fran', u.slice(0, 10))]);
  assert.deepEqual([e.vencedor, e.degraus.leo], [null, 15]);
  // Os dois faltando, o Sofá sobe 2 por dia. Chegando junto, a pessoa ganha.
  e = esc('2027-03', as(somar(u[8], 0)), []);
  assert.deepEqual([e.vencedor, e.degraus.sofa], ['sofa', 16]);
  const junto = [reg('leo', u[0]), ...treinou('leo', u.slice(1, 16))];
  e = esc('2027-03', as('2027-03-31'), junto);
  assert.deepEqual([e.vencedor, e.dias.find((d) => d.data === u[15]).degraus], ['leo', { leo: 16, fran: 0, sofa: 16 }]);
});

test('escalada: ninguém no topo, vence o mais alto no fim do mês', () => {
  const u = uteis('2027-03');
  const viagem = (p, ds) => ds.map((d) => reg(p, d, 'viagem'));
  const de = (l, f, hoje) => esc('2027-03', as(hoje), [...treinou('leo', u.slice(0, l)), ...viagem('leo', u.slice(l)), ...treinou('fran', u.slice(0, f)), ...viagem('fran', u.slice(f))]);
  assert.equal(de(5, 3, '2027-03-31').vencedor, null);
  assert.deepEqual([de(5, 3, '2027-04-01').vencedor, de(5, 3, '2027-04-01').venceu_em], ['leo', '2027-03-31']);
  assert.equal(de(4, 4, '2027-04-01').vencedor, 'leo+fran');
  assert.equal(de(0, 0, '2027-04-01').vencedor, null);
  // 3 treinos e 3 faltas do Leo: empate com o Sofá, a pessoa fica na frente.
  const e = esc('2027-03', as('2027-04-01'), [...treinou('leo', u.slice(0, 3)), ...viagem('leo', u.slice(6)), ...viagem('fran', u)]);
  assert.deepEqual([e.degraus, e.vencedor], [{ leo: 3, fran: 0, sofa: 3 }, 'leo']);
});

test('escalada: dezembro de 2026 é aquecimento; cada mês começa do zero, com virada de ano', () => {
  const dias = [...treinou('leo', uteis('2026-12')), ...treinou('leo', uteis('2027-01').slice(0, 2)), reg('fran', '2027-01-01')];
  const o = { login: '2026-12-01' };
  const dez = esc('2026-12', as('2027-01-05'), dias, o);
  assert.deepEqual([dez.aquecimento, dez.vencedor, dez.degraus.leo], [true, null, 16]);
  const jan = esc('2027-01', as('2027-01-04'), dias, o);
  // uteis() inclui 01/01, que é feriado: não sobe ninguém.
  assert.deepEqual([jan.aquecimento, jan.degraus, jan.estrelas], [false, { leo: 1, fran: 0, sofa: 0 }, { leo: 1, fran: 1 }]);
  assert.deepEqual(calc(as('2027-01-05'), dias, { login: '2026-12-01' }).mudancasMes, []);
  // Meses de 4, 5 e 6 semanas.
  for (const [mes, n] of [['2027-02', 28], ['2027-01', 31], ['2027-05', 31]]) assert.equal(esc(mes, as(`${mes}-20`)).dias.length, n);
});

test('escalada: velhinho com 3 faltas na semana, até o domingo', () => {
  const e = esc('2027-03', as('2027-03-31'), [], {});
  assert.deepEqual([S[1], S[2], S[6], '2027-03-15'].map((d) => e.dias[Number(d.slice(8)) - 1].velhinhos), [[], ['leo', 'fran'], ['leo', 'fran'], []]);
});

test('vencedor do mês entra em Títulos e muda se um dia for corrigido', () => {
  const u = uteis('2027-03');
  const dias = [...treinou('leo', u), ...treinou('fran', u.slice(0, 10))];
  const o = { login: '2027-03-01' };
  assert.deepEqual(calc(as('2027-03-10'), dias.filter((d) => d.data < '2027-03-11'), o).estado.titulos.meses, []);
  assert.equal(calc(as('2027-03-31'), dias, o).estado.titulos.meses[0].vencedor, 'leo'); // chegou ao topo
  // 26/03 é feriado: a Fran tem 12 faltas, não 13.
  const e = calc(as('2027-04-02'), dias, o);
  assert.deepEqual(e.mudancasMes, [{ mes: '2027-03', vencedor: 'leo', leo: 16, fran: 10, sofa: 12 }]);
  assert.deepEqual(calc(as('2027-04-02'), dias, { ...o, escaladas: e.mudancasMes }).mudancasMes, []);
  const c = calc(as('2027-04-02'), [...treinou('leo', u.slice(0, 15)), ...treinou('fran', u.slice(0, 16)), reg('leo', u[15], 'doente')], { ...o, escaladas: e.mudancasMes });
  assert.equal(c.mudancasMes[0].vencedor, 'fran');
});

// ------------------------------------------------- três pessoas

const TODOS = ['leo', 'fran', 'flavio'];
const trio = (agora, dias = [], extra = {}) => calc(agora, dias, { login: undefined, ...extra, pessoas: TODOS.map((id) => ({ id, primeiro_login: extra.flavio && id === 'flavio' ? extra.flavio : S[0] })) });
const lugares = (e) => e.estado.podio.map((p) => [p.id, p.colocacao]);

test('Flávio só entra no jogo depois do primeiro login', () => {
  const pessoas = [...['leo', 'fran'].map((id) => ({ id, primeiro_login: S[0] })), { id: 'flavio', primeiro_login: null }];
  const e = calc(as(S[2]), [], { pessoas }).estado;
  assert.deepEqual([e.pessoas, e.podio.length, Object.keys(e.dias), Object.keys(e.mes)], [['leo', 'fran'], 3, ['leo', 'fran'], ['leo', 'fran']]);
  assert.deepEqual(e, calc(as(S[2])).estado);
  // Entrou na quarta: segunda e terça não são falta, quarta é (na quinta).
  const d = trio(as(S[3]), [], { flavio: S[2] });
  assert.deepEqual([de(d, 'flavio').faltas, d.estado.dias.flavio.slice(0, 5), d.estado.podio.length], [1, ['futuro', 'futuro', 'falta', 'futuro', 'futuro'], 4]);
  assert.equal(de(d, 'sofa').pontos, 70); // 3 do Leo, 3 da Fran e 1 do Flávio
  // Dia de antes do primeiro login não conta nem aparece para corrigir.
  const antes = trio(as(S[2]), [reg('flavio', S[1])], { flavio: S[2] });
  assert.deepEqual([de(antes, 'flavio').pontos, antes.estado.ultimos.flavio.map((x) => x.data)], [0, [S[2]]]);
});

test('semanas e meses anteriores ao Flávio não mudam', () => {
  const agora = as('2027-04-07');
  const sem = calc(agora, [reg('leo', S[0])], { login: '2027-03-01' });
  const com = calc(agora, [reg('leo', S[0])], { pessoas: TODOS.map((id) => ({ id, primeiro_login: id === 'flavio' ? '2027-04-07' : '2027-03-01' })) });
  assert.deepEqual([com.mudancas, com.mudancasMes], [sem.mudancas, sem.mudancasMes]);
  assert.ok(com.mudancasMes.length && !('flavio' in com.mudancasMes[0]) && !('flavio' in com.mudancas[0]));
  // Já gravadas no formato antigo: nada é regravado.
  const antigas = sem.mudancas.map((t) => ({ ...t, campeao: t.campeao === 'leo+fran' ? 'empate' : t.campeao }));
  assert.deepEqual(calc(agora, [reg('leo', S[0])], { login: '2027-03-01', titulos: antigas, escaladas: sem.mudancasMes }).mudancas, []);
});

test('empates de 2 e de 3: dividem o lugar e o próximo pula', () => {
  const t = (...l) => l.map((id) => reg(id, S[0]));
  assert.deepEqual(lugares(trio(as(S[0]), t(...TODOS))), [['leo', 1], ['fran', 1], ['flavio', 1], ['sofa', 4]]);
  assert.deepEqual(lugares(trio(as(S[0]), t('fran', 'flavio'))), [['fran', 1], ['flavio', 1], ['leo', 3], ['sofa', 4]]);
  assert.deepEqual(lugares(trio(as(S[0]), t('flavio'))), [['flavio', 1], ['leo', 2], ['fran', 2], ['sofa', 4]]);
  // Terça: Flávio 10, empatado com o Sofá? Leo e Fran faltaram: Sofá 20.
  assert.deepEqual(lugares(trio(as(S[1]), t('flavio'))), [['sofa', 1], ['flavio', 2], ['leo', 3], ['fran', 3]]);
  // Uma falta só: Leo e Fran com 10, Sofá com 10. As pessoas ficam na frente; Flávio é o 4º.
  assert.deepEqual(lugares(trio(as(S[1]), t('leo', 'fran'))), [['leo', 1], ['fran', 1], ['sofa', 3], ['flavio', 4]]);
});

test('semana e mês empatados guardam quem empatou', () => {
  const dias = (...l) => l.flatMap((id) => S.slice(0, 5).map((d) => reg(id, d)));
  const fim = (...l) => trio(as('2027-03-15'), dias(...l));
  assert.equal(fim('leo', 'flavio').mudancas[0].campeao, 'leo+flavio');
  assert.deepEqual(fim(...TODOS).mudancas[0], { semana: S[0], campeao: 'leo+fran+flavio', leo: 50, fran: 50, flavio: 50, sofa: 0 });
  assert.deepEqual(fim(...TODOS).estado.titulos.contagem, { leo: 1, fran: 1, flavio: 1, sofa: 0 });
  // O valor antigo significa Leo e Fran.
  const velho = calc(as('2027-03-15'), [], { titulos: [{ semana: '2027-01-04', campeao: 'empate', leo: 50, fran: 50, sofa: 0 }, { semana: '2027-03-08', campeao: null, leo: 0, fran: 0, sofa: 0 }] });
  const t = velho.estado.titulos;
  assert.deepEqual([t.contagem.leo, t.contagem.fran, t.semanas.at(-1).campeao], [1, 1, 'leo+fran']);
  // Quem não treinou estava viajando: o Sofá não sobe.
  const mes = (l) => calcularEscalada({ pessoas: TODOS.map((id) => ({ id, primeiro_login: '2027-03-01' })), dias: TODOS.flatMap((id) => uteis('2027-03').slice(0, 16).map((d) => reg(id, d, l.includes(id) ? 'treino' : 'viagem'))), desafios: [], configuracoes: [] }, '2027-03', as('2027-03-23'));
  assert.equal(mes(TODOS).vencedor, 'leo+fran+flavio');
  assert.equal(mes(['fran', 'flavio']).vencedor, 'fran+flavio');
  assert.equal(mes(['flavio']).vencedor, 'flavio');
});

test('os três velhinhos e as frases de grupo', () => {
  assert.equal(trio(as(S[3])).estado.manchete.texto, 'O sofá venceu os três velhinhos!');
  assert.equal(F.preencherGrupo('Empate! A coroa é {de Ns}!', ['fran', 'flavio'], false), 'Empate! A coroa é de Fran e Flávio!');
  assert.equal(F.preencherGrupo('Empate! A coroa é {de Ns}!', TODOS), 'Empate! A coroa é dos três!');
});

// ------------------------------------------------- feriados

test('feriados: lista, Páscoa e início em 2027', () => {
  assert.deepEqual(intervalo('2027-01-01', '2027-12-31').filter(feriado), ['2027-01-01', '2027-03-26', '2027-04-21', '2027-05-01', '2027-09-07', '2027-10-12', '2027-11-02', '2027-11-15', '2027-11-20', '2027-12-25']);
  assert.equal(feriado('2027-03-26'), 'Sexta-feira Santa');
  assert.deepEqual(['2028-04-14', '2029-03-30', '2030-04-19', '2038-04-23'].map(feriado), Array(4).fill('Sexta-feira Santa'));
  assert.deepEqual(['2026-12-25', '2026-11-20', '2027-02-09', '2027-05-27'].map(feriado), [null, null, null, null]);
  assert.ok(descanso('2027-01-01') && descanso('2027-01-02') && !descanso('2026-12-25'));
});

test('01/01/2027: sem marcação não é falta; treino vira só estrela', () => {
  const o = { login: '2026-12-28' };
  let e = calc(as('2027-01-02'), [], o);
  assert.deepEqual([e.estado.dias.leo[4], e.estado.dias.fran[4], de(e, 'leo').faltas, de(e, 'sofa').pontos], ['folga', 'folga', 4, 80]);
  e = calc(as('2027-01-01'), [reg('leo', '2027-01-01'), reg('fran', '2027-01-01', 'preguica')], o);
  assert.deepEqual([e.estado.dias.leo[4], e.estado.dias.fran[4], de(e, 'leo').pontos], ['bonus', 'folga', 0]);
  assert.ok(!F.PREGUICA.some((f) => F.preencher(f, 'fran') === e.estado.manchete.texto));
  const m = esc('2027-01', as('2027-01-04'), [reg('leo', '2027-01-01')], o);
  assert.deepEqual([m.degraus, m.estrelas.leo, m.dias[0].feriado, m.dias[0].descanso], [{ leo: 0, fran: 0, sofa: 0 }, 1, 'Ano-Novo', true]);
  const c = cal('2027-01', as('2027-01-04'), [reg('leo', '2027-01-01')], o);
  assert.deepEqual([c.dias[0].leo, c.dias[0].fran, c.dias[0].feriado, c.dias[1].feriado, c.dias[3].descanso, c.faltas.leo], ['bonus', 'folga', 'Ano-Novo', null, false, 0]);
  assert.equal(e.estado.feriados['2027-03-26'], 'Sexta-feira Santa');
});

test('feriado antes de 2027 continua como era', () => {
  // 25/12/2026 foi uma sexta da semana de teste; a regra não toca em nada antes de 2027.
  const e = calc(as('2026-12-27'), [reg('leo', '2026-12-25')], { login: '2026-12-21' });
  assert.deepEqual([e.estado.dias.leo[4], de(e, 'leo').pontos], ['treino', 10]);
});

test('semana com feriado: a meta nunca passa dos dias que valem', () => {
  // Semana de 22 a 26/03/2027: sexta é feriado, quatro dias valem.
  const q = intervalo('2027-03-22', '2027-03-25');
  const faltas = (meta, treinos) => de(calc(as('2027-03-28'), q.slice(0, treinos).map((d) => reg('leo', d)), { login: '2027-03-22', configuracoes: [{ desde: '2027-03-22', modo: 'meta', meta }] }), 'leo').faltas;
  assert.deepEqual([faltas(5, 4), faltas(4, 4), faltas(5, 3), faltas(3, 3), faltas(3, 0)], [0, 0, 1, 0, 3]);
});

// ------------------------------------------------- desafios escondidos e provocação

test('desafios desligados: somem das telas, mas o que já foi cumprido continua valendo', () => {
  const o = { desafios: [desafio()] };
  const dias = [reg('leo', S[1]), reg('leo', S[2])];
  const e = calc(as(S[3]), dias, o);
  assert.deepEqual([e.estado.desafios, e.estado.desafiaveis, e.estado.botao.ativo], [[], [], false]);
  assert.equal(de(e, 'leo').pontos, 30);
  const m = esc('2027-03', as(S[3]), dias, { ...o, login: S[0] });
  assert.deepEqual([m.degraus.leo, m.dias.flatMap((d) => d.desafios)], [3, []]);
  assert.ok(cal('2027-03', as(S[3]), dias, o).dias.every((d) => !d.desafios.length));
});

test('a provocação nunca mostra conta errada', () => {
  const p = (pts) => F.provocacoes(Object.entries(pts).sort((a, b) => b[1] - a[1]).map(([id, pontos]) => ({ id, pontos })));
  assert.deepEqual(p({ leo: 0, fran: 0, sofa: 0 }), ['Tudo empatado. Quem treina primeiro?']);
  assert.ok(p({ fran: 30, sofa: 20, leo: 10 }).includes('Fran, o Sofá está a 10 pontos de você!'));
  assert.ok(p({ fran: 30, leo: 10, sofa: 0 }).includes('Leo, faltam 20 pontos para alcançar a Fran!'));
  assert.ok(p({ leo: 30, flavio: 30, fran: 10, sofa: 0 }).includes('Fran, faltam 20 pontos para alcançar o Leo e o Flávio!'));
  // Em qualquer situação, o número é a diferença exata entre dois do pódio.
  for (let i = 0; i < 300; i++) {
    const dias = TODOS.flatMap((id, k) => S.slice(0, 5).filter((_, d) => (i >> ((d * 3 + k) % 9)) & 1).map((d) => reg(id, d)));
    for (const d of S) {
      const { podio, botao } = trio(as(d), dias).estado;
      const n = Number(/(\d+) ponto/.exec(botao.texto)?.[1] ?? 0);
      const citados = podio.filter((x) => botao.texto.includes(x.nome)).map((x) => x.pontos);
      if (n) assert.equal(Math.max(...citados) - Math.min(...citados), n, botao.texto);
      else assert.equal(new Set(podio.map((x) => x.pontos)).size, 1, botao.texto);
    }
  }
});
