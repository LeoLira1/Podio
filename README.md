# Pódio

Desafio de academia entre o Leo, a Fran e o Sofá. Um APK só para os celulares e a Google TV.

**Baixar:** [última versão do podio.apk](https://github.com/LeoLira1/Podio/releases/latest/download/podio.apk)

## Instalar

- **Celular:** abra o link acima no Chrome, baixe e toque no arquivo. Se o Android pedir, permita
  "instalar apps desconhecidos" para o Chrome.
- **Google TV:** instale o app "Downloader" pela Play Store da TV, permita que ele instale apps
  desconhecidos e abra o link do APK nele.
- **Atualizar:** instale a versão nova por cima. Não precisa desinstalar nem digitar o PIN de novo.

## Como funciona

App Flutter (`app/`) → API na Cloudflare (`api/`) → banco Turso `podio`.
Só a API fala com o banco, e só ela calcula pontos, faltas e ordem.

- O desafio vale de segunda a sexta. Treino: +10. Falta: -10, e +10 para o Sofá. Conta depois da meia-noite.
- Sábado e domingo são descanso, nunca falta. Treinar neles dá uma estrela, sem ponto.
- Leo e Fran com os mesmos pontos dividem a colocação, a coroa e o título da semana.
- "Meta semanal" (em Configurações) dá `5 - meta` folgas por semana. A semana de 21/12/2026 foi de teste e não tem faltas.
- Doente e viagem justificam o dia. Preguiça é falta confessada.
- Domingo sai o campeão; segunda zera os pontos.
- Com 3 faltas ou mais na semana, o avatar vira velhinho até segunda ou até uma correção.
- O calendário (`GET /calendario?mes=AAAA-MM`) usa a mesma conta de faltas do pódio.
- Desafio cumprido devolve 10 pontos e tira 10 do Sofá, na semana em que foi cumprido. Fim de semana
  não gasta o prazo: "amanhã" lançado de sexta a domingo vale para segunda.

### Escalada do mês

Uma montanha de 16 degraus (`TOPO` em `api/src/regras.js`), com acampamentos em 4, 8 e 12. A conta é a
mesma do pódio e do calendário, em `GET /escalada?mes=AAAA-MM`.

- Treino de segunda a sexta sobe 1. Falta sobe o Sofá. Desafio cumprido sobe 1 extra. Ninguém desce,
  a não ser que um dia seja corrigido. Fim de semana só dá estrela.
- Vence quem chegar primeiro ao topo, ou quem estiver mais alto no fim do mês. Leo e Fran podem vencer
  juntos; empatados com o Sofá, ganham dele. Dezembro de 2026 é aquecimento, sem vencedor.
- Na TV: seta para a esquerda no pódio. OK toca e pausa o filme do mês. Depois de um treino ou de uma
  falta ela abre sozinha por uns 12 segundos (dá para desligar em Configurações).
- No celular: botão "Escalada". Deitado, ocupa a tela toda.
- Os prêmios são trocados em Configurações; as bandeiras de cada mês ficam em Títulos.
- Os exemplos da demonstração são gerados por `node api/scripts/escalada_demo.mjs`, com a conta da API.

## Segredos (Settings → Secrets and variables → Actions)

| Nome | O que é |
|---|---|
| `TURSO_DATABASE_URL` | endereço do banco `podio` |
| `TURSO_AUTH_TOKEN` | chave do banco `podio` |
| `CLOUDFLARE_API_TOKEN` | chave da Cloudflare (modelo "Edit Cloudflare Workers") |
| `CLOUDFLARE_ACCOUNT_ID` | número da conta Cloudflare |
| `PIN_LEO`, `PIN_FRAN`, `PIN_TV` | PINs de 6 números |
| `ASSINATURA_FRASE` | frase secreta que assina o APK. **Guarde e nunca mude.** |

Cada envio ao GitHub testa tudo. Com os segredos prontos, também cria as tabelas, faz o teste do
caminho completo em uma cópia separada, apaga os dados de teste, publica a API e o APK.
Para publicar de novo à mão: **Actions → Testar e publicar o Pódio → Run workflow**.

## Layout

`docs/layout.html` é o layout aprovado, usado no celular. `docs/calendario.html` é o do calendário
no celular e `docs/calendario_tv.html`, o da TV. `docs/escalada.html` é o da Escalada.
Um teste compara o app com os quatro (as imagens saem de `node docs/gerar_imagens.js`).
Na TV, as mesmas peças ficam deitadas para preencher a tela (`medidasTv` em `app/lib/podio/pintor.dart`).
