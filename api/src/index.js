// API do Pódio (Cloudflare Worker). É a única que fala com o banco.
import { abrirBanco } from './banco.js';
import { TOPO, calcularEstado, calcularCalendario, calcularEscalada, DIAS_UTEIS, SEMANAS_ABERTAS, semNovatos, estadoAntigo, escaladaAntiga } from './regras.js';
import { PESSOAS, NOMES, ARTIGO, participante, nomeDoPin, chaves } from './participantes.js';
import { lerPlacar, gravarPlacar } from './esquema.js';
import { dataSP, somar, segundaDe, descanso, valida, mesDe, mesValido, fimDoMes } from './datas.js';

const MAX_ERROS = 5;
const BLOQUEIO_MS = 15 * 60 * 1000;
/** O app se identifica com este cabeçalho. Sem ele, é o app antigo, que só conhece 3 lugares. */
const CABECALHO = 'x-podio-versao';
const TIPOS = ['treino', 'doente', 'viagem', 'preguica'];

class Erro extends Error {
  constructor(status, mensagem, extra = {}) { super(mensagem); this.status = status; this.extra = extra; }
}
const responder = (corpo, status = 200) =>
  new Response(JSON.stringify(corpo), { status, headers: { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store' } });

const bytes = (t) => new TextEncoder().encode(t);
const hex = (b) => [...new Uint8Array(b)].map((x) => x.toString(16).padStart(2, '0')).join('');
const resumo = async (t) => hex(await crypto.subtle.digest('SHA-256', bytes(t)));
/** Compara sem revelar, pelo tempo de resposta, quantos números estão certos. */
async function iguais(a, b) {
  const [x, y] = await Promise.all([resumo(`pin:${a}`), resumo(`pin:${b}`)]);
  let dif = 0;
  for (let i = 0; i < x.length; i++) dif |= x.charCodeAt(i) ^ y.charCodeAt(i);
  return dif === 0;
}

async function lerCorpo(req) {
  const t = await req.text();
  if (t.length > 4000) throw new Erro(413, 'Pedido grande demais.');
  try {
    const c = JSON.parse(t || '{}');
    if (c && typeof c === 'object' && !Array.isArray(c)) return c;
  } catch { /* cai no erro abaixo */ }
  throw new Erro(400, 'Pedido inválido.');
}

async function entrar(req, env, banco, agora) {
  const { quem, pin, aparelho } = await lerCorpo(req);
  const certo = quem === 'tv' || PESSOAS.includes(quem) ? env[nomeDoPin(quem)] : null;
  if (!certo) throw new Erro(400, 'Escolha quem é você.');
  if (!/^\d{6}$/.test(pin ?? '')) throw new Erro(400, 'O PIN tem 6 números.');

  // A tentativa é contada ANTES de conferir o PIN, em um comando só. Assim,
  // mandar muitos pedidos ao mesmo tempo não dá tentativas extras.
  const [vaga, [estado]] = await banco.lote([
    [`UPDATE {tentativas} SET
        bloqueado_ate = CASE WHEN erros + 1 >= ${MAX_ERROS} THEN ? ELSE 0 END,
        erros = CASE WHEN erros + 1 >= ${MAX_ERROS} THEN 0 ELSE erros + 1 END
      WHERE quem = ? AND bloqueado_ate <= ? RETURNING erros`, agora + BLOQUEIO_MS, quem, agora],
    ['SELECT erros, bloqueado_ate FROM {tentativas} WHERE quem = ?', quem],
  ]);
  const bloqueado = () => new Erro(429, `Muitos erros. Tente de novo em ${Math.max(1, Math.ceil((estado.bloqueado_ate - agora) / 60000))} min.`, { bloqueado: true });
  if (!vaga.length) throw bloqueado();
  if (!(await iguais(pin, certo.trim()))) {
    if (estado.bloqueado_ate > agora) throw bloqueado();
    throw new Erro(401, `PIN errado. Restam ${MAX_ERROS - estado.erros} tentativas.`);
  }

  const chave = hex(crypto.getRandomValues(new Uint8Array(32)));
  const comandos = [
    ['UPDATE {tentativas} SET erros = 0, bloqueado_ate = 0 WHERE quem = ?', quem],
    ['INSERT INTO {aparelhos} (id, chave_hash, quem, nome, criado_em) VALUES (?, ?, ?, ?, ?)',
      crypto.randomUUID(), await resumo(chave), quem, String(aparelho ?? '').slice(0, 40), agora],
  ];
  if (quem !== 'tv') comandos.push(['UPDATE {pessoas} SET primeiro_login = ? WHERE id = ? AND primeiro_login IS NULL', dataSP(agora), quem]);
  await banco.lote(comandos);
  return responder({ chave, quem, agora, estado: await montarEstado(banco, agora, antigo(req)) });
}

async function autenticar(req, banco) {
  const chave = /^Bearer ([0-9a-f]{64})$/.exec(req.headers.get('authorization') ?? '')?.[1];
  const [linhas] = chave ? await banco.lote([['SELECT id, quem FROM {aparelhos} WHERE chave_hash = ?', await resumo(chave)]]) : [[]];
  if (!linhas.length) throw new Erro(401, 'Entre de novo com o seu PIN.', { sair: true });
  return linhas[0];
}

const antigo = (req) => !req.headers.get(CABECALHO);

export async function montarEstado(banco, agora, antigo = false) {
  // Basta ler o que ainda pode mudar: as semanas abertas e o mês delas.
  const limite = `COALESCE((SELECT date(MAX(semana), '-${SEMANAS_ABERTAS * 7 + 45} days') FROM {titulos}), '')`;
  const [pessoas, dias, desafios, configuracoes, titulos, opcoes, escaladas, premios] = await banco.lote([
    [`SELECT id, primeiro_login FROM {pessoas} WHERE id <> 'sofa'`],
    [`SELECT pessoa, data, tipo, marcado_em FROM {dias} WHERE data >= ${limite} ORDER BY data`],
    [`SELECT * FROM {desafios} WHERE criado_dia >= ${limite} ORDER BY criado_em`],
    ['SELECT desde, modo, meta FROM {configuracoes} ORDER BY desde'],
    ['SELECT semana, campeao, leo, fran, sofa, placar FROM {titulos} ORDER BY semana'],
    ['SELECT id, tipo, texto, dias, treinos FROM {opcoes} WHERE apagado = 0 ORDER BY ordem, id'],
    ['SELECT mes, vencedor, leo, fran, sofa, placar FROM {escaladas} ORDER BY mes'],
    ['SELECT degrau, texto FROM {premios} ORDER BY degrau'],
  ]);
  const dados = { pessoas, dias, desafios, configuracoes, titulos: titulos.map(lerPlacar), opcoes, escaladas: escaladas.map(lerPlacar), premios };
  // O que é gravado sai sempre da conta completa, qualquer que seja o app que pediu.
  const { estado, mudancas, mudancasMes } = calcularEstado(dados, agora);
  if (mudancas.length || mudancasMes.length) {
    await banco.lote([...mudancas.map((t) => gravarPlacar('titulos', 'semana', 'campeao', t)), ...mudancasMes.map((m) => gravarPlacar('escaladas', 'mes', 'vencedor', m))]);
  }
  return antigo ? estadoAntigo(calcularEstado(semNovatos(dados), agora).estado) : estado;
}

/** Tudo o que o calendário e a Escalada de um mês precisam ler. */
async function lerMes(mes, banco, agora, antigo) {
  if (!mesValido(mes) || mes > mesDe(dataSP(agora))) throw new Erro(400, 'Esse mês não existe no calendário.');
  // Folga dos dois lados: semanas que cruzam o mês e desafios que começaram ou terminaram fora dele.
  const [de, ate] = [somar(`${mes}-01`, -75), somar(fimDoMes(mes), 75)];
  const [pessoas, dias, desafios, configuracoes, [{ primeiro }], premios] = await banco.lote([
    [`SELECT id, primeiro_login FROM {pessoas} WHERE id <> 'sofa'`],
    ['SELECT pessoa, data, tipo, marcado_em FROM {dias} WHERE data BETWEEN ? AND ?', de, ate],
    ['SELECT * FROM {desafios} WHERE criado_dia BETWEEN ? AND ? ORDER BY criado_em', somar(de, 14), somar(ate, -60)],
    ['SELECT desde, modo, meta FROM {configuracoes} ORDER BY desde'],
    ['SELECT MIN(data) AS primeiro FROM {dias}'],
    ['SELECT degrau, texto FROM {premios} ORDER BY degrau'],
  ]);
  const dados = { pessoas, dias, desafios, configuracoes, premios, primeiroRegistro: primeiro };
  return antigo ? semNovatos(dados) : dados;
}

async function marcarDia(req, sessao, banco, agora) {
  const c = await lerCorpo(req);
  const pessoa = c.pessoa ?? sessao.quem;
  if (!PESSOAS.includes(pessoa)) throw new Erro(400, 'Escolha quem treinou.');
  if (sessao.quem !== 'tv' && pessoa !== sessao.quem) throw new Erro(403, `Só o celular d${ARTIGO[pessoa]} ${NOMES[pessoa]} pode mudar isso.`);
  const hoje = dataSP(agora);
  const data = c.data ?? hoje;
  if (!valida(data) || data > hoje) throw new Erro(400, 'Esse dia não pode ser marcado.');
  if (!participante(pessoa).desdeOInicio) {
    const [[p]] = await banco.lote([['SELECT primeiro_login FROM {pessoas} WHERE id = ?', pessoa]]);
    if (!p?.primeiro_login) throw new Erro(409, `${NOMES[pessoa]} ainda não entrou no jogo.`);
    if (data < p.primeiro_login) throw new Erro(400, `${NOMES[pessoa]} ainda não estava no jogo nesse dia.`);
  }
  // "atrasada" = marcada sem internet e enviada depois.
  if (data < somar(hoje, c.atrasada === true ? -30 : -6)) throw new Erro(400, 'Só dá para corrigir os últimos 7 dias.');
  const marcadoEm = Number.isSafeInteger(c.marcado_em) && c.marcado_em > 0 ? Math.min(c.marcado_em, agora) : agora;

  if (c.tipo === null && c.corrigir === true) {
    await banco.lote([['DELETE FROM {dias} WHERE pessoa = ? AND data = ?', pessoa, data]]);
    return { ja_marcado: false };
  }
  if (!TIPOS.includes(c.tipo)) throw new Erro(400, 'Marcação inválida.');
  const conflito = c.corrigir === true
    ? 'DO UPDATE SET tipo = excluded.tipo, marcado_em = excluded.marcado_em WHERE tipo <> excluded.tipo'
    // Quem marcou preguiça e se arrependeu pode treinar no mesmo dia.
    : `DO UPDATE SET tipo = excluded.tipo, marcado_em = excluded.marcado_em WHERE tipo = 'preguica' AND excluded.tipo <> 'preguica'`;
  const [novo, [atual]] = await banco.lote([
    [`INSERT INTO {dias} (pessoa, data, tipo, marcado_em) VALUES (?, ?, ?, ?) ON CONFLICT (pessoa, data) ${conflito} RETURNING tipo`, pessoa, data, c.tipo, marcadoEm],
    ['SELECT tipo FROM {dias} WHERE pessoa = ? AND data = ?', pessoa, data],
  ]);
  return { ja_marcado: !novo.length, tipo: atual.tipo };
}

async function desafiar(req, sessao, banco, agora) {
  if (!chaves.desafios) throw new Erro(409, 'Os desafios estão desligados.');
  const c = await lerCorpo(req);
  if (!PESSOAS.includes(c.desafiado)) throw new Erro(400, 'Escolha quem vai ser desafiado.');
  if (sessao.quem === c.desafiado) throw new Erro(403, 'Quem faltou não pode se desafiar.');
  const [pessoas, dias, desafios, configuracoes, [d], [p]] = await banco.lote([
    [`SELECT id, primeiro_login FROM {pessoas} WHERE id <> 'sofa'`],
    ['SELECT pessoa, data, tipo, marcado_em FROM {dias} WHERE data >= ?', somar(dataSP(agora), -80)],
    ['SELECT * FROM {desafios} WHERE criado_dia >= ?', somar(dataSP(agora), -80)],
    ['SELECT desde, modo, meta FROM {configuracoes} ORDER BY desde'],
    [`SELECT texto, dias, treinos FROM {opcoes} WHERE id = ? AND tipo = 'desafio' AND apagado = 0`, c.desafio],
    [`SELECT texto FROM {opcoes} WHERE id = ? AND tipo = 'prenda' AND apagado = 0`, c.prenda],
  ]);
  if (!d || !p) throw new Erro(400, 'Escolha o desafio e a prenda.');
  // Os títulos não importam aqui; o marcador evita recalcular semanas antigas.
  const titulos = [{ semana: segundaDe(dataSP(agora)), campeao: null }];
  const { estado } = calcularEstado({ pessoas, dias, desafios, configuracoes, titulos, opcoes: [] }, agora);
  const alvo = estado.faltas_desafiaveis[c.desafiado];
  if (!alvo) throw new Erro(409, `${NOMES[c.desafiado]} não tem falta para desafiar agora.`);
  const hoje = dataSP(agora);
  if (d.dias === 0 && descanso(hoje)) throw new Erro(409, 'Em dia de descanso não dá para desafiar para hoje. Escolha outro desafio.');
  if (d.dias === 0 && dias.some((x) => x.pessoa === c.desafiado && x.data === hoje && x.tipo !== 'preguica')) throw new Erro(409, 'O dia de hoje já foi marcado. Escolha outro desafio.');
  // Quem lança é o dono do celular; na TV, quem foi escolhido ou o primeiro que não foi desafiado.
  const podem = estado.pessoas.filter((id) => id !== c.desafiado);
  const desafiante = podem.find((id) => id === (sessao.quem === 'tv' ? c.desafiante : sessao.quem)) ?? podem[0];
  await banco.lote([
    [`INSERT INTO {desafios} (id, desafiante, desafiado, desafio, prenda, dias, treinos, data_falta, criado_dia, criado_em)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?) ON CONFLICT DO NOTHING`,
    crypto.randomUUID(), desafiante, c.desafiado, d.texto, p.texto, d.dias, d.treinos, alvo, hoje, agora],
  ]);
  return {};
}

function lerOpcao(c, tipo) {
  const texto = typeof c.texto === 'string' ? c.texto.replace(/\s+/g, ' ').trim() : '';
  if (!texto || texto.length > 30) throw new Erro(400, 'Escreva um texto de até 30 letras.');
  if (tipo === 'prenda') return [texto, null, null];
  const [dias, treinos] = [Number(c.dias), Number(c.treinos)];
  if (!Number.isInteger(dias) || dias < 0 || dias > 6 || !Number.isInteger(treinos) || treinos < 1 || treinos > Math.max(1, dias)) {
    throw new Erro(400, 'O prazo é curto para essa quantidade de treinos.');
  }
  return [texto, dias, treinos];
}

async function mudarPremio(req, degrau, banco) {
  if (degrau !== TOPO) throw new Erro(404, 'Só o topo tem prêmio.');
  const [texto] = lerOpcao(await lerCorpo(req), 'prenda');
  const [ok] = await banco.lote([['UPDATE {premios} SET texto = ? WHERE degrau = ? RETURNING degrau', texto, degrau]]);
  if (!ok.length) throw new Erro(404, 'Esse prêmio não existe.');
  return {};
}

async function mudarOpcoes(req, id, banco, agora) {
  if (req.method === 'POST' && !id) {
    const c = await lerCorpo(req);
    if (!['desafio', 'prenda'].includes(c.tipo)) throw new Erro(400, 'Lista inválida.');
    const valores = lerOpcao(c, c.tipo);
    const [novo] = await banco.lote([[
      `INSERT INTO {opcoes} (id, tipo, texto, dias, treinos, ordem) SELECT ?, ?, ?, ?, ?, ?
       WHERE (SELECT COUNT(*) FROM {opcoes} WHERE tipo = ? AND apagado = 0) < 30 RETURNING id`,
      crypto.randomUUID(), c.tipo, ...valores, Math.floor(agora / 1000), c.tipo]]);
    if (!novo.length) throw new Erro(409, 'A lista está cheia. Apague um item antes.');
    return {};
  }
  const [[item]] = await banco.lote([['SELECT tipo FROM {opcoes} WHERE id = ? AND apagado = 0', id]]);
  if (!item) throw new Erro(404, 'Esse item não existe mais.');
  if (req.method === 'PUT') {
    const valores = lerOpcao(await lerCorpo(req), item.tipo);
    await banco.lote([['UPDATE {opcoes} SET texto = ?, dias = ?, treinos = ? WHERE id = ?', ...valores, id]]);
  } else {
    const [ok] = await banco.lote([[
      `UPDATE {opcoes} SET apagado = 1 WHERE id = ? AND (SELECT COUNT(*) FROM {opcoes} WHERE tipo = ? AND apagado = 0) > 1 RETURNING id`, id, item.tipo]]);
    if (!ok.length) throw new Erro(409, 'Deixe pelo menos um item na lista.');
  }
  return {};
}

async function configurar(req, banco, agora) {
  const { modo, meta } = await lerCorpo(req);
  if (!['diario', 'meta'].includes(modo) || !Number.isInteger(meta) || meta < 1 || meta > DIAS_UTEIS) throw new Erro(400, 'Configuração inválida.');
  await banco.lote([['INSERT OR REPLACE INTO {configuracoes} (desde, modo, meta) VALUES (?, ?, ?)', segundaDe(dataSP(agora)), modo, meta]]);
  return {};
}

async function rotear(req, env, banco, agora) {
  const { pathname, searchParams } = new URL(req.url);
  const rota = `${req.method} ${pathname}`;
  if (rota === 'GET /saude') {
    await banco.lote([['SELECT COUNT(*) AS n FROM {pessoas}']]);
    return responder({ ok: true });
  }
  if (rota === 'POST /entrar') return entrar(req, env, banco, agora);

  const sessao = await autenticar(req, banco);
  if (rota === 'POST /sair') {
    await banco.lote([['DELETE FROM {aparelhos} WHERE id = ?', sessao.id]]);
    return responder({ ok: true });
  }
  if (rota === 'GET /calendario') {
    const mes = searchParams.get('mes');
    return responder({ quem: sessao.quem, agora, calendario: calcularCalendario(await lerMes(mes, banco, agora, antigo(req)), mes, agora) });
  }
  if (rota === 'GET /escalada') {
    const mes = searchParams.get('mes');
    const escalada = calcularEscalada(await lerMes(mes, banco, agora, antigo(req)), mes, agora);
    return responder({ quem: sessao.quem, agora, escalada: antigo(req) ? escaladaAntiga(escalada) : escalada });
  }
  let resultado;
  const premio = /^\/premios\/(\d{1,2})$/.exec(pathname);
  const opcao = /^\/opcoes(?:\/([\w-]{1,40}))?$/.exec(pathname);
  if (rota === 'GET /estado') resultado = {};
  else if (rota === 'POST /dias') resultado = await marcarDia(req, sessao, banco, agora);
  else if (rota === 'POST /desafios') resultado = await desafiar(req, sessao, banco, agora);
  else if (rota === 'PUT /configuracoes') resultado = await configurar(req, banco, agora);
  else if (premio && req.method === 'PUT') resultado = await mudarPremio(req, Number(premio[1]), banco);
  else if (opcao && (req.method === 'POST' ? !opcao[1] : ['PUT', 'DELETE'].includes(req.method) && opcao[1])) resultado = await mudarOpcoes(req, opcao[1], banco, agora);
  else throw new Erro(404, 'Endereço não encontrado.');
  return responder({ ...resultado, quem: sessao.quem, agora, estado: await montarEstado(banco, agora, antigo(req)) });
}

export async function tratar(req, env, buscar = fetch) {
  try {
    // Só a cópia de teste aceita uma hora inventada. A API de verdade nunca liga MODO_TESTE.
    const falsa = env.MODO_TESTE === '1' ? Number(req.headers.get('x-agora')) : 0;
    const agora = falsa || Date.now();
    const banco = abrirBanco({ url: env.TURSO_DATABASE_URL, token: env.TURSO_AUTH_TOKEN, prefixo: env.PREFIXO ?? '', buscar: (...a) => buscar(...a) });
    return await rotear(req, env, banco, agora);
  } catch (e) {
    if (e instanceof Erro) return responder({ erro: e.message, ...e.extra }, e.status);
    console.error(e.message);
    return responder({ erro: 'A API teve um problema. Tente de novo.' }, 500);
  }
}

export default { fetch: (req, env) => tratar(req, env) };
