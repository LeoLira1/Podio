// A lista única de participantes da API. Para incluir alguém: uma linha aqui,
// uma em app/lib/participantes.dart (com os avatares) e o segredo PIN_<ID>.
// A ordem da lista é a ordem em que aparecem.
export const PARTICIPANTES = [
  // "desdeOInicio": já estava no jogo antes de existir a regra do primeiro login.
  { id: 'leo', nome: 'Leo', artigo: 'o', desdeOInicio: true },
  { id: 'fran', nome: 'Fran', artigo: 'a', desdeOInicio: true },
  { id: 'flavio', nome: 'Flávio', artigo: 'o' },
];

/** Desafios e prendas. Desligado, some das telas e a API recusa; nada é apagado. */
export const chaves = { desafios: false };

export const PESSOAS = PARTICIPANTES.map((p) => p.id);
export const NOMES = { ...Object.fromEntries(PARTICIPANTES.map((p) => [p.id, p.nome])), sofa: 'Sofá' };
export const ARTIGO = { ...Object.fromEntries(PARTICIPANTES.map((p) => [p.id, p.artigo])), sofa: 'o' };
export const participante = (id) => PARTICIPANTES.find((p) => p.id === id);
export const nomeDoPin = (quem) => `PIN_${quem.toUpperCase()}`;
/** Segredos com os PINs: um por pessoa e o da TV. */
export const PINS = [...PESSOAS, 'tv'].map(nomeDoPin);

/** "Leo", "Leo e Fran", "Leo, Fran e Flávio". */
export const listar = (textos) => (textos.length < 2 ? textos.join('') : `${textos.slice(0, -1).join(', ')} e ${textos.at(-1)}`);
export const juntar = (ids) => listar(ids.map((id) => NOMES[id]));

/** Quem venceu junto fica guardado como "leo+fran". O antigo "empate" era Leo e Fran. */
export const vencedores = (v) => (v === 'empate' ? ['leo', 'fran'] : v ? v.split('+') : []);
export const guardarVencedores = (ids) => ids.join('+') || null;
