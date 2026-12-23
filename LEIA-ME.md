# BANG! — app para jogar com os amigos (v61)

Cada celular mostra só a mão de quem está jogando. O servidor embaralha, distribui e aplica as regras
(distância, armas, Barril, Prisão, Dinamite, os 16 personagens, papéis e vitória).

## O que tem aqui
- `www/` — o app (telas, regras, as cartas recortadas do seu PDF/PNG)
  - `www/engine/` — o **motor de regras** em módulos (núcleo + pacotes de cartas/personagens + robôs); `www/engine.js` é a porta de entrada
  - `www/room.js` — a sala (lobby, robôs, escolha de personagem, dados); `www/app.js` + `style.css` — as telas
- `server/server.js` + `server/ws.js` — servidor das partidas online (Node, sem instalar nada)
- `.github/workflows/apk.yml` — gera o **APK** de graça nos servidores do GitHub
- `tools/` — testes automáticos (veja "Testes" abaixo)
- `PROJETO-RESUMO.md` — arquitetura, regras, decisões e **como criar expansões (DLC)**; é o arquivo para abrir um chat novo

## 1) Colocar o servidor no ar (grátis)
1. Crie uma conta em github.com e um repositório novo; envie todos estes arquivos.
2. Crie uma conta em render.com → **New → Web Service** → escolha o repositório.
   Runtime Node, Start Command `node server/server.js`, plano **Free**.
3. Quando terminar, o Render mostra um endereço tipo `https://bang-amigos.onrender.com`.
   Esse é o endereço do jogo. **Abrir esse link no navegador já funciona como o jogo** (pode ser instalado na tela inicial).
   Obs.: no plano grátis o servidor "dorme" após 15 min sem uso; a primeira conexão leva ~1 min.

## 2) Gerar o APK (grátis)
1. No repositório do GitHub, aba **Actions → Gerar APK → Run workflow**.
2. Espere uns 5–10 min, abra a execução e baixe **bang-apk** (vem um .zip com `app-debug.apk`).
3. Mande o `app-debug.apk` aos amigos (WhatsApp/Drive). No Android é preciso permitir
   "instalar apps de fontes desconhecidas". iPhone não instala APK; no iPhone use o link no Safari → Compartilhar → Adicionar à Tela de Início.

(Opcional) Para o app já vir com o endereço do servidor, edite `www/config.js`:
`window.BANG_SERVER = 'wss://bang-amigos.onrender.com';` antes de gerar o APK. Se deixar vazio, é só digitar o endereço em **Servidor** na tela inicial (fica salvo).

## 3) Jogar
- Um jogador toca em **Criar sala** e passa o código de 4 letras; os outros usam **Entrar na sala**.
- De 4 a 7 jogadores. Faltou gente? O anfitrião adiciona **bots**.
- **Jogar sozinho contra bots** funciona sem internet e sem servidor.
- Tocar numa carta: ela sobe. Toque de novo (ou no botão vermelho) para jogar. BANG!, Pânico, Cat Balou, Duelo e Prisão:
  depois de subir a carta, toque na **aba do jogador** alvo (só acendem os que estão ao alcance). Segurar a carta mostra ela grande.
- Toque numa aba para ver personagem, papel (do Xerife e dos eliminados), cartas em jogo e distância (⇄).

## Testar no seu computador
`node server/server.js` e abra `http://localhost:3000` (ou use o IP do PC no celular, na mesma rede wi‑fi).

## Testes (para ter certeza de que nada quebrou)
Dentro desta pasta (precisa do Node):

    node tools/test-all.js          (tudo: ≈ 5 min; mostra ✔ ou ✘ em cada etapa)
    node tools/test-all.js --fast   (sem os três testes demorados: ≈ 15 s)

As etapas "tela" e "fumaça" e a parte de tela dos "requisitos" usam o Playwright/Chromium; se ele não estiver instalado, essas etapas são puladas e avisadas.
Rode **antes e depois** de qualquer mudança (principalmente uma expansão): tudo ✔ = o que já funcionava continua funcionando.

## Chat de voz (v61)
Liga sozinho quando você cria/entra na sala. O celular só deixa usar o **microfone** em página segura:
1. No servidor aparece "Para FALAR na voz: https://IP:3443". Abra esse endereço no celular e toque em **Avançado → Continuar** (só na 1ª vez).
2. Em `http://IP:3000` o jogo funciona normal, mas você só **escuta** (o app avisa).
3. Quem está falando fica com contorno azul 🎙️. Toque num jogador (aba, mesa ou lista do lobby) para o volume: começa em **50% = voz original** (nada é reduzido); acima de 50% aumenta; 0 = mudo.
4. No menu ≡ (3 barrinhas) e no lobby: **Mutar minha voz** e **Mutar todos**.
Opcional: `window.BANG_ICE` em `www/config.js` (servidor TURN) se a voz não conectar fora do wi‑fi de casa. Testes: `npm run test:voz`.

## Aviso
As artes e o nome BANG! pertencem à dV Giochi. Use só entre amigos; não publique em loja.

## Modo de teste (6 jogadores: você + 5 robôs, com espectador)
No seu computador (precisa do Node instalado), dentro desta pasta:

    npm run teste

- Isso cria a sala fixa **TEST** com 5 robôs. No celular (mesma rede wi‑fi do PC), abra `http://IP-DO-PC:3000`, digite o nome, o código **TEST** e toque em **Entrar**. Com você, são 6 jogadores e a partida começa sozinha.
- No Chrome do PC, abra `http://localhost:3000/?watch=0` para ver a mesa do ponto de vista de um robô (use `?watch=1`, `?watch=2`… até 4 para outros robôs). A página é só leitura e mostra a mão desse robô; serve só para teste.
- Velocidade dos robôs: `BOT_DELAY=600 npm run teste` (milissegundos por jogada).
