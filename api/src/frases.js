// A zoeira é só com treino, nunca com peso ou corpo.
// Cada frase precisa caber em uma linha da manchete (há teste para isso).
import { numeroDoDia, diaDaSemana, fimDeSemana, descanso, proximoUtil, somar } from './datas.js';
import { ARTIGO, NOMES, juntar, listar } from './participantes.js';

// {N} = nome, {o} = artigo, {v} = "1 vez" / "3 vezes"
export const SOFA_PASSOU = [
  '{N} faltou {v} e o sofá passou!',
  'O sofá passou {o} {N} sem levantar!',
  '{N} faltou {v}. O sofá agradece!',
  'Ultrapassagem do sofá sobre {o} {N}!',
  'O sofá está na frente de {N}!',
  '{N}, até o sofá pontuou mais!',
  'Sofá 1, despertador de {N} 0!',
  '{N} descansou e o sofá subiu!',
  'O sofá ganhou de {N} parado!',
  '{N} faltou {v}. Sofá em festa!',
  'O sofá mandou um abraço, {N}!',
  '{N}, o sofá está rindo de você!',
  'Vexame! O sofá passou {o} {N}!',
  'O sofá treina mais que {o} {N}?',
  '{N}, o sofá roubou seu degrau!',
  'Sofá no embalo, {N} no cochilo!',
  '{N} faltou {v}. Que fase!',
  'O sofá não faltou. {N}, sim!',
  'Alô, {N}! O sofá está ganhando!',
  '{N} dormiu no ponto e o sofá não!',
  'O sofá quer posar com {o} {N}!',
];
export const FALTOU = [
  '{N} faltou {v} nesta semana!',
  'A academia perguntou por {N}!',
  '{N} faltou {v}. O sofá viu!',
  'Procura-se {N} na academia!',
  '{N}, o halter está com saudade!',
  'O sofá está de olho em {N}!',
  '{N} faltou {v}. Bora reagir?',
  'A esteira esperou {N} à toa!',
  '{N} deu bolo na academia!',
  'O tênis de {N} pediu socorro!',
  '{N} deixou o treino no vácuo!',
  'Falta marcada para {o} {N}!',
  '{N}, a catraca sente sua falta!',
  'O sofá ganhou pontos de {N}!',
  '{N} faltou {v}. Ainda dá tempo!',
  '{N} e o despertador brigaram?',
  'O armário de {N} criou teia!',
  '{N} treinou... a soneca!',
  'Treino de {N}: não localizado!',
  '{N}, a desculpa foi boa?',
  'Cadê {o} {N}? O treino não viu!',
];
export const PREGUICA = [
  '{N} confessou: hoje é preguiça!',
  'Preguiça de {N}: sofá em festa!',
  '{N} trocou o treino pelo sofá!',
  'O sofá abraçou {o} {N} hoje!',
  '{N} e a preguiça: caso sério!',
  'Alerta de preguiça: {N}!',
  'Sinceridade de {N}: preguiça!',
];
// Frases de grupo servem para 2 ou 3 pessoas: {Ns} = "Leo e Fran" ou "Os três", {Nomes} =
// sempre os nomes, {os dois}, {dois}, {Dois}, {Dupla} e {esta dupla} acompanham a quantidade.
/** Todos com 3 ou mais faltas na semana: vale sobre qualquer outra manchete. */
export const VELHINHOS = 'O sofá venceu {os dois} velhinhos!';
export const FALTARAM = [
  '{Ns} faltaram. Festa do sofá!',
  '{Ns} faltaram! O sofá adorou!',
  '{Nomes}, a academia chamou!',
  '{Ns} combinaram de faltar?',
];
/** Só quando faltou todo mundo. */
export const FALTARAM_TODOS = [
  ...FALTARAM,
  '{Os dois} faltaram! O sofá adorou!',
  '{Dupla falta}! O sofá agradece!',
  'O sofá fez a festa com vocês {dois}!',
  '{Dois} no sofá, zero na esteira!',
];
export const SEM_FALTA = [
  'Ninguém faltou! O sofá está triste!',
  'Semana limpa! Sofá sem emprego!',
  'Zero faltas! Sofá em crise!',
  'O sofá está passando fome!',
  '{Nomes} não dão mole!',
  'Sofá zerado. Que orgulho!',
  'Nenhuma falta por aqui!',
  'A academia agradece a presença!',
  'O sofá esperou e ninguém veio!',
  '{Dupla} em dia com o treino!',
  'Hoje tem treino. O sofá que lute!',
  'O sofá pediu revanche!',
  'Sem faltas! Continuem assim!',
  'O sofá está juntando poeira!',
  '{Nomes} no ritmo certo!',
  'Sofá na lanterna, como deve ser!',
  'Treino em dia, sofá em apuros!',
  'Ninguém para {esta dupla}!',
  'O sofá ficou no banco de reservas!',
  'Todo mundo na linha! Bora!',
  'Placar limpo! Quem treina hoje?',
  'O sofá não viu ninguém hoje!',
];
export const CAMPEAO = [
  '{N} venceu a semana! Parabéns!',
  'Coroa da semana para {o} {N}!',
  'Deu {N} no topo da semana!',
  'A semana é de {N}! Parabéns!',
  'Palmas para {o} {N}, 1º lugar!',
];
/** Semana empatada: o título é de todos os que empataram. */
export const CAMPEOES = [
  '{Ns} venceram juntos!',
  'Empate! A coroa é {de Ns}!',
  'Semana empatada: título para {os dois}!',
  '{Dois} campeões! Segunda desempata?',
];
export const SOFA_CAMPEAO = [
  'O sofá é o campeão da semana!',
  'Vergonha! O sofá ganhou a semana!',
  'Coroa da semana para o sofá!',
  'Deu sofá! Segunda tem revanche!',
];
export const SEM_CAMPEAO = ['Semana sem campeão. Segunda tem mais!'];
export const INCENTIVO = [
  'Bora treinar e manter a coroa!',
  'Hoje é um bom dia para treinar!',
  'Um treino de cada vez!',
  'O sofá espera. O treino não!',
  'Tênis no pé e bora!',
  'Só vai! Depois você agradece!',
  'Mais um treino, mais um degrau!',
  'Constância ganha do sofá!',
];

