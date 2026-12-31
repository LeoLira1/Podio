// Gera app/lib/demo_escalada.dart: exemplos da Escalada calculados pela mesma
// conta da API, para a demonstração nunca ter uma regra própria.
//   node api/scripts/escalada_demo.mjs
import { writeFileSync } from 'node:fs';
import { PESSOAS } from '../src/participantes.js';
import { descanso } from '../src/datas.js';
import { calcularEscalada } from '../src/regras.js';

const MES = '2027-01';
const data = (d) => `${MES}-${String(d).padStart(2, '0')}`;
const as = (d) => Date.parse(`${data(d)}T20:00:00-03:00`);
const premios = [[4, 'Escolher o filme'], [8, 'Café na cama'], [12, 'Folga da louça'], [16, 'Prêmio à escolha']].map(([degrau, texto]) => ({ degrau, texto }));

/** Dias que não são treino. Descanso (o dia 1 é feriado) só aparece quando teve estrela. */
const casos = {
  exemplo: {
    leo: { 7: 'falta', 8: 'falta', 13: 'falta', 20: 'falta', 27: 'falta', 15: 'doente', 9: 'treino', 23: 'treino' },
    fran: { 12: 'falta', 21: 'falta', 5: 'viagem', 25: 'viagem' },
    flavio: { 6: 'falta', 14: 'falta', 22: 'falta', 18: 'viagem', 19: 'viagem', 16: 'treino' },
  },
  // A Fran vinha um degrau atrás do Leo; treina dois dias e passa na frente.
  virada: {
    leo: { 7: 'falta', 13: 'falta', 14: 'viagem', 15: 'doente', 20: 'falta', 27: 'viagem', 28: 'viagem', 9: 'treino' },
    fran: { 5: 'viagem', 6: 'viagem', 12: 'falta', 14: 'doente', 19: 'falta', 21: 'viagem', 16: 'treino' },
    flavio: { 6: 'falta', 11: 'viagem', 14: 'falta', 18: 'viagem', 19: 'viagem', 22: 'falta', 26: 'viagem', 27: 'doente', 28: 'viagem' },
    antes: 26,
  },
  fran: vitoria('fran'),
  leo: vitoria('leo'),
  flavio: vitoria('flavio'),
  tres: {
    leo: { 7: 'falta', 13: 'falta', 22: 'viagem', 9: 'treino' },
    fran: { 12: 'falta', 21: 'viagem', 25: 'viagem', 23: 'treino' },
    flavio: { 6: 'viagem', 14: 'falta', 20: 'viagem', 1: 'treino' },
  },
  sofa: {
    leo: { 6: 'falta', 11: 'falta', 13: 'falta', 21: 'falta', 25: 'falta', 28: 'falta' },
    fran: { 4: 'falta', 12: 'falta', 14: 'falta', 22: 'falta', 26: 'falta' },
    flavio: { 5: 'falta', 7: 'falta', 15: 'falta', 19: 'falta', 27: 'falta' },
    ate: 29, // a falta do dia 28 só conta depois da meia-noite
  },
};

/** [quem] chega ao topo no último dia; os outros dois ficam para trás. */
function vitoria(quem) {
  const atras = [
    { 7: 'falta', 8: 'falta', 13: 'falta', 15: 'doente', 20: 'falta', 9: 'treino' },
    { 6: 'falta', 12: 'falta', 21: 'falta', 27: 'viagem', 16: 'treino' },
  ];
  return Object.fromEntries(PESSOAS.map((p) => [p, p === quem ? { 5: 'viagem', 11: 'viagem', 19: 'falta', 23: 'treino' } : atras.shift()]));
}

function calcular(caso, hoje, ultimo) {
  const dias = [];
  for (const pessoa of PESSOAS) {
    for (let d = 1; d <= ultimo; d++) {
      const tipo = caso[pessoa][d] ?? (descanso(data(d)) ? null : 'treino');
      if (tipo && tipo !== 'falta') dias.push({ pessoa, data: data(d), tipo });
    }
  }
  return calcularEscalada({ pessoas: PESSOAS.map((id) => ({ id, primeiro_login: data(1) })), dias, desafios: [], configuracoes: [], premios }, MES, as(hoje));
}

const saida = Object.entries(casos).map(([nome, caso]) => {
  // "Antes" é o instante anterior ao último acontecimento.
  const hoje = caso.ate ?? 28;
  const [antes, depois] = [calcular(caso, caso.antes ? caso.antes + 1 : 28, caso.antes ?? 27), calcular(caso, hoje, 28)];
  console.log(nome, antes.degraus, '->', depois.degraus, depois.vencedor, depois.venceu_em, 'estrelas', depois.estrelas);
  return `  '${nome}': (\n    r'''${JSON.stringify(antes)}''',\n    r'''${JSON.stringify(depois)}''',\n  ),`;
});
writeFileSync(new URL('../../app/lib/demo_escalada.dart', import.meta.url), `// Gerado por api/scripts/escalada_demo.mjs, com a conta da API. Não editar à mão.\n\n/// Cada exemplo tem o mês antes e depois do último acontecimento.\nconst escaladasDemo = {\n${saida.join('\n')}\n};\n`);
