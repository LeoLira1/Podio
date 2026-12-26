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

- Treino: +10. Falta (segunda a sábado): -10, e +10 para o Sofá. Conta depois da meia-noite.
- Doente e viagem justificam o dia. Preguiça é falta confessada.
- Domingo sai o campeão; segunda zera os pontos.
- Com 3 faltas ou mais na semana, o avatar vira velhinho até segunda ou até uma correção.
- O calendário (`GET /calendario?mes=AAAA-MM`) usa a mesma conta de faltas do pódio.
- Desafio cumprido devolve 10 pontos e tira 10 do Sofá, na semana em que foi cumprido.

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

`docs/layout.html` é o layout aprovado, usado no celular. `docs/calendario.html` é o do calendário.
Um teste compara o app com os dois.
Na TV, as mesmas peças ficam deitadas para preencher a tela (`medidasTv` em `app/lib/podio/pintor.dart`).
