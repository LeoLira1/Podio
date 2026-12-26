// A zoeira é só com treino, nunca com peso ou corpo.
// Cada frase precisa caber em uma linha da manchete (há teste para isso).
import { numeroDoDia, diaDaSemana, fimDeSemana, somar } from './datas.js';

const ARTIGO = { leo: 'o', fran: 'a', sofa: 'o' };
const NOME = { leo: 'Leo', fran: 'Fran', sofa: 'Sofá' };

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
/** Os dois com 3 ou mais faltas na semana: vale sobre qualquer outra manchete. */
export const VELHINHOS = 'O sofá venceu os dois velhinhos!';
export const FALTARAM = [
  'Leo e Fran faltaram. Festa do sofá!',
  'Os dois faltaram! O sofá adorou!',
  'Faltou Leo, faltou Fran. E agora?',
  'Dupla falta! O sofá agradece!',
  'Leo e Fran, a academia chamou!',
  'O sofá fez a festa com vocês dois!',
  'Dois no sofá, zero na esteira!',
  'Leo e Fran combinaram de faltar?',
];
export const SEM_FALTA = [
  'Ninguém faltou! O sofá está triste!',
  'Semana limpa! Sofá sem emprego!',
  'Zero faltas! Sofá em crise!',
  'O sofá está passando fome!',
  'Leo e Fran não dão mole!',
  'Sofá zerado. Que orgulho!',
  'Nenhuma falta por aqui!',
  'A academia agradece a presença!',
  'O sofá esperou e ninguém veio!',
  'Dupla em dia com o treino!',
  'Hoje tem treino. O sofá que lute!',
  'O sofá pediu revanche!',
  'Sem faltas! Continuem assim!',
  'O sofá está juntando poeira!',
  'Leo e Fran no ritmo certo!',
  'Sofá na lanterna, como deve ser!',
  'Treino em dia, sofá em apuros!',
  'Ninguém para esta dupla!',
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
/** Semana empatada: o título é dos dois. */
export const CAMPEOES = [
  'Leo e Fran venceram a semana juntos!',
  'Empate! A coroa é de Leo e Fran!',
  'Semana empatada: título para os dois!',
  'Dois campeões! Segunda desempata?',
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
    .replaceAll('{N}', NOME[id]).replaceAll('{o}', ARTIGO[id])
    .replaceAll('{v}', vezes(n));
  return t[0].toUpperCase() + t.slice(1);
};
const doDia = (lista, n) => lista[((n % lista.length) + lista.length) % lista.length];

const DIAS = ['segunda', 'terça', 'quarta', 'quinta', 'sexta'];
/** Texto de um desafio lançado em `dia`: de sexta a domingo, "amanhã" é a segunda. */
export const desafioDe = (texto, dia) => (diaDaSemana(dia) >= 4 ? texto.replace(/amanhã/gi, 'na segunda') : texto);
/** Texto de um desafio já lançado, visto em `hoje`. */
export function textoDesafio(d, hoje) {
  if (d.situacao !== 'ativo' || d.prazo < hoje) return desafioDe(d.desafio, d.criado_dia);
  if (d.prazo === hoje) return d.desafio.replace(/amanhã/gi, 'hoje');
  if (d.prazo === somar(hoje, 1) && diaDaSemana(d.criado_dia) < 4) return d.desafio;
  return d.desafio.replace(/amanhã/gi, `na ${DIAS[diaDaSemana(d.prazo)]}`);
}

export function escolherManchete({ hoje, podio, preguicosos }) {
  const n = numeroDoDia(hoje);
  const pessoas = podio.filter((p) => p.id !== 'sofa');
  const comFalta = pessoas.filter((p) => p.faltas > 0).sort((a, b) => b.faltas - a.faltas);
  const falta = comFalta.length > 0;
  let texto;
  if (pessoas.every((p) => p.faltas >= 3)) {
    texto = VELHINHOS;
  } else if (diaDaSemana(hoje) === 6) {
    const semana = Math.floor(n / 7);
    const [c] = podio;
    if (c.pontos === 0) texto = doDia(SEM_CAMPEAO, semana);
    else if (c.id === 'sofa') texto = doDia(SOFA_CAMPEAO, semana);
    else if (podio[1].colocacao === 1) texto = doDia(CAMPEOES, semana);
    else texto = preencher(doDia(CAMPEAO, semana), c.id);
  } else if (preguicosos.length) {
    texto = preencher(doDia(PREGUICA, n), doDia(preguicosos, n));
  } else if (!falta) {
    texto = doDia(fimDeSemana(hoje) ? DESCANSO : SEM_FALTA, n);
  } else if (comFalta.length === 2 && comFalta[0].faltas === comFalta[1].faltas) {
    texto = doDia(FALTARAM, n);
  } else {
    const p = comFalta[0];
    const sofa = podio.find((x) => x.id === 'sofa');
    texto = preencher(doDia(sofa.posicao < p.posicao ? SOFA_PASSOU : FALTOU, n), p.id, p.faltas);
  }
  return { texto, falta };
}

export function textoBotao({ hoje, desafiaveis, ativos }) {
  if (ativos.length) {
    return ativos.map((d) => `${NOME[d.desafiado]}: ${textoDesafio(d, hoje)} ou ${d.prenda}`).join('\n');
  }
  if (desafiaveis.length === 2) return 'Leo e Fran, hora do desafio!';
  if (desafiaveis.length === 1) {
    const p = desafiaveis[0].pessoa;
    return `${NOME[p === 'leo' ? 'fran' : 'leo']}, desafie ${ARTIGO[p]} ${NOME[p]} a levantar`;
  }
  return doDia(fimDeSemana(hoje) ? INCENTIVO_DESCANSO : INCENTIVO, numeroDoDia(hoje));
}
