// Gera app/lib/demo_escalada.dart: exemplos da Escalada calculados pela mesma
// conta da API, para a demonstração nunca ter uma regra própria.
//   node api/scripts/escalada_demo.mjs
import { writeFileSync } from 'node:fs';
import { calcularEscalada } from '../src/regras.js';

const MES = '2027-01';
const data = (d) => `${MES}-${String(d).padStart(2, '0')}`;
const as = (d) => Date.parse(`${data(d)}T20:00:00-03:00`);
const premios = [[4, 'Escolher o filme'], [8, 'Café na cama'], [12, 'Folga da louça'], [16, 'Prêmio à escolha']].map(([degrau, texto]) => ({ degrau, texto }));

/** Dias que não são treino. Fim de semana só aparece quando teve estrela. */
const leo = { 7: 'falta', 8: 'falta', 13: 'falta', 20: 'falta', 27: 'falta', 15: 'doente', 9: 'treino', 23: 'treino' };
const fran = { 12: 'falta', 21: 'falta', 5: 'viagem', 6: 'viagem', 16: 'treino' };
const desafio = (de, para, dia, valor = 1) => ({ id: dia, desafiante: de, desafiado: para, desafio: valor > 1 ? 'treinar 2 dias seguidos' : 'treinar amanhã', prenda: 'lavar a louça', dias: valor, treinos: valor, criado_dia: data(dia), criado_em: as(dia), data_falta: data(dia) });
const dois = [
  { 7: 'falta', 13: 'falta', 15: 'doente', 20: 'viagem', 9: 'treino' },
  { 12: 'falta', 21: 'falta', 5: 'viagem', 6: 'viagem', 23: 'treino' },
];

const casos = {
  exemplo: { leo, fran: { 12: 'falta', 21: 'falta' }, desafios: [desafio('fran', 'leo', 8)] },
  virada: { leo: { 7: 'falta', 8: 'falta', 13: 'falta', 15: 'doente', 20: 'falta', 21: 'viagem', 28: 'viagem', 9: 'treino' }, fran: { 5: 'viagem', 6: 'viagem', 12: 'falta', 14: 'doente', 19: 'falta', 21: 'falta', 27: 'falta', 16: 'treino' }, desafios: [desafio('leo', 'fran', 27)] },
  fran: { leo, fran, desafios: [] },
  leo: { leo: fran, fran: leo, desafios: [] },
  dois: { leo: dois[0], fran: dois[1], desafios: [] },
  sofa: {
    leo: { 1: 'falta', 6: 'falta', 11: 'falta', 13: 'falta', 18: 'falta', 21: 'falta', 25: 'falta', 28: 'falta' },
    fran: { 4: 'falta', 7: 'falta', 12: 'falta', 14: 'falta', 19: 'falta', 22: 'falta', 26: 'falta', 28: 'falta' },
    desafios: [], ate: 29, // a falta do dia 28 só conta depois da meia-noite
  },
};

function calcular(caso, hoje, ultimo) {
  const dias = [];
  for (const pessoa of ['leo', 'fran']) {
    for (let d = 1; d <= ultimo; d++) {
      const semana = new Date(data(d)).getUTCDay();
      const tipo = caso[pessoa][d] ?? (semana % 6 ? 'treino' : null);
      if (tipo && tipo !== 'falta') dias.push({ pessoa, data: data(d), tipo });
    }
  }
  return calcularEscalada({ pessoas: ['leo', 'fran'].map((id) => ({ id, primeiro_login: data(1) })), dias, desafios: caso.desafios, configuracoes: [], premios }, MES, as(hoje));
}

const saida = Object.entries(casos).map(([nome, caso]) => {
  // "Antes" é o instante anterior ao último acontecimento.
  const hoje = caso.ate ?? 28;
  const [antes, depois] = [calcular(caso, 28, 27), calcular(caso, hoje, 28)];
  console.log(nome, antes.degraus, '->', depois.degraus, depois.vencedor, depois.venceu_em, 'estrelas', depois.estrelas);
  return `  '${nome}': (\n    r'''${JSON.stringify(antes)}''',\n    r'''${JSON.stringify(depois)}''',\n  ),`;
});
writeFileSync(new URL('../../app/lib/demo_escalada.dart', import.meta.url), `// Gerado por api/scripts/escalada_demo.mjs, com a conta da API. Não editar à mão.\n\n/// Cada exemplo tem o mês antes e depois do último acontecimento.\nconst escaladasDemo = {\n${saida.join('\n')}\n};\n`);
