import 'dart:convert';

import 'demo_escalada.dart';
import 'modelo.dart';

/// Os mesmos dados do HTML aprovado. Nada daqui vai para o banco, e os pontos
/// são só de exemplo (não seguem a conta de verdade).
///
/// Com [flavio] falso, o pódio de 3 lugares, de antes do primeiro login dele.
Estado estadoDemo([CasoDemo caso = CasoDemo.leo, bool flavio = true]) => flavio ? _comFlavio(_estadoDe(caso), caso) : _estadoDe(caso);

Estado _estadoDe(CasoDemo caso) => switch (caso) {
  CasoDemo.leo => _demoLeo(),
  CasoDemo.fran => _variar(_demoLeo(), _trocar),
  CasoDemo.dois => _variar(_demoLeo(), (j) {
    j['manchete']['texto'] = 'O sofá venceu os dois velhinhos!';
    j['podio'] = _podio([('sofa', 60, 0), ('fran', 20, 3), ('leo', 20, 3)], empate: 2);
    j['dias']['fran'] = [...j['dias']['leo'] as List];
    j['ultimos']['fran'] = jsonDecode(jsonEncode(j['ultimos']['leo']));
    j['mes'] = {'leo': 9, 'fran': 5};
    j['botao']['texto'] = 'Fran e Leo, faltam 40 pontos para alcançar o Sofá!';
  }),
  CasoDemo.empate => _variar(_semFaltas(), (j) {
    j['manchete']['texto'] = 'Empate! A coroa é de Leo e Fran!';
    j['podio'] = _podio([('leo', 50, 0), ('fran', 50, 0), ('sofa', 0, 0)], empate: 1);
    j['botao']['texto'] = 'Leo e Fran, o Sofá está a 50 pontos de vocês!';
  }),
  CasoDemo.estrela => _variar(_semFaltas(), (j) {
    j['dias']['fran'][5] = j['ultimos']['fran'][6]['situacao'] = 'bonus';
  }),
};

/// Semana em que a Fran está na frente e ninguém faltou.
Estado _semFaltas() => _variar(_demoLeo(), (j) {
  j['manchete'] = {'texto': 'Semana sem faltas! Descanso merecido!', 'falta': false};
  j['podio'] = _podio([('fran', 60, 0), ('leo', 50, 0), ('sofa', 0, 0)]);
  j['dias']['leo'] = [...j['dias']['fran'] as List];
  j['ultimos']['leo'] = jsonDecode(jsonEncode(j['ultimos']['fran']));
  j['mes'] = {'leo': 1, 'fran': 1};
  j['botao']['texto'] = 'Leo, faltam 10 pontos para alcançar a Fran!';
});

enum CasoDemo { leo, fran, dois, empate, estrela }

Estado _variar(Estado e, void Function(Map<String, dynamic>) f) {
  final j = _copia(e);
  f(j);
  return Estado(j);
}

/// [empate] é a colocação que Leo e Fran dividem.
List<Map<String, dynamic>> _podio(List<(String, int, int)> l, {int? empate}) => [
  for (final (i, (id, pts, f)) in l.indexed)
    {'id': id, 'nome': nomes[id], 'posicao': i + 1, 'colocacao': id == 'sofa' ? i + 1 : empate ?? i + 1, 'pontos': pts, 'faltas': f},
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
  j['botao']['texto'] = 'Fran, faltam 10 pontos para alcançar o Sofá!';
}

