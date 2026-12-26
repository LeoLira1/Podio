import 'dart:convert';

import 'modelo.dart';

/// Os mesmos dados do HTML aprovado. Nada daqui vai para o banco, e os pontos
/// são só de exemplo (não seguem a conta de verdade).
Estado estadoDemo([CasoDemo caso = CasoDemo.leo]) => switch (caso) {
  CasoDemo.leo => _demoLeo(),
  CasoDemo.fran => _variar(_demoLeo(), _trocar),
  CasoDemo.dois => _variar(_demoLeo(), (j) {
    j['manchete']['texto'] = 'O sofá venceu os dois velhinhos!';
    j['podio'] = _podio([('sofa', 60, 0), ('fran', 20, 3), ('leo', 20, 3)]);
    j['dias']['fran'] = [...j['dias']['leo'] as List];
    j['ultimos']['fran'] = jsonDecode(jsonEncode(j['ultimos']['leo']));
    j['mes'] = {'leo': 9, 'fran': 5};
    j['botao']['texto'] = 'Leo e Fran, hora do desafio!';
    j['desafiaveis'] = ['leo', 'fran'];
  }),
};

enum CasoDemo { leo, fran, dois }

Estado _variar(Estado e, void Function(Map<String, dynamic>) f) {
  final j = _copia(e);
  f(j);
  return Estado(j);
}

List<Map<String, dynamic>> _podio(List<(String, int, int)> l) => [
  for (final (i, (id, pts, f)) in l.indexed) {'id': id, 'nome': nomes[id], 'posicao': i + 1, 'pontos': pts, 'faltas': f},
];

/// O exemplo do Leo com a Fran no lugar dele.
void _trocar(Map<String, dynamic> j) {
  for (final p in j['podio'] as List) {
    if (p['id'] == 'sofa') continue;
    p['id'] = p['id'] == 'leo' ? 'fran' : 'leo';
    p['nome'] = nomes[p['id']];
  }
  for (final k in ['dias', 'mes', 'ultimos']) {
    j[k] = {'leo': j[k]['fran'], 'fran': j[k]['leo']};
  }
  j['manchete']['texto'] = (j['manchete']['texto'] as String).replaceAll('Leo', 'Fran');
  j['botao']['texto'] = 'Leo, desafie a Fran a levantar';
  j['desafiaveis'] = ['fran'];
}

const mesDemo = '2027-01';

/// Os mesmos dados de docs/calendario.html.
Calendario calendarioDemo() {
  const leo = [6, 7, 8, 13, 14, 20, 23, 27, 28], fran = [9, 21];
  String fez(int d, List<int> faltas) => d % 7 == 3 ? 'folga' : faltas.contains(d) ? 'falta' : 'treino';
  return Calendario({
    'mes': mesDemo, 'primeiro': mesDemo, 'atual': mesDemo,
    'dias': [
      for (var d = 1; d <= 31; d++)
        {
          'data': '$mesDemo-${'$d'.padLeft(2, '0')}',
          'leo': d == 15 ? 'doente' : fez(d, leo), 'fran': fez(d, fran),
          'desafios': [
            if (d == 8 || d == 9) {'desafiante': 'fran', 'desafiado': 'leo', 'desafio': 'treinar amanhã', 'prenda': 'lavar a louça', 'situacao': 'cumprido'},
          ],
        },
    ],
    'faltas': {'leo': 9, 'fran': 2}, 'treinos': {'leo': 16, 'fran': 24},
  });
}

