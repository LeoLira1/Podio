// Todas as contas do jogo. Função pura: recebe os registros e a hora, devolve o
// estado que os três aparelhos mostram. Nada de pontos fica gravado no banco.
import { dataSP, somar, diaDaSemana, fimDeSemana, segundaDe, intervalo, mesDe, mesSeguinte, fimDoMes } from './datas.js';
import { escolherManchete, textoBotao, textoDesafio, desafioDe } from './frases.js';

export const PESSOAS = ['leo', 'fran'];
export const NOMES = { leo: 'Leo', fran: 'Fran', sofa: 'Sofá' };
export const outra = (p) => (p === 'leo' ? 'fran' : 'leo');
/** Semanas já encerradas que ainda são recalculadas (correções e marcações atrasadas). */
export const SEMANAS_ABERTAS = 5;
const PONTOS = 10;
/** O desafio vale de segunda a sexta. */
export const DIAS_UTEIS = 5;
/** Antes desta segunda foi teste: nenhum dia vira falta. */
export const PRIMEIRA_SEMANA = '2026-12-28';
/** Escalada: degraus até a bandeira, acampamentos e o primeiro mês com vencedor. */
export const TOPO = 16;
export const ACAMPAMENTOS = [4, 8, 12];
export const PRIMEIRA_ESCALADA = '2027-01';