/// O Flávio nos mesmos exemplos: em 4º, no chão, ou empatado com os outros.
Estado _comFlavio(Estado e, CasoDemo caso, {bool antes = false}) => _variar(e, (j) {
  final podio = (j['podio'] as List).cast<Map<String, dynamic>>();
  final (pontos, faltas, mes) = switch (caso) {
    CasoDemo.leo || CasoDemo.fran => (10, 0, 4),
    CasoDemo.dois => antes ? (30, 2, 5) : (20, 3, 6),
    CasoDemo.empate => (50, 0, 2),
    CasoDemo.estrela => (40, 0, 2),
  };
  final eu = {'id': 'flavio', 'nome': nomes['flavio'], 'pontos': pontos, 'faltas': faltas};
  // Entra depois das pessoas com os mesmos pontos e antes do Sofá empatado.
  final i = podio.indexWhere((p) => p['pontos'] as int < pontos);
  podio.insert(i < 0 ? podio.length : i, eu);
  for (final (n, p) in podio.indexed) {
    p['posicao'] = n + 1;
    p['colocacao'] = podio.indexWhere((x) => p['id'] == 'sofa' ? x['id'] == 'sofa' : x['id'] != 'sofa' && x['pontos'] == p['pontos']) + 1;
  }
  j['pessoas'] = ['leo', 'fran', 'flavio'];
  // No exemplo em que ele está em 4º, viajou quase a semana toda.
  final viajou = pontos == 10, treinou = viajou ? 1 : 5 - faltas;
  j['dias']['flavio'] = [for (var d = 0; d < 7; d++) d > 4 ? 'folga' : d < treinou ? 'treino' : viajou ? 'viagem' : antes && d == 4 ? 'futuro' : 'falta'];
  j['ultimos']['flavio'] = [for (final (n, d) in (j['ultimos']['leo'] as List).indexed) {'data': d['data'], 'situacao': n == 0 ? 'folga' : j['dias']['flavio'][n - 1]}];
  j['mes']['flavio'] = mes;
  j['titulos']['contagem']['flavio'] = 1;
  (j['titulos']['semanas'] as List).first['flavio'] = 40;
  final novo = {
    'O sofá venceu os dois velhinhos!': 'O sofá venceu os três velhinhos!',
    'Leo e Fran faltaram. Festa do sofá!': 'Leo, Fran e Flávio faltaram. Festa do sofá!',
    'Empate! A coroa é de Leo e Fran!': 'Empate! A coroa é de Leo, Fran e Flávio!',
  };
  j['manchete']['texto'] = novo[j['manchete']['texto']] ?? j['manchete']['texto'];
  if (caso == CasoDemo.dois) j['botao']['texto'] = 'Leo, Fran e Flávio, faltam 40 pontos para alcançar o Sofá!';
  if (caso == CasoDemo.empate) j['botao']['texto'] = 'Leo, Fran e Flávio, o Sofá está a 50 pontos de vocês!';
});

const mesDemo = '2027-01';

const hojeDemo = '$mesDemo-28';

/// Os mesmos dados de docs/calendario.html e docs/calendario_tv.html.
Calendario calendarioDemo([bool flavio = true]) {
  const marcas = {
    'leo': {7: 'falta', 8: 'falta', 13: 'falta', 20: 'falta', 27: 'falta', 15: 'doente', 9: 'bonus', 23: 'bonus'},
    'fran': {12: 'falta', 21: 'falta'},
    'flavio': {6: 'falta', 14: 'falta', 22: 'falta', 18: 'viagem', 19: 'viagem', 16: 'bonus'},
  };
  final quem = [for (final p in pessoas) if (marcas.containsKey(p) && (flavio || p != 'flavio')) p];
  bool descanso(int d) => d == 1 || DateTime.parse('$mesDemo-${'$d'.padLeft(2, '0')}').weekday > 5;
  String fez(int d, String p) => marcas[p]![d] ?? (descanso(d) ? 'folga' : d > 28 ? 'futuro' : 'treino');
  int conta(String p, String tipo) => [for (var d = 1; d <= 28; d++) if (fez(d, p) == tipo) d].length;
  return Calendario({
    'mes': mesDemo, 'primeiro': mesDemo, 'atual': mesDemo, 'pessoas': quem,
    'dias': [
      for (var d = 1; d <= 31; d++)
        {
          'data': '$mesDemo-${'$d'.padLeft(2, '0')}', 'descanso': descanso(d), 'feriado': d == 1 ? 'Ano-Novo' : null,
          for (final p in quem) p: fez(d, p),
          'desafios': <dynamic>[],
        },
    ],
    for (final (campo, tipo) in const [('faltas', 'falta'), ('treinos', 'treino'), ('estrelas', 'bonus')]) campo: {for (final p in quem) p: conta(p, tipo)},
  });
}