/** Fim de semana é descanso: ninguém é cobrado de treinar. */
export const DESCANSO = [
  'Semana sem faltas! Descanso merecido!',
  'Fim de semana: descanso sem falta!',
  'Folga merecida! O sofá nem pontuou!',
  'Sem faltas! Agora pode descansar!',
];
export const INCENTIVO_DESCANSO = [
  'Descanse! Segunda tem treino!',
  'Treino bônus vale uma estrela!',
  'Fim de semana não tem falta!',
];

const vezes = (n) => (n === 1 ? '1 vez' : `${n} vezes`);
export const preencher = (frase, id, n = 0) => {
  const t = frase
    .replaceAll('{N}', NOMES[id]).replaceAll('{o}', ARTIGO[id])
    .replaceAll('{v}', vezes(n));
  return t[0].toUpperCase() + t.slice(1);
};
/** Preenche uma frase de grupo. `todos`: o grupo é o jogo inteiro. */
export function preencherGrupo(frase, ids, todos = true) {
  const tres = ids.length > 2, nomes = juntar(ids);
  const osN = tres ? 'os três' : 'os dois';
  const curto = tres && todos ? 'Os três' : nomes;
  return frase
    .replaceAll('{Ns}', curto).replaceAll('{de Ns}', tres && todos ? 'dos três' : `de ${nomes}`).replaceAll('{Nomes}', nomes)
    .replaceAll('{os dois}', osN).replaceAll('{Os dois}', `O${osN.slice(1)}`)
    .replaceAll('{dois}', tres ? 'três' : 'dois').replaceAll('{Dois}', tres ? 'Três' : 'Dois')
    .replaceAll('{Dupla falta}', tres ? 'Tripla falta' : 'Dupla falta')
    .replaceAll('{Dupla}', tres ? 'Trio' : 'Dupla').replaceAll('{esta dupla}', tres ? 'este trio' : 'esta dupla');
}
/** No feriado valem só as frases que não falam em fim de semana. */
const deFeriado = (lista) => lista.filter((f) => !/semana/i.test(f));
const doDia = (lista, n) => lista[((n % lista.length) + lista.length) % lista.length];

const DIAS = ['segunda', 'terça', 'quarta', 'quinta', 'sexta'];
/** Texto de um desafio lançado em `dia`: antes de um descanso, "amanhã" é o próximo dia que vale. */
export const desafioDe = (texto, dia) => {
  const p = proximoUtil(dia);
  return p === somar(dia, 1) && !descanso(dia) ? texto : texto.replace(/amanhã/gi, `na ${DIAS[diaDaSemana(p)]}`);
};
/** Texto de um desafio já lançado, visto em `hoje`. */
export function textoDesafio(d, hoje) {
  if (d.situacao !== 'ativo' || d.prazo < hoje) return desafioDe(d.desafio, d.criado_dia);
  if (d.prazo === hoje) return d.desafio.replace(/amanhã/gi, 'hoje');
  if (d.prazo === somar(hoje, 1) && desafioDe(d.desafio, d.criado_dia) === d.desafio) return d.desafio;
  return d.desafio.replace(/amanhã/gi, `na ${DIAS[diaDaSemana(d.prazo)]}`);
}

