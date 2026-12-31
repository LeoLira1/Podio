// Todas as contas do jogo. Função pura: recebe os registros e a hora, devolve o
// estado que os três aparelhos mostram. Nada de pontos fica gravado no banco.
import { dataSP, somar, descanso, feriado, segundaDe, intervalo, mesDe, mesSeguinte, fimDoMes } from './datas.js';
import { escolherManchete, textoBotao, textoDesafio, desafioDe } from './frases.js';
import { PARTICIPANTES, NOMES, chaves, vencedores, guardarVencedores } from './participantes.js';

const porPessoa = (ids, f) => Object.fromEntries(ids.map((id) => [id, f(id)]));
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
  /** Quem chega depois só entra no jogo no primeiro login, e nada antes dele conta. */
  const participam = PARTICIPANTES.filter((p) => p.desdeOInicio || inicio[p.id]);
  const jogadores = participam.map((p) => p.id);
  /** Quem já estava no jogo em `ate`: semanas e meses anteriores não ganham gente nova. */
  const jogavam = (ate) => participam.filter((p) => p.desdeOInicio || inicio[p.id] <= ate).map((p) => p.id);
  const registro = porPessoa(jogadores, () => new Map());
  for (const d of dias) if (registro[d.pessoa] && jogavam(d.data).includes(d.pessoa)) registro[d.pessoa].set(d.data, d);

  /** Regra que valia naquela semana: trocar o modo não mexe em semanas passadas. */
  const regraDe = (segunda) => {
    let r = { modo: 'diario', meta: 4 };
    for (const c of configuracoes) if (c.desde <= segunda) r = { modo: c.modo, meta: Math.min(DIAS_UTEIS, Number(c.meta)) };
    return r;
  };

  /** Preguiça é uma falta confessada: fica registrada, mas não justifica o dia. */
  const resolvido = (p, d) => registro[p].has(d) && registro[p].get(d).tipo !== 'preguica';

  /** Os dias da semana que valem: de segunda a sexta, menos os feriados. */
  const diasQueValem = (segunda) => intervalo(segunda, somar(segunda, 6)).filter((d) => !descanso(d));

  /**
   * Dias que valem e já acabaram sem treino nem justificativa. Antes
   * do primeiro login, dia sem marcação não conta, mas preguiça confessada conta.
   */
  const diasVazios = (p, segunda) =>
    diasQueValem(segunda).filter(
      (d) => d < hoje && !resolvido(p, d) && (registro[p].has(d) || (inicio[p] && d >= inicio[p])));

  /**
   * No modo meta, a semana tem (dias que valem - meta) folgas, e a meta nunca passa
   * dos dias que valem. Acabadas as folgas, a meta não
   * dá mais para alcançar e cada novo dia vazio é um treino que faltou.
   */
  const faltasDaSemana = (p, segunda) => {
    if (segunda < PRIMEIRA_SEMANA) return [];
    const { modo, meta } = regraDe(segunda);
    return diasVazios(p, segunda).slice(modo === 'meta' ? Math.max(0, diasQueValem(segunda).length - meta) : 0);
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
      // Dia de descanso não gasta o prazo nem conta para cumprir.
      if (descanso(dia)) continue;
      const tipo = registro[d.desafiado].get(dia)?.tipo;
      if (tipo === 'treino' && ++treinos >= dados.treinos) return { ...dados, situacao: 'cumprido', cumprido_em: dia, prazo: dia };
      prazo = dia;
      // Dia justificado não gasta o prazo.
      if (tipo !== 'doente' && tipo !== 'viagem') restam--;
    }
    return { ...dados, situacao: prazo < hoje ? 'vencido' : 'ativo', prazo };
  };
  const avaliados = desafios.filter((d) => registro[d.desafiado]).map(avaliarDesafio);

  const pontosDaSemana = (segunda) => {
    const ids = jogavam(somar(segunda, 6));
    const pts = porPessoa([...ids, 'sofa'], () => 0);
    const faltas = porPessoa(ids, (p) => new Set(faltasDaSemana(p, segunda)));
    for (const d of intervalo(segunda, somar(segunda, 6))) {
      for (const p of ids) {
        // Em dia de descanso o treino vale só uma estrela.
        if (registro[p].get(d)?.tipo === 'treino' && !descanso(d)) pts[p] += PONTOS;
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

  /** Ordem do pódio. Pessoas com os mesmos pontos ficam juntas (ver `colocacoes`). */
  const ordenar = (pts) => {
    const ordem = jogadores.filter((p) => p in pts).sort((a, b) => pts[b] - pts[a]);
    // O Sofá só passa de quem tem menos pontos do que ele.
    const i = ordem.findIndex((p) => pts[p] < pts.sofa);
    ordem.splice(i < 0 ? ordem.length : i, 0, 'sofa');
    return ordem;
  };

  /** A colocação de cada um. Pessoas empatadas dividem o lugar e o próximo pula: 1º, 1º, 3º, 4º. */
  const colocacoes = (pts) => {
    const ordem = ordenar(pts);
    return porPessoa(ordem, (id) => (id === 'sofa' ? ordem.indexOf(id) : ordem.findIndex((o) => o !== 'sofa' && pts[o] === pts[id])) + 1);
  };

  /** Quem ficou em 1º, já no formato que é gravado. Sem pontos, não há campeão. */
  const campeao = (pts) => {
    const col = colocacoes(pts);
    const ids = ordenar(pts).filter((id) => col[id] === 1);
    return pts[ids[0]] > 0 ? guardarVencedores(ids) : null;
  };

  /** O que mostrar em um dia. Só esta função decide o que é falta, no pódio e no calendário. */
  const situacao = (p, d) => {
    const reg = registro[p].get(d);
    if (descanso(d)) return reg?.tipo === 'treino' ? 'bonus' : 'folga';
    if (faltasDaSemana(p, segundaDe(d)).includes(d)) return 'falta';
    if (reg) return reg.tipo;
    if (d >= hoje || !inicio[p] || d < inicio[p]) return 'futuro';
    return 'folga'; // folga da meta semanal
  };

  /** No mês, dia que ainda vem, hoje sem marcação ou antes do primeiro uso: "aberto". */
  const situacaoNoMes = (p, d) => {
    const aberto = !descanso(d) && !registro[p].has(d) && (d >= hoje || !inicio[p] || d < inicio[p]);
    return aberto ? 'futuro' : situacao(p, d);
  };

  return { jogadores, jogavam, situacao, situacaoNoMes, inicio, registro, regraDe, faltasDaSemana, faltasDoMes, avaliados, pontosDaSemana, ordenar, colocacoes, campeao };
}

/** A linha gravada está igual à calculada? O antigo "empate" é o mesmo que "leo+fran". */
const igual = (g, t, quem) => Object.keys({ ...g, ...t }).every((k) =>
  (k === quem ? vencedores(g[k]).join() === vencedores(t[k]).join() : (g[k] ?? null) === (t[k] ?? null)));
const datasDe = (jogo, dias) => [...jogo.jogadores.map((p) => jogo.inicio[p]), ...dias.map((d) => d.data)].filter(Boolean).sort();

/** Campeão de cada semana encerrada a partir de `desde`. */
function calcularTitulos(jogo, dias, titulosGravados, semanaAtual) {
  const ultima = titulosGravados.map((t) => t.semana).sort().at(-1);
  const comecos = datasDe(jogo, dias);
  if (!comecos.length) return { titulos: titulosGravados, mudancas: [] };
  const desde = ultima ? somar(ultima, -7 * (SEMANAS_ABERTAS - 1)) : segundaDe(comecos[0]);
  const gravado = new Map(titulosGravados.map((t) => [t.semana, t]));
  const titulos = titulosGravados.filter((t) => t.semana < desde);
  const mudancas = [];
  for (let s = desde; s < semanaAtual; s = somar(s, 7)) {
    if (somar(s, 6) < comecos[0] && !gravado.has(s)) continue;
    const pts = jogo.pontosDaSemana(s);
    const t = { semana: s, campeao: jogo.campeao(pts), ...pts };
    titulos.push(t);
    const g = gravado.get(s);
    if (!g || !igual(g, t, 'campeao')) mudancas.push(t);
  }
  return { titulos, mudancas };
}

/** Quem fica na frente entre os que têm a maior altura. Pessoa empatada com o Sofá ganha dele. */
function maisAlto(degraus, minimo) {
  const maior = Math.max(...Object.values(degraus));
  if (maior < minimo) return null;
  const pessoas = Object.keys(degraus).filter((id) => id !== 'sofa' && degraus[id] === maior);
  return guardarVencedores(pessoas) ?? 'sofa';
}

/**
 * A montanha do mês: treino de segunda a sexta sobe 1, falta sobe o Sofá e
 * desafio cumprido sobe 1 extra. Ninguém desce; quem chega ao topo fica nele.
 */
function subir(jogo, mes, hoje) {
  const ids = jogo.jogavam(fimDoMes(mes));
  const degraus = porPessoa([...ids, 'sofa'], () => 0);
  let vencedor = null, venceu_em = null;
  const dias = intervalo(`${mes}-01`, fimDoMes(mes)).map((data) => {
    const fez = porPessoa(ids, (p) => jogo.situacaoNoMes(p, data));
    const cumpridos = jogo.avaliados.filter((d) => d.cumprido_em === data && ids.includes(d.desafiado)).map((d) => d.desafiado);
    for (const p of ids) {
      if (fez[p] === 'treino') degraus[p]++;
      if (fez[p] === 'falta') degraus.sofa++;
    }
    for (const p of cumpridos) degraus[p]++;
    for (const id in degraus) degraus[id] = Math.min(TOPO, degraus[id]);
    if (!vencedor && (vencedor = maisAlto(degraus, TOPO))) venceu_em = data;
    return { data, ...fez, descanso: descanso(data), feriado: feriado(data), degraus: { ...degraus }, cumpridos };
  });
  // Mês encerrado sem ninguém no topo: vence quem está mais alto.
  if (!vencedor && mes < mesDe(hoje) && (vencedor = maisAlto(degraus, 1))) venceu_em = fimDoMes(mes);
  const aquecimento = mes < PRIMEIRA_ESCALADA;
  return { ids, dias, degraus, aquecimento, vencedor: aquecimento ? null : vencedor, venceu_em: aquecimento ? null : venceu_em };
}

/** Vencedor de cada mês. Os encerrados há pouco são refeitos, porque um dia pode ser corrigido. */
function calcularMeses(jogo, dias, gravados, hoje) {
  const [comeco] = datasDe(jogo, dias);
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
    if (!g || !igual(g, m, 'vencedor')) mudancasMes.push(m);
  }
  return { meses, mudancasMes };
}

/** Desafios que aparecem nas telas. Com a chave desligada, nenhum; pontos e degraus deles continuam. */
const aMostrar = (jogo) => (chaves.desafios ? jogo.avaliados.filter((d) => d.situacao !== 'anulado') : []);

/** O filme do mês: a situação de cada dia e onde cada um estava no fim dele. */
export function calcularEscalada(dados, mes, agora) {
  const hoje = dataSP(agora);
  const jogo = criarJogo(dados, hoje);
  const { ids, dias, degraus, aquecimento, vencedor, venceu_em } = subir(jogo, mes, hoje);
  const desafios = aMostrar(jogo);
  // Com 3 faltas na semana o bonequinho envelhece, como no pódio.
  const velhinhos = (d) => ids.filter((p) => jogo.faltasDaSemana(p, segundaDe(d)).filter((x) => x <= d).length >= 3);
  return {
    mes, pessoas: ids, atual: mesDe(hoje), hoje, topo: TOPO, acampamentos: ACAMPAMENTOS, aquecimento, vencedor, venceu_em, degraus,
    dias: dias.map((d) => ({
      ...d,
      velhinhos: velhinhos(d.data),
      desafios: desafios.filter((x) => x.criado_dia === d.data).map((x) => ({ desafiante: x.desafiante, desafiado: x.desafiado, desafio: desafioDe(x.desafio, x.criado_dia) })),
    })),
    estrelas: porPessoa(ids, (p) => dias.filter((d) => d[p] === 'bonus').length),
    alcancados: porPessoa(ids, (p) => [...ACAMPAMENTOS, TOPO].filter((n) => degraus[p] >= n)),
    premios: premiosAMostrar(dados.premios),
  };
}

const comNomes = (linha, quem) => ({ ...linha, [quem]: guardarVencedores(vencedores(linha[quem])) });

export function calcularEstado(dados, agora) {
  const hoje = dataSP(agora);
  const semana = segundaDe(hoje);
  const jogo = criarJogo(dados, hoje);
  const pts = jogo.pontosDaSemana(semana);
  const ordem = jogo.ordenar(pts);
  const colocacao = jogo.colocacoes(pts);
  const { situacao, jogadores } = jogo;
  const faltas = porPessoa(jogadores, (p) => jogo.faltasDaSemana(p, semana));
  const mes = porPessoa(jogadores, (p) => jogo.faltasDoMes(p, hoje));

  const usadas = new Set(jogo.avaliados.filter((d) => d.situacao !== 'anulado').map((d) => `${d.desafiado} ${d.data_falta}`));
  const ativos = aMostrar(jogo).filter((d) => d.situacao === 'ativo');
  const desafiaveis = (chaves.desafios ? jogadores : []).filter((p) => !ativos.some((d) => d.desafiado === p))
    .map((p) => ({ pessoa: p, data_falta: faltas[p].filter((d) => !usadas.has(`${p} ${d}`)).at(-1) }))
    .filter((x) => x.data_falta);

  const { titulos, mudancas } = calcularTitulos(jogo, dados.dias, dados.titulos, semana);
  const { meses, mudancasMes } = calcularMeses(jogo, dados.dias, dados.escaladas ?? [], hoje);
  const contagem = porPessoa([...jogadores, 'sofa'], () => 0);
  // Semana empatada: o título vai para todos os que empataram.
  for (const t of titulos) for (const id of vencedores(t.campeao)) if (id in contagem) contagem[id]++;

  const podio = ordem.map((id, i) => ({
    id, nome: NOMES[id], posicao: i + 1, colocacao: colocacao[id], pontos: pts[id], faltas: id === 'sofa' ? 0 : faltas[id].length,
  }));
  const preguicosos = descanso(hoje) ? [] : jogadores.filter((p) => jogo.registro[p].get(hoje)?.tipo === 'preguica');
  const contexto = { hoje, podio, desafiaveis, ativos, preguicosos, desafios: chaves.desafios };
  const limpar = (d) => ({
    id: d.id, desafiante: d.desafiante, desafiado: d.desafiado, desafio: textoDesafio(d, hoje), prenda: d.prenda, situacao: d.situacao, prazo: d.prazo ?? null,
  });

  return {
    estado: {
      hoje,
      semana,
      pessoas: jogadores,
      // O app guarda esta lista para saber os dias de descanso também sem internet.
      feriados: Object.fromEntries(intervalo(somar(semana, -7), somar(hoje, 400)).filter(feriado).map((d) => [d, feriado(d)])),
      regra: jogo.regraDe(semana),
      manchete: escolherManchete(contexto),
      podio,
      dias: porPessoa(jogadores, (p) => intervalo(semana, somar(semana, 6)).map((d) => situacao(p, d))),
      mes,
      botao: { texto: textoBotao(contexto), ativo: ativos.length > 0 },
      desafiaveis: desafiaveis.map((d) => d.pessoa),
      faltas_desafiaveis: Object.fromEntries(desafiaveis.map((d) => [d.pessoa, d.data_falta])),
      ultimos: porPessoa(jogadores, (p) => intervalo(somar(hoje, -6), hoje).filter((d) => jogo.jogavam(d).includes(p)).map((data) => ({ data, situacao: situacao(p, data) }))),
      titulos: { contagem, semanas: titulos.slice(-12).reverse().map((t) => comNomes(t, 'campeao')), meses: meses.slice(-12).reverse().map((m) => comNomes(m, 'vencedor')) },
      premios: premiosAMostrar(dados.premios),
      desafios: aMostrar(jogo).slice(-8).reverse().map(limpar),
      opcoes: {
        desafio: dados.opcoes.filter((o) => o.tipo === 'desafio').map((o) => ({
          id: o.id, texto: o.texto, dias: Number(o.dias), treinos: Number(o.treinos),
          // Como aparece na hora de desafiar; em dia de descanso não há desafio de "hoje".
          mostrar: desafioDe(o.texto, hoje), agora: !(descanso(hoje) && Number(o.dias) === 0),
        })),
        prenda: dados.opcoes.filter((o) => o.tipo === 'prenda').map((o) => ({ id: o.id, texto: o.texto })),
      },
    },
    mudancas,
    mudancasMes,
  };
}

/**
 * Só o topo tem prêmio. Os acampamentos vão com um nome neutro, porque o app até
 * a versão 1.0.17 mostra esse texto; o que estava gravado continua no banco.
 */
const premiosAMostrar = (premios = []) =>
  premios.map((p, i) => (p.degrau === TOPO ? p : { ...p, texto: `Acampamento ${i + 1}` }));

/**
 * O mês inteiro, dia a dia, com a mesma conta do pódio. `primeiroRegistro` é a
 * data mais antiga marcada (pode ser antes do primeiro login).
 */
export function calcularCalendario(dados, mes, agora) {
  const hoje = dataSP(agora);
  const jogo = criarJogo(dados, hoje);
  const comeco = [...jogo.jogadores.map((p) => jogo.inicio[p]), dados.primeiroRegistro].filter(Boolean).sort()[0] ?? hoje;
  const [de, fim] = [`${mes}-01`, fimDoMes(mes)];
  const ate = fim < hoje ? fim : hoje;
  const desafios = aMostrar(jogo);
  const ids = jogo.jogavam(fim);

  const dias = intervalo(de, fim).map((data) => ({
    data,
    ...porPessoa(ids, (p) => jogo.situacaoNoMes(p, data)),
    descanso: descanso(data),
    feriado: feriado(data),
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
    pessoas: ids,
    faltas: porPessoa(ids, (p) => jogo.faltasDoMes(p, ate)),
    treinos: porPessoa(ids, (p) => dias.filter((d) => d[p] === 'treino').length),
    estrelas: porPessoa(ids, (p) => dias.filter((d) => d[p] === 'bonus').length),
  };
}

// ------------------------------------------------- app de antes da lista de pessoas

const PRIMEIROS = PARTICIPANTES.filter((p) => p.desdeOInicio).map((p) => p.id);

/** Os mesmos registros sem quem chegou depois: o app antigo só conhece os três lugares. */
export function semNovatos(dados) {
  const [so, fora] = [(l, k) => (l ?? []).filter((x) => PRIMEIROS.includes(x[k])), PARTICIPANTES.filter((p) => !p.desdeOInicio).map((p) => p.id)];
  const linhas = (l, quem) => (l ?? []).map((linha) => {
    const r = Object.fromEntries(Object.entries(linha).filter(([k]) => !fora.includes(k)));
    // Se alguém de fora venceu, vale quem ficou na frente entre os que o app conhece.
    if (vencedores(r[quem]).some((id) => fora.includes(id))) {
      r[quem] = maisAlto(Object.fromEntries([...PRIMEIROS, 'sofa'].map((id) => [id, r[id]])), 1);
    }
    return r;
  });
  return {
    ...dados, pessoas: so(dados.pessoas, 'id'), dias: so(dados.dias, 'pessoa'), desafios: so(dados.desafios, 'desafiado'),
    titulos: linhas(dados.titulos, 'campeao'), escaladas: linhas(dados.escaladas, 'vencedor'),
  };
}
const nomeAntigo = (v) => (vencedores(v).length > 1 ? 'empate' : v);
export function estadoAntigo(e) {
  const trocar = (l, quem) => l.map((x) => ({ ...x, [quem]: nomeAntigo(x[quem]) }));
  return { ...e, titulos: { ...e.titulos, semanas: trocar(e.titulos.semanas, 'campeao'), meses: trocar(e.titulos.meses, 'vencedor') } };
}
export const escaladaAntiga = (e) => ({ ...e, vencedor: nomeAntigo(e.vencedor) });