/// Antes e depois do último acontecimento, em um dos exemplos de
/// demo_escalada.dart (calculados pela conta da API).
(Escalada, Escalada) escaladaDemo(String caso) {
  final (antes, depois) = escaladasDemo[caso]!;
  Escalada ler(String t) => Escalada(jsonDecode(t) as Map<String, dynamic>);
  return (ler(antes), ler(depois));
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
    'leo': ['treino', 'treino', 'falta', 'falta', 'falta', 'folga', 'folga'],
    'fran': ['treino', 'treino', 'treino', 'treino', 'treino', 'folga', 'folga'],
  },
  'mes': {'leo': 9, 'fran': 2},
  'botao': {'texto': 'Leo, faltam 10 pontos para alcançar o Sofá!', 'ativo': false},
  'desafiaveis': ['leo'],
  'pessoas': ['leo', 'fran'],
  'feriados': <String, dynamic>{},
  'ultimos': {
    for (final p in ['leo', 'fran'])
      p: [
        for (var i = 0; i < 7; i++)
          {
            'data': '2027-03-${'${7 + i}'.padLeft(2, '0')}',
            'situacao': i == 0 || i == 6
                ? 'folga'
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
      {'id': 'd1', 'texto': 'treinar amanhã', 'mostrar': 'treinar na segunda', 'dias': 1, 'treinos': 1},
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
Estado estadoDemoAntes([CasoDemo caso = CasoDemo.leo, bool flavio = true]) => flavio ? _comFlavio(_antesDe(caso), caso, antes: true) : _antesDe(caso);

Estado _antesDe(CasoDemo caso) {
  if (caso == CasoDemo.fran) return _variar(_antesDe(CasoDemo.leo), _trocar);
  if (caso == CasoDemo.dois) {
    return _variar(_estadoDe(caso), (j) {
      j['manchete']['texto'] = 'Leo e Fran faltaram. Festa do sofá!';
      j['podio'] = _podio([('sofa', 40, 0), ('fran', 30, 2), ('leo', 30, 2)], empate: 2);
      j['dias']['leo'][4] = j['dias']['fran'][4] = 'futuro';
      j['mes'] = {'leo': 8, 'fran': 4};
    });
  }
  if (caso == CasoDemo.empate) {
    // A Fran estava na frente até o Leo treinar na sexta.
    return _variar(_estadoDe(caso), (j) {
      j['manchete']['texto'] = 'Treino em dia, sofá em apuros!';
      j['podio'] = _podio([('fran', 50, 0), ('leo', 40, 0), ('sofa', 0, 0)]);
      j['dias']['leo'][4] = 'futuro';
    });
  }
  if (caso == CasoDemo.estrela) {
    return _variar(_estadoDe(caso), (j) => j['dias']['fran'][5] = j['ultimos']['fran'][6]['situacao'] = 'folga');
  }
  final j = _copia(_demoLeo());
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

/// Marca o sábado da demonstração, só na memória. Treino ali é bônus: dá a
/// estrela e não mexe nos pontos.
Estado demoMarcar(Estado e, String pessoa, String? tipo) => _variar(e, (j) {
  j['dias'][pessoa][5] = j['ultimos'][pessoa][6]['situacao'] = tipo == 'treino' ? 'bonus' : 'folga';
});

Estado demoDesafiar(Estado e, String pessoa, String desafio, String prenda) {
  final j = _copia(e);
  j['botao'] = {'texto': '${nomes[pessoa]}: $desafio ou $prenda', 'ativo': true};
  (j['desafiaveis'] as List).remove(pessoa);
  return Estado(j);
}