export function criarJogo({ pessoas, dias, desafios, configuracoes }, hoje) {
  const inicio = Object.fromEntries(pessoas.map((p) => [p.id, p.primeiro_login ?? null]));
  const registro = { leo: new Map(), fran: new Map() };
  for (const d of dias) registro[d.pessoa]?.set(d.data, d);

  /** Regra que valia naquela semana: trocar o modo não mexe em semanas passadas. */
  const regraDe = (segunda) => {
    let r = { modo: 'diario', meta: 4 };
    for (const c of configuracoes) if (c.desde <= segunda) r = { modo: c.modo, meta: Math.min(DIAS_UTEIS, Number(c.meta)) };
    return r;
  };

  /** Preguiça é uma falta confessada: fica registrada, mas não justifica o dia. */
  const resolvido = (p, d) => registro[p].has(d) && registro[p].get(d).tipo !== 'preguica';

  /**
   * Dias de segunda a sexta que já acabaram sem treino nem justificativa. Antes
   * do primeiro login, dia sem marcação não conta, mas preguiça confessada conta.
   */
  const diasVazios = (p, segunda) =>
    intervalo(segunda, somar(segunda, DIAS_UTEIS - 1)).filter(
      (d) => d < hoje && !resolvido(p, d) && (registro[p].has(d) || (inicio[p] && d >= inicio[p])));

  /**
   * No modo meta, a semana tem (5 - meta) folgas. Acabadas as folgas, a meta não
   * dá mais para alcançar e cada novo dia vazio é um treino que faltou.
   */
  const faltasDaSemana = (p, segunda) => {
    if (segunda < PRIMEIRA_SEMANA) return [];
    const { modo, meta } = regraDe(segunda);
    return diasVazios(p, segunda).slice(modo === 'meta' ? DIAS_UTEIS - meta : 0);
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
    // A falta foi corrigida, ou é da semana de teste: o desafio perde o sentido.
    if (d.data_falta < PRIMEIRA_SEMANA || resolvido(d.desafiado, d.data_falta)) return { ...dados, situacao: 'anulado' };
    let treinos = 0;
    let restam = Math.max(1, dados.dias);
    let dia = dados.dias === 0 ? d.criado_dia : somar(d.criado_dia, 1);
    let prazo = dia;
    for (let i = 0; restam > 0 && i < 60; i++, dia = somar(dia, 1)) {
      // Sábado e domingo não gastam o prazo nem contam para cumprir.
      if (fimDeSemana(dia)) continue;
      const tipo = registro[d.desafiado].get(dia)?.tipo;
      if (tipo === 'treino' && ++treinos >= dados.treinos) return { ...dados, situacao: 'cumprido', cumprido_em: dia, prazo: dia };
      prazo = dia;
      // Dia justificado não gasta o prazo.
      if (tipo !== 'doente' && tipo !== 'viagem') restam--;
    }
    return { ...dados, situacao: prazo < hoje ? 'vencido' : 'ativo', prazo };
  };
  const avaliados = desafios.map(avaliarDesafio);

  const pontosDaSemana = (segunda) => {
    const pts = { leo: 0, fran: 0, sofa: 0 };
    const faltas = Object.fromEntries(PESSOAS.map((p) => [p, new Set(faltasDaSemana(p, segunda))]));
    for (const d of intervalo(segunda, somar(segunda, 6))) {
      for (const p of PESSOAS) {
        // No fim de semana o treino vale só uma estrela.
        if (registro[p].get(d)?.tipo === 'treino' && !fimDeSemana(d)) pts[p] += PONTOS;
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

  /** Ordem do pódio. Leo e Fran com os mesmos pontos ficam juntos (ver `colocacoes`). */
  const ordenar = (pts) => {
    const ordem = pts.fran > pts.leo ? ['fran', 'leo'] : ['leo', 'fran'];
    // O Sofá só passa de quem tem menos pontos do que ele.
    const i = ordem.findIndex((p) => pts[p] < pts.sofa);
    ordem.splice(i < 0 ? 2 : i, 0, 'sofa');
    return ordem;
  };

  /** 1º, 2º ou 3º de cada um. No empate, Leo e Fran têm a mesma colocação. */
  const colocacoes = (pts) => {
    const r = Object.fromEntries(ordenar(pts).map((id, i) => [id, i + 1]));
    if (pts.leo === pts.fran) r.leo = r.fran = Math.min(r.leo, r.fran);
    return r;
  };

  /** O que mostrar em um dia. Só esta função decide o que é falta, no pódio e no calendário. */
  const situacao = (p, d) => {
    const reg = registro[p].get(d);
    if (fimDeSemana(d)) return reg?.tipo === 'treino' ? 'bonus' : 'folga';
    if (faltasDaSemana(p, segundaDe(d)).includes(d)) return 'falta';
    if (reg) return reg.tipo;
    if (d >= hoje || !inicio[p] || d < inicio[p]) return 'futuro';
    return 'folga'; // folga da meta semanal
  };

  /** No mês, dia que ainda vem, hoje sem marcação ou antes do primeiro uso: "aberto". */
  const situacaoNoMes = (p, d) => {
    const aberto = !fimDeSemana(d) && !registro[p].has(d) && (d >= hoje || !inicio[p] || d < inicio[p]);
    return aberto ? 'futuro' : situacao(p, d);
  };

  return { situacao, situacaoNoMes, inicio, registro, regraDe, faltasDaSemana, faltasDoMes, avaliados, pontosDaSemana, ordenar, colocacoes };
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
    const [primeiro, segundo] = jogo.ordenar(pts);
    const juntos = jogo.colocacoes(pts)[segundo] === 1;
    const t = { semana: s, campeao: pts[primeiro] > 0 ? (juntos ? 'empate' : primeiro) : null, leo: pts.leo, fran: pts.fran, sofa: pts.sofa };
    titulos.push(t);
    const g = gravado.get(s);
    if (!g || ['campeao', 'leo', 'fran', 'sofa'].some((k) => (g[k] ?? null) !== t[k])) mudancas.push(t);
  }
  return { titulos, mudancas };
}

/** Quem fica na frente entre os que têm a maior altura. Pessoa empatada com o Sofá ganha dele. */
function maisAlto(degraus, minimo) {
  const maior = Math.max(...Object.values(degraus));
  if (maior < minimo) return null;
  const pessoas = PESSOAS.filter((p) => degraus[p] === maior);
  return pessoas.length === 2 ? 'empate' : pessoas[0] ?? 'sofa';
}

/**
 * A montanha do mês: treino de segunda a sexta sobe 1, falta sobe o Sofá e
 * desafio cumprido sobe 1 extra. Ninguém desce; quem chega ao topo fica nele.
 */
function subir(jogo, mes, hoje) {
  const degraus = { leo: 0, fran: 0, sofa: 0 };
  let vencedor = null, venceu_em = null;
  const dias = intervalo(`${mes}-01`, fimDoMes(mes)).map((data) => {
    const fez = Object.fromEntries(PESSOAS.map((p) => [p, jogo.situacaoNoMes(p, data)]));
    const cumpridos = jogo.avaliados.filter((d) => d.cumprido_em === data).map((d) => d.desafiado);
    for (const p of PESSOAS) {
      if (fez[p] === 'treino') degraus[p]++;
      if (fez[p] === 'falta') degraus.sofa++;
    }
    for (const p of cumpridos) degraus[p]++;
    for (const id in degraus) degraus[id] = Math.min(TOPO, degraus[id]);
    if (!vencedor && (vencedor = maisAlto(degraus, TOPO))) venceu_em = data;
    return { data, ...fez, degraus: { ...degraus }, cumpridos };
  });
  // Mês encerrado sem ninguém no topo: vence quem está mais alto.
  if (!vencedor && mes < mesDe(hoje) && (vencedor = maisAlto(degraus, 1))) venceu_em = fimDoMes(mes);
  const aquecimento = mes < PRIMEIRA_ESCALADA;
  return { dias, degraus, aquecimento, vencedor: aquecimento ? null : vencedor, venceu_em: aquecimento ? null : venceu_em };
}

/** Vencedor de cada mês. Os encerrados há pouco são refeitos, porque um dia pode ser corrigido. */
function calcularMeses(jogo, dias, gravados, hoje) {
  const comeco = [jogo.inicio.leo, jogo.inicio.fran, ...dias.map((d) => d.data)].filter(Boolean).sort()[0];
  const atual = mesDe(hoje);
  if (!comeco) return { meses: gravados, mudancasMes: [] };
  const ultimo = gravados.map((m) => m.mes).sort().at(-1);
  const desde = [mesDe(somar(hoje, -7 * SEMANAS_ABERTAS)), ultimo ? mesSeguinte(ultimo) : PRIMEIRA_ESCALADA].sort()[0];
  const antes = new Map(gravados.map((m) => [m.mes, m]));
  const meses = gravados.filter((m) => m.mes < desde);
  const mudancasMes = [];
  for (let mes = desde < PRIMEIRA_ESCALADA ? PRIMEIRA_ESCALADA : desde; mes <= atual; mes = mesSeguinte(mes)) {
    if (fimDoMes(mes) < comeco && !antes.has(mes)) continue;
    const { vencedor, degraus } = subir(jogo, mes, hoje);
    const m = { mes, vencedor, ...degraus };
    if (mes === atual) {
      if (vencedor) meses.push(m); // o mês corrente só entra quando alguém chega ao topo
      continue;
    }
    meses.push(m);
    const g = antes.get(mes);
    if (!g || ['vencedor', 'leo', 'fran', 'sofa'].some((k) => (g[k] ?? null) !== m[k])) mudancasMes.push(m);
  }
  return { meses, mudancasMes };
}

/** O filme do mês: a situação de cada dia e onde cada um estava no fim dele. */
export function calcularEscalada(dados, mes, agora) {
  const hoje = dataSP(agora);
  const jogo = criarJogo(dados, hoje);
  const { dias, degraus, aquecimento, vencedor, venceu_em } = subir(jogo, mes, hoje);
  const desafios = jogo.avaliados.filter((d) => d.situacao !== 'anulado');
  // Com 3 faltas na semana o bonequinho envelhece, como no pódio.
  const velhinhos = (d) => PESSOAS.filter((p) => jogo.faltasDaSemana(p, segundaDe(d)).filter((x) => x <= d).length >= 3);
  return {
    mes, atual: mesDe(hoje), hoje, topo: TOPO, acampamentos: ACAMPAMENTOS, aquecimento, vencedor, venceu_em, degraus,
    dias: dias.map((d) => ({
      ...d,
      velhinhos: velhinhos(d.data),
      desafios: desafios.filter((x) => x.criado_dia === d.data).map((x) => ({ desafiante: x.desafiante, desafiado: x.desafiado, desafio: desafioDe(x.desafio, x.criado_dia) })),
    })),
    estrelas: Object.fromEntries(PESSOAS.map((p) => [p, dias.filter((d) => d[p] === 'bonus').length])),
    alcancados: Object.fromEntries(PESSOAS.map((p) => [p, [...ACAMPAMENTOS, TOPO].filter((n) => degraus[p] >= n)])),
    premios: dados.premios ?? [],
  };
}

export function calcularEstado(dados, agora) {
  const hoje = dataSP(agora);
  const semana = segundaDe(hoje);
  const jogo = criarJogo(dados, hoje);
  const pts = jogo.pontosDaSemana(semana);
  const ordem = jogo.ordenar(pts);
  const colocacao = jogo.colocacoes(pts);
  const faltas = Object.fromEntries(PESSOAS.map((p) => [p, jogo.faltasDaSemana(p, semana)]));
  const mes = Object.fromEntries(PESSOAS.map((p) => [p, jogo.faltasDoMes(p, hoje)]));

  const { situacao } = jogo;

  const usadas = new Set(jogo.avaliados.filter((d) => d.situacao !== 'anulado').map((d) => `${d.desafiado} ${d.data_falta}`));
  const ativos = jogo.avaliados.filter((d) => d.situacao === 'ativo');
  const desafiaveis = PESSOAS.filter((p) => !ativos.some((d) => d.desafiado === p))
    .map((p) => ({ pessoa: p, data_falta: faltas[p].filter((d) => !usadas.has(`${p} ${d}`)).at(-1) }))
    .filter((x) => x.data_falta);

  const { titulos, mudancas } = calcularTitulos(jogo, dados.dias, dados.titulos, semana);
  const { meses, mudancasMes } = calcularMeses(jogo, dados.dias, dados.escaladas ?? [], hoje);
  const contagem = { leo: 0, fran: 0, sofa: 0 };
  // Semana empatada: o título vai para os dois.
  for (const t of titulos) for (const id of t.campeao === 'empate' ? PESSOAS : [t.campeao]) if (id) contagem[id]++;

  const podio = ordem.map((id, i) => ({
    id, nome: NOMES[id], posicao: i + 1, colocacao: colocacao[id], pontos: pts[id], faltas: id === 'sofa' ? 0 : faltas[id].length,
  }));
  const preguicosos = fimDeSemana(hoje) ? [] : PESSOAS.filter((p) => jogo.registro[p].get(hoje)?.tipo === 'preguica');
  const contexto = { hoje, podio, desafiaveis, ativos, preguicosos };
  const limpar = (d) => ({
    id: d.id, desafiante: d.desafiante, desafiado: d.desafiado, desafio: textoDesafio(d, hoje), prenda: d.prenda, situacao: d.situacao, prazo: d.prazo ?? null,
  });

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
      titulos: { contagem, semanas: titulos.slice(-12).reverse(), meses: meses.slice(-12).reverse() },
      premios: dados.premios ?? [],
      desafios: jogo.avaliados.filter((d) => d.situacao !== 'anulado').slice(-8).reverse().map(limpar),
      opcoes: {
        desafio: dados.opcoes.filter((o) => o.tipo === 'desafio').map((o) => ({
          id: o.id, texto: o.texto, dias: Number(o.dias), treinos: Number(o.treinos),
          // Como aparece na hora de desafiar; no fim de semana não há desafio de "hoje".
          mostrar: desafioDe(o.texto, hoje), agora: !(fimDeSemana(hoje) && Number(o.dias) === 0),
        })),
        prenda: dados.opcoes.filter((o) => o.tipo === 'prenda').map((o) => ({ id: o.id, texto: o.texto })),
      },
    },
    mudancas,
    mudancasMes,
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

  const dias = intervalo(de, fim).map((data) => ({
    data,
    ...Object.fromEntries(PESSOAS.map((p) => [p, jogo.situacaoNoMes(p, data)])),
    // O desafio aparece no dia da falta, no dia em que foi lançado e no dia em que foi cumprido.
    desafios: desafios.filter((d) => [d.data_falta, d.criado_dia, d.cumprido_em].includes(data))
      .map((d) => ({ desafiante: d.desafiante, desafiado: d.desafiado, desafio: textoDesafio(d, hoje), prenda: d.prenda, situacao: d.situacao })),
  }));
  return {
    mes,
    primeiro: mesDe(comeco),
    atual: mesDe(hoje),
    hoje,
    dias,
    faltas: Object.fromEntries(PESSOAS.map((p) => [p, jogo.faltasDoMes(p, ate)])),
    treinos: Object.fromEntries(PESSOAS.map((p) => [p, dias.filter((d) => d[p] === 'treino').length])),
    estrelas: Object.fromEntries(PESSOAS.map((p) => [p, dias.filter((d) => d[p] === 'bonus').length])),
  };
}