export function escolherManchete({ hoje, podio, preguicosos }) {
  const n = numeroDoDia(hoje);
  const pessoas = podio.filter((p) => p.id !== 'sofa');
  const ids = pessoas.map((p) => p.id);
  const comFalta = pessoas.filter((p) => p.faltas > 0).sort((a, b) => b.faltas - a.faltas);
  const falta = comFalta.length > 0;
  // Quem mais faltou; pode ser mais de um.
  const piores = comFalta.filter((p) => p.faltas === comFalta[0].faltas);
  const emOrdem = (l) => ids.filter((id) => l.some((p) => p.id === id));
  let texto;
  if (pessoas.length > 1 && pessoas.every((p) => p.faltas >= 3)) {
    texto = preencherGrupo(VELHINHOS, ids);
  } else if (diaDaSemana(hoje) === 6) {
    const semana = Math.floor(n / 7);
    const [c] = podio;
    const primeiros = podio.filter((p) => p.colocacao === 1);
    if (c.pontos === 0) texto = doDia(SEM_CAMPEAO, semana);
    else if (c.id === 'sofa') texto = doDia(SOFA_CAMPEAO, semana);
    else if (primeiros.length > 1) texto = preencherGrupo(doDia(CAMPEOES, semana), primeiros.map((p) => p.id), primeiros.length === ids.length);
    else texto = preencher(doDia(CAMPEAO, semana), c.id);
  } else if (preguicosos.length) {
    texto = preencher(doDia(PREGUICA, n), doDia(preguicosos, n));
  } else if (!falta) {
    texto = preencherGrupo(doDia(fimDeSemana(hoje) ? DESCANSO : descanso(hoje) ? deFeriado(DESCANSO) : SEM_FALTA, n), ids);
  } else if (piores.length > 1) {
    const todos = piores.length === ids.length;
    texto = preencherGrupo(doDia(todos ? FALTARAM_TODOS : FALTARAM, n), emOrdem(piores), todos);
  } else {
    const p = comFalta[0];
    const sofa = podio.find((x) => x.id === 'sofa');
    texto = preencher(doDia(sofa.posicao < p.posicao ? SOFA_PASSOU : FALTOU, n), p.id, p.faltas);
  }
  return { texto, falta };
}

const comArtigo = (ids) => listar(ids.map((id) => `${ARTIGO[id]} ${NOMES[id]}`));

/**
 * O texto da caixa amarela, tirado dos pontos que estão no pódio. Cada opção é
 * uma conta entre um grupo empatado e o que vem logo acima ou abaixo; o dia
 * escolhe qual aparece.
 */
export function provocacoes(podio) {
  const grupos = [];
  for (const p of podio) {
    if (grupos.at(-1)?.pontos === p.pontos) grupos.at(-1).ids.push(p.id);
    else grupos.push({ pontos: p.pontos, ids: [p.id] });
  }
  if (grupos.length === 1) return ['Tudo empatado. Quem treina primeiro?'];
  const r = [];
  grupos.forEach((g, i) => {
    const gente = g.ids.filter((id) => id !== 'sofa');
    if (!gente.length) return;
    const acima = grupos[i - 1], abaixo = grupos[i + 1];
    if (acima) {
      const n = acima.pontos - g.pontos;
      r.push(`${juntar(gente)}, ${n === 1 ? 'falta 1 ponto' : `faltam ${n} pontos`} para alcançar ${comArtigo(acima.ids)}!`);
    }
    if (abaixo?.ids.includes('sofa')) {
      const n = g.pontos - abaixo.pontos;
      r.push(`${juntar(gente)}, o Sofá está a ${n === 1 ? '1 ponto' : `${n} pontos`} de ${gente.length > 1 ? 'vocês' : 'você'}!`);
    }
  });
  return r;
}

export function textoBotao({ hoje, podio, desafiaveis, ativos, desafios }) {
  if (!desafios) return doDia(provocacoes(podio), numeroDoDia(hoje));
  if (ativos.length) {
    return ativos.map((d) => `${NOMES[d.desafiado]}: ${textoDesafio(d, hoje)} ou ${d.prenda}`).join('\n');
  }
  if (desafiaveis.length > 1) return `${juntar(desafiaveis.map((d) => d.pessoa))}, hora do desafio!`;
  if (desafiaveis.length === 1) {
    const p = desafiaveis[0].pessoa;
    const outros = podio.map((x) => x.id).filter((id) => id !== 'sofa' && id !== p);
    return outros.length === 1 ? `${NOMES[outros[0]]}, desafie ${ARTIGO[p]} ${NOMES[p]} a levantar` : `Quem desafia ${ARTIGO[p]} ${NOMES[p]} a levantar?`;
  }
  return doDia(fimDeSemana(hoje) ? INCENTIVO_DESCANSO : descanso(hoje) ? deFeriado(INCENTIVO_DESCANSO).slice(-1) : INCENTIVO, numeroDoDia(hoje));
}
