// Todas as contas do jogo. Função pura: recebe os registros e a hora, devolve o
// estado que os três aparelhos mostram. Nada de pontos fica gravado no banco.
import { dataSP, somar, diaDaSemana, segundaDe, intervalo, mesDe, fimDoMes } from './datas.js';
import { escolherManchete, textoBotao } from './frases.js';

export const PESSOAS = ['leo', 'fran'];
export const NOMES = { leo: 'Leo', fran: 'Fran', sofa: 'Sofá' };
export const outra = (p) => (p === 'leo' ? 'fran' : 'leo');
/** Semanas já encerradas que ainda são recalculadas (correções e marcações atrasadas). */
export const SEMANAS_ABERTAS = 5;
const PONTOS = 10;

export function criarJogo({ pessoas, dias, desafios, configuracoes }, hoje) {
  const inicio = Object.fromEntries(pessoas.map((p) => [p.id, p.primeiro_login ?? null]));
  const registro = { leo: new Map(), fran: new Map() };
  for (const d of dias) registro[d.pessoa]?.set(d.data, d);

  /** Regra que valia naquela semana: trocar o modo não mexe em semanas passadas. */
  const regraDe = (segunda) => {
    let r = { modo: 'diario', meta: 4 };
    for (const c of configuracoes) if (c.desde <= segunda) r = { modo: c.modo, meta: Number(c.meta) };
    return r;
  };

  /** Preguiça é uma falta confessada: fica registrada, mas não justifica o dia. */
  const resolvido = (p, d) => registro[p].has(d) && registro[p].get(d).tipo !== 'preguica';

  /**
   * Dias de segunda a sábado que já acabaram sem treino nem justificativa. Antes
   * do primeiro login, dia sem marcação não conta, mas preguiça confessada conta.
   */
  const diasVazios = (p, segunda) =>
    intervalo(segunda, somar(segunda, 5)).filter(
      (d) => d < hoje && !resolvido(p, d) && (registro[p].has(d) || (inicio[p] && d >= inicio[p])));

  /**
   * No modo meta, a semana tem (6 - meta) folgas. Acabadas as folgas, a meta não
   * dá mais para alcançar e cada novo dia vazio é um treino que faltou.
   */
  const faltasDaSemana = (p, segunda) => {
    const { modo, meta } = regraDe(segunda);
    return diasVazios(p, segunda).slice(modo === 'meta' ? 6 - meta : 0);
  };

  const faltasDoMes = (p, ate) => {
    const primeiro = `${ate.slice(0, 7)}-01`;
    let n = 0;
    for (let s = segundaDe(primeiro); s <= ate; s = somar(s, 7)) {
      n += faltasDaSemana(p, s).filter((d) => d >= primeiro && d <= ate).length;
    }
    return n;
  };

  const avaliarDesafio = (d) => {
    const dados = { ...d, dias: Number(d.dias), treinos: Number(d.treinos) };
    // A falta foi corrigida para treino, doente ou viagem: o desafio perde o sentido.
    if (resolvido(d.desafiado, d.data_falta)) return { ...dados, situacao: 'anulado' };
    let treinos = 0;
    let restam = Math.max(1, dados.dias);
    let dia = dados.dias === 0 ? d.criado_dia : somar(d.criado_dia, 1);
    let prazo = dia;
    for (let i = 0; restam > 0 && i < 60; i++, dia = somar(dia, 1)) {
      const tipo = registro[d.desafiado].get(dia)?.tipo;
      if (tipo === 'treino' && ++treinos >= dados.treinos) return { ...dados, situacao: 'cumprido', cumprido_em: dia, prazo: dia };
      prazo = dia;
      // Domingo e dia justificado não gastam o prazo.
      if (tipo !== 'doente' && tipo !== 'viagem' && (diaDaSemana(dia) !== 6 || dados.dias === 0)) restam--;
    }
    return { ...dados, situacao: prazo < hoje ? 'vencido' : 'ativo', prazo };
  };
  const avaliados = desafios.map(avaliarDesafio);

  const pontosDaSemana = (segunda) => {
    const pts = { leo: 0, fran: 0, sofa: 0 };
    const faltas = Object.fromEntries(PESSOAS.map((p) => [p, new Set(faltasDaSemana(p, segunda))]));
    for (const d of intervalo(segunda, somar(segunda, 6))) {
      for (const p of PESSOAS) {
        if (registro[p].get(d)?.tipo === 'treino') pts[p] += PONTOS;
        if (faltas[p].has(d)) {
          pts[p] = Math.max(0, pts[p] - PONTOS);
          pts.sofa += PONTOS;
        }
      }
      for (const c of avaliados) {
        if (c.cumprido_em === d) {
          pts[c.desafiado] += PONTOS;
          pts.sofa = Math.max(0, pts.sofa - PONTOS);
        }
      }
    }
    return pts;
  };

  /** Chave do treino mais recente: a data e, no mesmo dia, a hora da marcação. */
  const ultimoTreino = (p, ate) => {
    let r = '';
    for (const [data, reg] of registro[p]) {
      if (reg.tipo !== 'treino' || data > ate) continue;
      const k = `${data} ${String(reg.marcado_em).padStart(15, '0')}`;
      if (k > r) r = k;
    }
    return r;
  };

  const ordenar = (pts, ate) => {
    const [a, b] = PESSOAS;
    let dif = pts[b] - pts[a];
    if (!dif) dif = faltasDoMes(a, ate) - faltasDoMes(b, ate);
    if (!dif) {
      const [ta, tb] = [ultimoTreino(a, ate), ultimoTreino(b, ate)];
      dif = tb > ta ? 1 : -1;
    }
    const ordem = dif > 0 ? [b, a] : [a, b];
    // O Sofá só passa de quem tem menos pontos do que ele.
    const i = ordem.findIndex((p) => pts[p] < pts.sofa);
    ordem.splice(i < 0 ? 2 : i, 0, 'sofa');
    return ordem;
  };

  /** O que mostrar em um dia. Só esta função decide o que é falta, no pódio e no calendário. */
  const situacao = (p, d) => {
    const reg = registro[p].get(d);
    if (faltasDaSemana(p, segundaDe(d)).includes(d)) return 'falta';
    if (reg) return reg.tipo;
    if (diaDaSemana(d) === 6) return 'folga';
    if (d >= hoje || !inicio[p] || d < inicio[p]) return 'futuro';
    return 'folga'; // folga da meta semanal
  };

  return { situacao, inicio, registro, regraDe, faltasDaSemana, faltasDoMes, avaliados, pontosDaSemana, ordenar };
}