Estado _demoLeo() => Estado({
  'hoje': '2027-03-13',
  'semana': '2027-03-08',
  'regra': {'modo': 'diario', 'meta': 4},
  'manchete': {'texto': 'Leo faltou 3 vezes e o sofá passou!', 'falta': true},
  'podio': [
    {'id': 'fran', 'nome': 'Fran', 'posicao': 1, 'pontos': 68, 'faltas': 0},
    {'id': 'sofa', 'nome': 'Sofá', 'posicao': 2, 'pontos': 30, 'faltas': 0},
    {'id': 'leo', 'nome': 'Leo', 'posicao': 3, 'pontos': 20, 'faltas': 3},
  ],
  'dias': {
    'leo': ['treino', 'treino', 'falta', 'falta', 'falta', 'futuro', 'folga'],
    'fran': ['treino', 'treino', 'treino', 'treino', 'treino', 'futuro', 'folga'],
  },
  'mes': {'leo': 9, 'fran': 2},
  'botao': {'texto': 'Fran, desafie o Leo a levantar', 'ativo': false},
  'desafiaveis': ['leo'],
  'ultimos': {
    for (final p in ['leo', 'fran'])
      p: [
        for (var i = 0; i < 7; i++)
          {
            'data': '2027-03-${'${7 + i}'.padLeft(2, '0')}',
            'situacao': i == 0
                ? 'folga'
                : i == 6
                ? 'futuro'
                : p == 'leo' && i >= 3
                ? 'falta'
                : 'treino',
          },
      ],
  },
  'titulos': {
    'contagem': {'leo': 2, 'fran': 4, 'sofa': 1},
    'semanas': [
      {'semana': '2027-03-01', 'campeao': 'fran', 'leo': 20, 'fran': 50, 'sofa': 30},
      {'semana': '2027-02-22', 'campeao': 'sofa', 'leo': 10, 'fran': 20, 'sofa': 60},
      {'semana': '2027-02-15', 'campeao': 'leo', 'leo': 60, 'fran': 40, 'sofa': 10},
    ],
  },
  'desafios': <dynamic>[],
  'opcoes': {
    'desafio': [
      {'id': 'd1', 'texto': 'treinar amanhã', 'dias': 1, 'treinos': 1},
      {'id': 'd2', 'texto': 'treinar 2 dias seguidos', 'dias': 2, 'treinos': 2},
    ],
    'prenda': [
      {'id': 'p1', 'texto': 'lavar a louça'},
      {'id': 'p2', 'texto': 'fazer o café da manhã'},
    ],
  },
});

Map<String, dynamic> _copia(Estado e) =>
    jsonDecode(jsonEncode(e.json)) as Map<String, dynamic>;

/// O instante antes da última falta, para a demonstração começar com a animação.
Estado estadoDemoAntes([CasoDemo caso = CasoDemo.leo]) {
  if (caso == CasoDemo.fran) return _variar(estadoDemoAntes(), _trocar);
  if (caso == CasoDemo.dois) {
    return _variar(estadoDemo(caso), (j) {
      j['manchete']['texto'] = 'Leo e Fran faltaram. Festa do sofá!';
      j['podio'] = _podio([('sofa', 40, 0), ('fran', 30, 2), ('leo', 30, 2)]);
      j['dias']['leo'][4] = j['dias']['fran'][4] = 'futuro';
      j['mes'] = {'leo': 8, 'fran': 4};
    });
  }
  final j = _copia(estadoDemo());
  j['manchete']['texto'] = 'Leo faltou 2 vezes. O sofá viu!';
  j['podio'] = [
    {'id': 'fran', 'nome': 'Fran', 'posicao': 1, 'pontos': 68, 'faltas': 0},
    {'id': 'leo', 'nome': 'Leo', 'posicao': 2, 'pontos': 30, 'faltas': 2},
    {'id': 'sofa', 'nome': 'Sofá', 'posicao': 3, 'pontos': 20, 'faltas': 0},
  ];
  j['dias']['leo'][4] = 'futuro';
  j['mes']['leo'] = 8;
  return Estado(j);
}

/// Marca o sábado da demonstração, só na memória.
Estado demoMarcar(Estado e, String pessoa, String? tipo) {
  final j = _copia(e);
  final antes = j['dias'][pessoa][5] as String;
  j['dias'][pessoa][5] = tipo ?? 'futuro';
  j['ultimos'][pessoa][6]['situacao'] = tipo ?? 'futuro';
  final podio = (j['podio'] as List).cast<Map<String, dynamic>>();
  final p = podio.firstWhere((x) => x['id'] == pessoa);
  p['pontos'] = (p['pontos'] as int) +
      (tipo == 'treino' ? 10 : 0) - (antes == 'treino' ? 10 : 0);
  final ordem = [...podio]..sort((a, b) {
    final d = (b['pontos'] as int).compareTo(a['pontos'] as int);
    return d != 0 ? d : (a['id'] == 'sofa' ? 1 : 0) - (b['id'] == 'sofa' ? 1 : 0);
  });
  for (final (i, x) in ordem.indexed) {
    x['posicao'] = i + 1;
  }
  j['podio'] = ordem;
  return Estado(j);
}

Estado demoDesafiar(Estado e, String pessoa, String desafio, String prenda) {
  final j = _copia(e);
  j['botao'] = {'texto': '${nomes[pessoa]}: $desafio ou $prenda', 'ativo': true};
  (j['desafiaveis'] as List).remove(pessoa);
  return Estado(j);
}