/** Campeão de cada semana encerrada a partir de `desde`. */
function calcularTitulos(jogo, dias, titulosGravados, semanaAtual) {
  const ultima = titulosGravados.map((t) => t.semana).sort().at(-1);
  const comecos = [jogo.inicio.leo, jogo.inicio.fran, ...dias.map((d) => d.data)].filter(Boolean).sort();
  if (!comecos.length) return { titulos: titulosGravados, mudancas: [] };
  const desde = ultima ? somar(ultima, -7 * (SEMANAS_ABERTAS - 1)) : segundaDe(comecos[0]);
  const gravado = new Map(titulosGravados.map((t) => [t.semana, t]));
  const titulos = titulosGravados.filter((t) => t.semana < desde);
  const mudancas = [];
  for (let s = desde; s < semanaAtual; s = somar(s, 7)) {
    if (somar(s, 6) < comecos[0] && !gravado.has(s)) continue;
    const pts = jogo.pontosDaSemana(s);
    const [primeiro] = jogo.ordenar(pts, somar(s, 6));
    const t = { semana: s, campeao: pts[primeiro] > 0 ? primeiro : null, leo: pts.leo, fran: pts.fran, sofa: pts.sofa };
    titulos.push(t);
    const g = gravado.get(s);
    if (!g || ['campeao', 'leo', 'fran', 'sofa'].some((k) => (g[k] ?? null) !== t[k])) mudancas.push(t);
  }
  return { titulos, mudancas };
}

export function calcularEstado(dados, agora) {
  const hoje = dataSP(agora);
  const semana = segundaDe(hoje);
  const jogo = criarJogo(dados, hoje);
  const pts = jogo.pontosDaSemana(semana);
  const ordem = jogo.ordenar(pts, hoje);
  const faltas = Object.fromEntries(PESSOAS.map((p) => [p, jogo.faltasDaSemana(p, semana)]));
  const mes = Object.fromEntries(PESSOAS.map((p) => [p, jogo.faltasDoMes(p, hoje)]));

  const { situacao } = jogo;

  const usadas = new Set(jogo.avaliados.filter((d) => d.situacao !== 'anulado').map((d) => `${d.desafiado} ${d.data_falta}`));
  const ativos = jogo.avaliados.filter((d) => d.situacao === 'ativo');
  const desafiaveis = PESSOAS.filter((p) => !ativos.some((d) => d.desafiado === p))
    .map((p) => ({ pessoa: p, data_falta: faltas[p].filter((d) => !usadas.has(`${p} ${d}`)).at(-1) }))
    .filter((x) => x.data_falta);

  const { titulos, mudancas } = calcularTitulos(jogo, dados.dias, dados.titulos, semana);
  const contagem = { leo: 0, fran: 0, sofa: 0 };
  for (const t of titulos) if (t.campeao) contagem[t.campeao]++;

  const podio = ordem.map((id, i) => ({
    id, nome: NOMES[id], posicao: i + 1, pontos: pts[id], faltas: id === 'sofa' ? 0 : faltas[id].length,
  }));
  const preguicosos = PESSOAS.filter((p) => jogo.registro[p].get(hoje)?.tipo === 'preguica');
  const contexto = { hoje, podio, desafiaveis, ativos, preguicosos };
  const limpar = ({ id, desafiante, desafiado, desafio, prenda, situacao: s, prazo }) =>
    ({ id, desafiante, desafiado, desafio, prenda, situacao: s, prazo: prazo ?? null });

  return {
    estado: {
      hoje,
      semana,
      regra: jogo.regraDe(semana),
      manchete: escolherManchete(contexto),
      podio,
      dias: Object.fromEntries(PESSOAS.map((p) => [p, intervalo(semana, somar(semana, 6)).map((d) => situacao(p, d))])),
      mes,
      botao: { texto: textoBotao(contexto), ativo: ativos.length > 0 },
      desafiaveis: desafiaveis.map((d) => d.pessoa),
      faltas_desafiaveis: Object.fromEntries(desafiaveis.map((d) => [d.pessoa, d.data_falta])),
      ultimos: Object.fromEntries(PESSOAS.map((p) => [p, intervalo(somar(hoje, -6), hoje).map((data) => ({ data, situacao: situacao(p, data) }))])),
      titulos: { contagem, semanas: titulos.slice(-12).reverse() },
      desafios: jogo.avaliados.filter((d) => d.situacao !== 'anulado').slice(-8).reverse().map(limpar),
      opcoes: {
        desafio: dados.opcoes.filter((o) => o.tipo === 'desafio').map((o) => ({ id: o.id, texto: o.texto, dias: Number(o.dias), treinos: Number(o.treinos) })),
        prenda: dados.opcoes.filter((o) => o.tipo === 'prenda').map((o) => ({ id: o.id, texto: o.texto })),
      },
    },
    mudancas,
  };
}

/**
 * O mês inteiro, dia a dia, com a mesma conta do pódio. `primeiroRegistro` é a
 * data mais antiga marcada (pode ser antes do primeiro login).
 */
export function calcularCalendario(dados, mes, agora) {
  const hoje = dataSP(agora);
  const jogo = criarJogo(dados, hoje);
  const comeco = [jogo.inicio.leo, jogo.inicio.fran, dados.primeiroRegistro].filter(Boolean).sort()[0] ?? hoje;
  const [de, fim] = [`${mes}-01`, fimDoMes(mes)];
  const ate = fim < hoje ? fim : hoje;
  const desafios = jogo.avaliados.filter((d) => d.situacao !== 'anulado');

  /** Dia que ainda vem, hoje sem marcação ou antes do primeiro uso: "aberto", até no domingo. */
  const situacao = (p, d) => {
    const aberto = !jogo.registro[p].has(d) && (d >= hoje || !jogo.inicio[p] || d < jogo.inicio[p]);
    return aberto ? 'futuro' : jogo.situacao(p, d);
  };
  const dias = intervalo(de, fim).map((data) => ({
    data,
    ...Object.fromEntries(PESSOAS.map((p) => [p, situacao(p, data)])),
    // O desafio aparece no dia da falta, no dia em que foi lançado e no dia em que foi cumprido.
    desafios: desafios.filter((d) => [d.data_falta, d.criado_dia, d.cumprido_em].includes(data))
      .map(({ desafiante, desafiado, desafio, prenda, situacao: s }) => ({ desafiante, desafiado, desafio, prenda, situacao: s })),
  }));
  return {
    mes,
    primeiro: mesDe(comeco),
    atual: mesDe(hoje),
    hoje,
    dias,
    faltas: Object.fromEntries(PESSOAS.map((p) => [p, jogo.faltasDoMes(p, ate)])),
    treinos: Object.fromEntries(PESSOAS.map((p) => [p, dias.filter((d) => d[p] === 'treino').length])),
  };
}
