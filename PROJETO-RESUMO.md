# BANG! (app para jogar com amigos) — RESUMO DO PROJETO (base v61)

> Arquivo para iniciar um NOVO chat (DLCs). Anexe junto: `bang-app.zip` (v61). Este resumo substitui o histórico da conversa.
> **Regra de ouro: a v59 é um FIM DE CICLO — aprovada, funcionando muito bem. DLC = adicionar (plugar), nunca quebrar o que existe.**
> Antes e depois de QUALQUER mudança: `node tools/test-all.js` (tudo ✔ = nada do que já funcionava foi quebrado). Versão rápida: `node tools/test-all.js --fast`.

## 0. Como o usuário trabalha (IMPORTANTE)
- Brasileiro, fala português. Quer respostas **diretas e curtas** ("seja direto e reto"). Instruções de execução: **só CMD do Windows**.
- Programa sozinho mas pediu tudo do zero. Testa no PC Windows 10 (usuário `vieir`, pasta `bang-app` na Área de Trabalho), servidor com `TEST_MODE=1 node server/server.js` (sala `TEST`, bots + ele) ou pelo atalho criado por `criar-atalho.bat`. Abre `http://IP-do-PC:3000` no Chrome do celular (retrato **e** paisagem; a tela real em paisagem tem só ~330 px de altura). O sandbox do assistente **não alcança** o celular dele: tudo é testado por scripts (Playwright/Chromium já instalados).
- Ciclo por iteração: editar → **subir versão** (`?v=N` nas 18 tags de `www/index.html` (17 `<script>` + 1 `<link>` do css), `<div id="ver">vN</div>` e "VERSÃO N" em `server/server.js`; `node tools/requisitos.js F1` confere que os três batem) → rodar os testes (`node tools/test-all.js`; o `fumaca.js` dentro dele é o teste final com servidor real em retrato e paisagem) → `cd /home/claude && rm -f bang-app.zip && zip -qr bang-app.zip bang-app -x "bang-app/node_modules/*"` → enviar o zip com legenda "BANG! vN". O usuário apaga a pasta antiga, extrai o zip e confere "vN" no canto inferior esquerdo do jogo. **Manter a contabilidade da versão (V.XX) é obrigatório.**
- Ele nota detalhes visuais: efeitos devem aparecer **na mesa** (não nas abas do topo); logs curtos e coloridos; nomes de jogadores em dourado no log; nada de texto genérico. Sempre verificar a versão mostrada.
- Metralhadora **resolvida na v60** (ele respondeu "sim, quero que mude"): os tiros só saem depois que ele sai da janela "Metralhadora — toque para poupar" (botão "Atirar!"), e só nos que não foram poupados. O motor agora emite o evento `gatling {pid, targets}` (no ato `gatling` de `pack-core.js`) e o cliente atira nele (`onEvent('gatling')` em `app.js`); `shotsFor` só atira Bang/Índios (flechas).
- Pediu na v59: aplicar a aula de Arquitetura de Software da UTFPR (ignorando a parte de segurança) para otimizar **sem perder nenhuma função**, revisar os 5 últimos pedidos e confirmar cada um (§8), e deixar este arquivo para o chat de DLCs.
- Pediu na v60: **chat de voz** que liga ao criar/entrar na sala, indicador de quem fala, toque num jogador → volume (começa em 50% = voz ORIGINAL, sem reduzir nada; só passa de 50% para aumentar; 0 = mudo), e no menu ≡ (3 barrinhas) 2 botões: mutar minha voz / mutar todos. Detalhes em §1b.

## 1. Arquitetura (JS puro, sem dependências) — microkernel + plug-ins
O motor foi dividido em um **núcleo** (não conhece carta, personagem ou pendência específica) e **pacotes** que se registram em tabelas (`registry.js`). Camadas sem ciclo (cada uma só usa as de cima na lista):

| Camada | Arquivo | Papel |
|---|---|---|
| L0 | `www/engine/catalog.js` | **Dados** puros: baralho (`GROUPS`, `addCards`), `CHARS`, `NAME_PT`, `CARD_HELP`, `ROLES`, `WEAPONS` |
| L0 | `www/engine/registry.js` | **Tabelas do microkernel** + contratos: `cards`, `kinds`, `acts`, `immediate`, `chars`, `stages` (`defineCard/Kind/Act/Immediate/Char/Stage`) |
| L1 | `www/engine/state.js` | Primitivas: sorteio (`defaultRng` — único lugar com `Math.random`/`crypto`), baralho, distância, log, `emit`, `heal`, `cap`… |
| L2 | `www/engine/combat.js` | BANG!, dano, morte, recompensa, vitória |
| L2 | `www/engine/setup.js` | Sorteios antes da partida (`dealChoices`, `rollDice`) |
| L3 | `www/engine/kernel.js` | **Núcleo**: `createGame`, `options` (única fonte de ações legais), `act`, laço `advance`, `viewFor`/`playerView`, `waitingFor` |
| L4 | `www/engine/pack-core.js` | Regras básicas: pendências (`respond`, `duel`, `dying`, `store`, `spare`, `multi`, `turnstart`…), ações (`take`, `end`, `finish`, `discard`…), fases do início de turno (`dyn`, `jail`, `draw`, `done`) |
| L4 | `www/engine/pack-cards.js` | **Uma definição por carta** (`options` + `play`) |
| L4 | `www/engine/pack-chars.js` | **Um conjunto de ganchos por personagem** (+ pendências/ações de Kit, Lucky Duke, Jesse, Pedro, Black Jack) |
| L4 | `www/engine/bot.js` | Estratégia dos robôs (padrão Strategy): `botChoose(G,pid)` |
| fachada | `www/engine.js` | **`BangEngine`** (UMD, servidor e navegador): mantém a API de sempre + `use(pacote)`, `registry`, `packs` |
| sala | `www/room.js` | Sala: lobby, bots, escolha de personagem (pick), dados, reconexão. Mensagens por **tabela `COMMANDS`** (padrão Command). `offlineTakeover` = 10 min |
| servidor | `server/server.js` | HTTP + salas + roteamento por **tabela `LOBBY`** (create/join/rejoin/ping); cache: cartas 7 d, js/css com `?v=` 1 d, html sem cache. Banner "VERSÃO N" |
| servidor | `server/ws.js` | WebSocket manual (RFC 6455), só transporte (JSON ↔ bytes); `MAX_FRAME` 1 MB |
| cliente | `www/app.js` | Telas/animações. **Registros**: `EVENT_FX` (evento do motor → efeito), `BANNER`, `PEND_BUTTONS`, `PENDING_MODAL`, `NO_TARGET`, `WHY_NOT`. API pública **`window.BangUI`**. Mesa por **modelo de apresentação**: `seatSpec` → assinatura → só refaz o DOM de quem mudou |
| cliente | `www/style.css`, `www/index.html` | Estilos (paisagem: `@media (orientation:landscape) and (max-height:600px)`, tamanhos em `vh`) e telas `#home #lobby #pick #game #winov #roleov #diceov #fly` |
| dados | `www/cards/` | `c0..c79.webp` (ids na ordem de `GROUPS`), `ch_<id>.webp` (16 personagens), `role_*.webp`, `back/roleback/charback.webp` |
| testes | `tools/` | ver §7 |
| outros | `criar-atalho.bat`, `iniciar-teste.bat`, `LEIA-ME.md`, `capacitor.config.json` + `.github/workflows/apk.yml` (APK — **nunca testado**), `render.yaml` | 

Ordem dos `<script>` no `index.html` (respeita as camadas; `fitness.js` F3 confere): `config`, `engine/catalog`, `registry`, `state`, `combat`, `kernel`, `setup`, `pack-core`, `pack-cards`, `pack-chars`, `bot`, `engine.js`, `room.js`, `app.js`, `voice.js`, `voice-web.js`, `voice-ui.js`.

## 1b. Chat de voz (v60) — plug-in no cliente + relé no servidor
Arquitetura (aula: *ports & adapters*, microkernel/plug-in, Observer, injeção de dependência):
| Peça | Arquivo | Papel |
|---|---|---|
| Núcleo puro | `www/voice.js` (`BangVoice`) | Malha WebRTC completa (cada humano ↔ cada humano). **Não conhece navegador**: recebe *portas* (`send, mic, pc, audio, timer, random`). Negociação sem "glare" (só o de menor id numérico oferece), `hello`/`offer`/`answer`/`ice`/`bye`, nonces, reenvio com recuo [1,5 s … 30 s], "disconnected" > 6 s = falha, fallback só-ouvir (`why`: insecure/denied/none/error). API: `start, stop, hello, signal, on, snapshot, setVolume, setMuted, muteAll, muteMic, resetVolumes, getVolume, isMuted, wake` |
| Adaptador | `www/voice-web.js` (`BangVoiceWeb.ports(win, send, ice)`) | getUserMedia (eco/ruído), RTCPeerConnection, AudioContext: fonte→gain→master→limitador; `<audio>` mudo (contorno do Chrome); ICE padrão `stun.l.google.com:19302` (troque com `window.BANG_ICE` em `config.js`) |
| Plug-in de tela | `www/voice-ui.js` (via `BangUI.use`) | Liga em `joined` (online), desliga em `left`, zera volumes em `game`; botões 🎙️/🔊 no lobby (`#vlobby`) e no menu ≡; volume no `playerInfo`; marcas `data-talk`/`data-vmute` (**atributos, nunca classes**, para não quebrar a comparação de assentos de `app.js`) em abas, assentos, lobby e `#bMenu[data-vm]` |
| Relé | `www/room.js` (`COMMANDS.voice`, `relayVoice`) | Só repassa `{t:'voice', to?, d}` → `{t:'voice', from, d}`; carimba `from`; objeto ≤ 16 KB; sem `to` = todos os outros humanos; robôs/ids inexistentes ignorados; quando um membro que usou voz cai, os outros recebem `bye` |
| HTTPS | `server/tls.js` + `server/server.js` | **O microfone só funciona em página segura.** Certificado autoassinado gerado sem dependências (RSA 2048, SAN localhost/127.0.0.1/IPs locais), guardado em `~/.bang-app` (`BANG_CERT_DIR`), refeito se expirar ou o IP mudar. Porta `3443` (`HTTPS_PORT`; `NO_HTTPS=1` desliga; no Render/`PORT` definido fica desligado) |

Regras do usuário: volumes de todos começam em **50% = ganho 1,0 (nada é reduzido)**; > 50% amplifica até 4× (`gainOf`: ≤50 → pct/50; >50 → 1+(pct−50)/50·3); < 50 atenua; 0 = mudo. A cada partida nova os sliders voltam a 50%; **mutes explícitos por jogador persistem**. Indicador de fala com histerese (liga 0,02, desliga 0,012, segura 350 ms).
**Como usar no celular:** abrir `https://IP-DO-PC:3443`, aceitar o aviso do certificado (Avançado → Continuar; só na 1ª vez) para FALAR. Em `http://IP:3000` o jogo funciona e o celular só ESCUTA (aparece o aviso com o endereço https). Extensões novas de `BangUI` para plug-ins: `on` (eventos `joined`, `left`, `game`, `paint`), `menuItem`, `infoExtra`, `onMessage(type, fn)`, `state()`, `h.openModal`.

### Conceitos do motor (continuam valendo)
- Pilha de pendências `G.stack` (`respond`, `duel`, `dying`, `store`(Empório), `kit`, `lucky`, `jesse`, `pedro`, `spare`, `multi`, `turnstart`) + `advance()`. Cada pendência é um **kind** registrado: `{ who(top), options(G,p,top), view?(G,top,viewer), step?(G,top), quiet?, reaction? }`. `multi`/`turnstart` são internas (sem `view`).
- `options(G,pid)` é a **única fonte de ações legais**; `act()` valida por correspondência com essas opções (antes dela só `sid` e `revelar` — tabela `immediate`).
- Eventos: `emit(G,type,data)` → `{type,...data,seq:G.evn}` (o cliente filtra `e.seq > lastEvn`; **nunca** usar a chave `n` nos dados — já colidiu com a sequência). O cliente tem de tratar **todo** tipo de evento (`BangUI.onEvent`) — `contracts.js` K4 confere (ignorados de propósito: `over`, `deal`).
- `viewFor(G,pid)` esconde mãos/papéis alheios; expõe `options`, `reach`, `lim`, `canReveal`, `willyAct`, `deaths`, `killers` (fim de jogo), `dback`, `log` (últimas 220 de 400), `events`. `contracts.js` K7 confere a privacidade em ~25 mil visões.
- Baralho: `GROUPS` = `[nome, 'valorNAIPE …']` (ids 0..79). Textos: `NAME_PT`, `CARD_HELP`, `CHARS` (`{name,hp,desc}`), `ROLES` por nº de jogadores (4: X/R/F/F; 5: +V; 6: +F; 7: +V), `WEAPONS` (alcance).
- Ganchos de personagem aceitos (`registry.js`): `distAsTarget`, `distAsSource`, `flipCount`, `bangNeed`, `innateBarrels`, `swapBangMiss`, `infiniteBang`, `inheritsDead`, `onHurt`, `extraSaves`, `turnDraw`, `idle`, `canSid` (nome errado é erro no teste K2, não falha em silêncio).
- Determinismo: o motor só sorteia por `G.rng` (padrão `defaultRng`); com semente fixa a partida é idêntica (base do `golden.js`).

### Padrões da aula (UTFPR) → onde estão
| Conceito | Onde |
|---|---|
| Microkernel / plug-in | núcleo `kernel.js` + `registry.js` + pacotes `pack-*.js`; DLC via `BangEngine.use`; cliente via `BangUI.use` |
| Fachada | `engine.js` (API pública estável) |
| Strategy | `bot.js` |
| Command / despacho por tabela | `Room COMMANDS`, `LOBBY`, `EVENT_FX`, `BANNER`, `PEND_BUTTONS`, `PENDING_MODAL` (acabaram os `switch` gigantes) |
| Complexidade ciclomática | `tools/metrics.js` + `fitness.js` F1 (nenhuma função > 12; > 20 proibido) |
| Camadas sem ciclo, baixo acoplamento | `fitness.js` F2/F3 |
| Funções de aptidão (fitness functions) | `tools/fitness.js` (F1–F8) |
| Testes de regressão (golden) / contrato / requisitos | `golden.js`, `uitest.js`, `contracts.js`, `requisitos*.js` |
| Modelo de apresentação (só redesenha o que mudou) | `seatSpec`/`paintSeats`, `_sig` das abas/mesa/ações, `requestRender` (junta atualizações no mesmo quadro) |

## 2. Regras implementadas (incluindo decisões do usuário)
- **Turno**: comprar 2 → jogar → descartar. **Limite de mão = vidas** (`lim(p)`). Só se pode jogar enquanto `mão > lim`; ao ficar `≤ lim` o turno **encerra sozinho** (por isso testes precisam encher a mão). Fase de descarte com `back` (desfazer) / `finish`. Cliente: "Encerrar turno" com sobra → modo de escolher as N cartas (botão amarelo "Descartar k/N", **azul "Passar a vez"** ao completar; manda `end` + `discard`×N + `finish`). "Concluir turno" **azul**.
- **BANG! ilimitados** (Volcanic **ou** Willy the Kid — mesma regra desde a v56): só vale se o turno **começou com mais cartas que vidas** (`G.willyAct`, calculado na fase `done`); contador 🕹️ = máx(cartas acima do limite, nº de BANG! na mão). Volcanic = alcance 1.
- **Xerife**: vida extra **oculta** (hp interno inclui 1 a mais; todos veem hp-1 até `revealed`). Revela sozinho ao cair a 0 (evento `reveal2`) ou voluntariamente (tocar na própria carta de Xerife → confirmação → ação `{t:'revelar'}`, menu também). `lim` do Xerife não revelado = hp-1. `cap(p)=maxHp`. Nome dourado após revelar.
- **Cerveja**: vale com qualquer nº de jogadores; alvo = qualquer vivo com `hp < cap`; também salva quem está morrendo.
- **Slab the Killer**: BANG! precisa de 2 Esquivas; só oferece Esquiva se (nº de Esquivas + Barril disponível) ≥ necessidade; logs "precisa de 2 Esquivas / falta mais 1".
- **Lucky Duke** (2 cartas), **Black Jack**, **Calamity Janet** (BANG!↔Esquiva), **Jesse/Pedro/Kit**, **Sid** (2 cartas → +1 vida), **Vulture**, **El Gringo**, **Suzy**, **Paul/Rose**, **Jourdonnais**: todos implementados e testados.
- **Prisão** persiste (não sai por si); **Dinamite** (evento `boom`); **Barril/Jourdonnais** sem dano extra; Duelo; Empório (log mostra a carta pega); Índios/Metralhadora (Metralhadora tem modal de poupar jogadores).
- Fim de jogo: `G.deaths`, `G.killers`; ranking com time vencedor primeiro (quem abateu o último na frente, "🎯 abateu o último"), derrotados por ordem de queda.
- **Quem some**: sem timer de jogada para quem está conectado (pode demorar o quanto quiser); desconectado → o jogo espera **10 min** (`offlineTakeover`, `schedule()` reavalia a cada 5 s) e só então um robô joga por ele. Voltar ao jogo **não** escreve nada no histórico.
- **Bots** (v57): sempre se protegem (Esquiva/Barril/cerveja em si). Papéis só são "conhecidos" quando `revealed`. Fora da Lei foca Xerife revelado; Vice nunca ataca Xerife/aliado revelado e evita Índios/Metralhadora com Xerife revelado; Renegado prefere o alvo com mais vida; **Cerveja só em si ou aliado identificado**; ataques a aliado identificado são proibidos (se só sobrar isso, encerra o turno). Testes E1–E8.

## 3. Interface e efeitos (decisões do usuário)
- Mão embaixo (toque sobe a carta, toque de novo/botão confirma; segurar = carta grande); abas dos jogadores no topo (corações, cartas, 🎯 alcance, ✔); mesa em polígono (3–8 jogadores, layout especial de 4 e 1v1 com pilhas menores); indicador de vez verde; dock com 🎯 🕹️ ❤️ (nessa ordem).
- Log: colorido por categoria (`logKind`), nomes dourados (`goldNames`), markup `[g]..[/g]` verde, `[r]..[/r]` vermelho, `[b]..[/b]` negrito de carta; menu mostra os **2 últimos turnos** + botão "Ver histórico completo". Banners "Vez de X" (dourado) e "Fim do turno" (vermelho). Mensagens curtas: "Barril salvou!", "saiu da Prisão!", "A Dinamite não explodiu/explodiu em X". **Legendas**: "jogou **Transporte** + 3 cartas 🃏🃏🃏", Carruagem "+ 2 cartas 🃏🃏".
- Dano: nome do jogador **na mesa** treme com fundo vermelho por 1 s (`hitPlayer`, persistente entre re-renders via `hitUntil`); borda vermelha da tela se **eu** levo dano (`edgeHurt`, mais forte/longa se morro). Duplicatas azuis agrupadas com selo ×n (`groupT`).
- Tiros/flechas (`shoot`, BANG/Metralhadora/Índios); **câmera lenta de 2 s** na última ação que decide a partida (`slowMo`, ligada em `trackWinner`). Se o golpe final vem de uma **resposta** (ex.: Índios ou BANG! respondido), o tiro é refeito em câmera lenta no último jogador (flecha para Índios, bala para BANG!) e o efeito de dano espera esses 2 s. Teste D9/D9b.
- **Dinamite estilo Akira** (v56, `boomAt`): bola grande branca/vermelha encolhe no jogador → ponto vermelho pisca 0,5 s → explosão vermelha + fumaça maiores → só **depois** a tela de todos treme (`body.bigquake`) com flash (marcos: bola 0 ms, ponto 420, explosão 920, tremor 1850). Dano/borda esperam a explosão. Teste D8.
- Vitória: tela de fogos de artifício (canvas, sprites, ~3 s de atraso) com **tema por time**: Xerife **dourado** (nenhum brilho branco), Vice prata, Fora da Lei vermelho, Renegado preto e vermelho (preto desenhado sem `lighter`); **bem mais fogos** (34 faíscas por explosão, 3 explosões iniciais, nova a cada 0,12–0,32 s); depois "Ver resultado" → ranking. Testes A1/A2/B1.
- Revelação do Xerife: animação em tela cheia (`showSheriff`). Início de partida: embaralha/distribui com animação; dados manuais para definir quem começa; revelação do papel (`showRole`).
- Início (v56): "Seu nome" → **Criar sala** (anfitrião) | **Entrar na sala** (código de 4 letras) | **Jogar sozinho contra bots** (4 jogadores: você + 3 bots). Sala: "Adicionar bot", "Iniciar partida", "Sair da sala". Menu ≡: tela cheia (se suportado), revelar Xerife, histórico, sair.
- Paisagem: grid mesa à esquerda / dock+mão à direita; tamanhos por `vh`; compactação extra em ≤360 px de altura.

## 4. Histórico resumido de evolução
v1–v21: base completa (regras, lobby, bots, pick de personagem, dados, papéis, mesa poligonal, limite de mão, descarte reversível, Prisão/Barril/Metralhadora…). v22: Lucky Duke 2×, Prisão persiste, alcance 🎯, Cerveja, layout 4 jogadores. v23–24: revelação do Xerife, log colorido. v25–28: tremor de nome, borda vermelha, Fora da Lei/Renegado com raios. v29–36: log mais rico, banners, dock invertido, tiros/flechas, mensagens do Slab/Willy/Índios. v37–40: vida extra oculta do Xerife, revelar, regra do Willy, log de 2 turnos. v41–44: fogos de vitória, explosão da Dinamite, Cerveja/Slab/bots em qualquer nº de jogadores, ranking, câmera lenta. v45–51: tela cheia, paisagem robusta (vh), "Esquivar!". v52–54: texto da Cerveja, fogos por time (dourado/prata/vermelho/preto+vermelho), mais fogos. v55: descarte por seleção X/N. v56: Volcanic = Willy, legendas de Transporte/Carruagem, dinamite Akira, slow-mo com Índios, tela inicial reorganizada, ausência 10 min, bots por papel, logs "voltou a jogar/precisa descartar" removidos. v57: bots proíbem Cerveja/ataque a aliado/inimigo errado. v58: otimizações de servidor/cliente + `PROJETO-RESUMO.md`.
**v59 (fim de ciclo — arquitetura da aula, zero mudança visível):** motor monolítico → microkernel (10 módulos + fachada); sala/servidor por tabelas de comandos; `app.js` por registros (nenhuma função com V(G) > 10 fora o "embrulho"); mesa redesenha só os assentos que mudaram; `BangUI` para DLC; bateria de testes (golden, tela, contratos, aptidão, requisitos); 5 bugs achados e corrigidos (§9); este resumo.

**v60:** (1) Metralhadora: tiros só depois de escolher quem poupar (evento `gatling`); (2) chat de voz completo (§1b) + HTTPS autoassinado; (3) testes novos `voicetest.js` (85 verificações), `voz-e2e.js` (3 Chromium com microfone falso), relé/HTTPS em `servertest.js` (50), G1a–c em `requisitos-tela.js`, F8 e K10. Baselines `golden`/`uitest` regravados **deliberadamente**: motor = v59 + a linha `emit(G,'gatling')` (provado: sem ela o digest é idêntico); tela = v59 + lobby/voz (provado: v60 sem os 3 scripts de voz e sem `li.dataset.id` e com `shotsFor` da v59 dá `IDÊNTICO ✔` contra o baseline da v59).
**v61 (correção da v60):** os tiros (Bang, Índios, Metralhadora, câmera lenta) sumiram na v60 porque a linha do lobby ganhou `data-id` (mesmo atributo dos assentos) e `seatCenter` achava a linha escondida (posição 0,0). Agora a linha usa `data-uid`. **Regra para plug-ins/DLC: nunca reutilize `data-id` fora dos assentos/abas.** Testes `requisitos-tela` agora desenham o lobby antes da partida e exigem balas com posição > 0 (G1, D9).

## 5. Desempenho e métricas (medido: v58 → v59)
| Medida | v58 | v59 |
|---|---|---|
| Arquivos / funções de código | 5 / 515 | 16 / 846 |
| Funções com V(G) > 10 | 38 | **4** (embrulho do `app.js` 14; `advance` 11, `viewFor` 11, `nextFrame` 11) |
| Funções com V(G) > 20 | **17** (`processEvents` 59, `options` 51, `perform` 50, `advance` 41, `renderActions` 39, room `handle` 35, `renderTable` 33, `banner` 29…) | **0** |
| Engine: bot + `act` por ação | ~8 µs | ~8 µs (igual) |
| Engine: `viewFor` (visão de 1 jogador) | ~3,1 µs | ~3,5 µs (igual dentro do ruído; `playerView` foi otimizado) |
| Engine: partida completa com todas as visões | — | ≈ 4.000–4.500 ações/s (orçamento do `fitness.js`: ≥ 700) |
| Mensagem de estado por jogador | ~8 KB | ~8,4 KB (máx. 11,6 KB observado; orçamento 32 KB) |
| Tamanho do JS (sem imagens): `app.js` / total | 76,1 KB / 139,7 KB | 84,8 KB / 172,4 KB (+23 %: módulos, registros e comentários; fica em cache 1 dia; orçamento do `fitness.js`: `app.js` ≤ 100 KB e JS+CSS+HTML ≤ 260 KB — hoje 213 KB) |
| Tela: `createElement` (17 partidas, 7.326 telas) | 80.731 | **53.118** (66 %) |
| Tela: inserções no DOM | 92.942 | **55.392** (60 %) |
| Tela: escritas `innerHTML` | 35.855 | **28.489** (79 %) |
| Tela: operações de estilo | 151.224 | **107.712** (71 %) |
| Tela: escritas `textContent` | 12.466 | **8.590** (69 %) |
| Tela: layouts / recálculos de estilo (contagem) | 100 % | 98 % / 99 % |
| Tela: tempo de layout / estilo / tarefa (CPU 4× mais lenta) | 39,2 / 35,9 / 497,8 ms | 34,2 / 33,7 / 478,1 ms |
- A tela das 17 partidas jogadas é **idêntica à v58** em todos os 7.326 instantâneos (o ganho é só trabalho a menos); o motor reproduz as 360 partidas da v58 **bit a bit** (digest `0a28bfe6fa3705d6`).
- O atraso percebido vem do **ritmo proposital** (bots 1,1–1,2 s, +0,5 s em reação; animações) — não de processamento. Decidido **não** mudar protocolo nem enviar log em delta (o `JSON.stringify` de ~8 KB por jogador domina o custo do servidor, ≈ 18–20 µs, e mexer nisso arriscaria o que já funciona).
- Já aplicado antes: `setNoDelay` no WebSocket, cache de cartas/js/css, pré-carga das imagens (agora pelo tamanho real do baralho), `touch-action: manipulation`.

## 6. Como criar DLCs (pontos de extensão) — testado em `contracts.js` K9
Regra: **dados** no catálogo, **comportamento** só por registros; nada no núcleo (`kernel.js`, `combat.js`…) precisa mudar. Coloque o DLC fora de `www/engine/` (ex.: `www/dlc/meu-dlc.js`), para o `fitness.js` não confundir com o motor base.

**1) Carta nova** (exemplo real que roda no K9 — 60 partidas de robôs):
```js
// www/dlc/meu-dlc.js  (UMD: roda no Node e no navegador)
(function (root, factory) {
  if (typeof module === 'object' && module.exports) factory(require('../engine.js'), require('../engine/catalog.js'), require('../engine/state.js'));
  else factory(root.BangEngine, root.BangCatalog, root.BangState);
})(typeof self !== 'undefined' ? self : this, function (E, C, S) {
  C.addCards([['elixir', 'AH KH']]);                       // ids novos continuam a numeração (80, 81…): imagens cards/c80.webp…
  C.NAME_PT.elixir = 'Elixir'; C.CARD_HELP.elixir = 'Recupera 1 vida de quem joga.';
  C.CHARS.tanque = { name: 'Tanque', hp: 5, desc: 'Muito resistente.' };   // personagem: imagem cards/ch_tanque.webp
  E.use({ name: 'meu-dlc', install(R, K) {                 // idempotente: instalar duas vezes não faz nada
    R.defineCard('elixir', { options: (G, p, id) => (p.hp < S.cap(p) ? [{ t: 'play', card: id }] : []), play(G, p) { S.heal(p); S.log(G, p.name + ' bebeu o Elixir.'); } });
    R.defineChar('tanque', { distAsTarget: 1 });           // ganchos aceitos: ver §1
  } });
});
```
- `addCards(grupos, nomesAzuis)`: 2º argumento = cartas azuis (ficam na mesa). Arma: acrescentar em `C.WEAPONS`. `play(G, p, a, ctx)` com `ctx = { id, name, t(alvo|null) }`.
- Onde ligar: `www/index.html` → `<script src="dlc/meu-dlc.js?v=N"></script>` **entre `engine.js` e `room.js`**; `server/server.js` → `require('../www/dlc/meu-dlc.js');` antes de criar salas. A pré-carga de imagens e o `sim.js` já usam o tamanho real do baralho.
- Peso do robô para a carta nova: `bot.js` (`choosePlay`); sem isso o robô joga a carta como qualquer outra jogável.

**2) Personagem novo**: entrada em `CHARS` (`name`, `hp` 3–5, `desc`), imagem `cards/ch_<id>.webp`, `R.defineChar(id, ganchos)`. Se precisar de decisão do jogador na compra do turno: veja Kit/Lucky Duke/Jesse/Pedro em `pack-chars.js` (pendência `kind` + ação).

**3) Nova pendência / ação / fase**: `R.defineKind(kind, { who, options, view?, step? })`, `R.defineAct(t, (G,p,a,top)=>…)`, `R.defineStage(id, run, { before })` (fases rodam em ordem no início do turno). Toda opção (`options`) precisa de tratador em `acts`/`immediate` — `contracts.js` K3 confere.

**4) Tela do DLC** (carregar **depois** de `app.js`):
```js
BangUI.use({ install(ui) {
  ui.onEvent('meu-evento', (c, e) => { /* c = { v, delay, shotFired, boomSet, later(ms, fn) }; e = evento com seq */ });
  ui.bannerFor('meu-tipo', ({ v, pd, w, nm }) => '…html…');      // texto do banner da pendência (w = é minha vez de responder, nm = nome por id)
  ui.pendingButtons('meu-tipo', (box, v, pd) => box.appendChild(ui.h.btn('Ok', 'red', ui.h.act({ t: 'minha-acao' }))));
  ui.pendingModal('meu-tipo', (box, v, pd) => { /* janela de escolha; ui.h tem el, btn, act, cardsRow, img, esc, toast, closeModal, send, cname, pname */ });
} });
```
- Evento novo emitido pelo motor (`emit(G, 'meu-evento', {…})`, nunca com a chave `n`) **precisa** de `onEvent` no cliente. Textos de log: curtos, com markup `[g]/[r]/[b]`; classificar em `logKind` (app.js) se quiser cor própria.
- Novo papel/modo: `ROLES`, `ROLE_PT`, imagens `role_*`, condição de vitória em `combat.js` (`checkWin`), temas em `WIN_THEME` e `.r-*` (CSS), regras de conhecimento dos bots (`revealed`).

**5) Depois de mexer**: `node tools/test-all.js`. O `golden.js` compara com a v58 — um DLC que muda o baralho **muda o digest de propósito**: confirme que `rules`/`sim`/`contratos`/`requisitos` passam e só então grave o novo marco com `node tools/golden.js baseline` (idem `node tools/uitest.js baseline` para a tela). Suba a versão (`?v=N`, `vN`, "VERSÃO N"), teste retrato e paisagem, e envie.

## 7. Testes (`tools/`) — como rodar
Tudo em Node, sem dependências; a parte de tela usa o Playwright/Chromium (se o computador não tiver, essas etapas são **puladas e avisadas**, não falham). As verificações de complexidade/variáveis sem uso precisam do pacote `typescript` (`npm i --no-save typescript`; sem ele são puladas).

| Comando | O que garante |
|---|---|
| `node tools/test-all.js` | **Roda tudo** em ordem e mostra um quadro. `--fast` pula `golden` (~30 s), `tela` (~70 s) e `fumaça` (~60 s); `--net` inclui `nettest` |
| `node tools/golden.js check` | Motor + sala: 360 partidas determinísticas (bots, jogadas aleatórias legais, jogadas ilegais, sala completa com pick/dados/desconexão) com digest = baseline v60 (= v59 + evento `gatling`) (estado, visões de cada jogador, eventos, log, mensagens). `baseline [raiz]` regrava; `ab <A> <B>` mostra a 1ª divergência |
| `node tools/rules.js` | Regras das cartas e personagens (asserts) |
| `node tools/sim.js` | 600 partidas de robôs até o fim, conservação de cartas, sem travar |
| `node tools/servertest.js` | WebSocket (quadros, fragmentação, ping), salas, reconexão, cache, caminhos (50 verificações: + relé de voz e HTTPS) |
| `node tools/contracts.js` | K1 catálogo↔registro↔imagens · K2 formato do registro · K3 toda opção tem tratador · K4 cliente trata todo evento · K5 protocolo cliente↔servidor · K6 API da fachada · K7 privacidade das visões · K8 registros do `BangUI` · K9 DLC de exemplo (carta + personagem) |
| `node tools/fitness.js` | F1 complexidade · F2 camadas sem ciclo · F3 ordem dos scripts · F4 motor puro (sem tela/relógio/`Math.random` fora de `state.js`) · F5 determinismo · F6 orçamentos (tamanho, mensagem ≤ 32 KB, ≥ 700 ações/s) · F7 sem variáveis sem uso |
| `node tools/requisitos.js [id]` | **Confirmação dos pedidos** (§8): 30 checagens: 17 do motor/sala/arquivos + 13 de tela (`requisitos-tela.js`, no navegador com relógio falso) |
| `node tools/uitest.js check` | 17 partidas jogadas **no navegador** (clicando em tudo, relógio falso, servidor simulado): a tela = baseline v60 (= v59 com o plug-in de voz desligado). `baseline [raiz]`, `ab`, `run`, `--only N` |
| `node tools/fumaca.js` | **Servidor de verdade** (`TEST_MODE`) + Chromium em retrato e paisagem: confere a versão na tela, entra na sala, escolhe personagem, rola dados e joga alguns segundos; sem erro de página/console/HTTP. Achou o bug 5 (§9) |
| `node tools/voicetest.js` | Voz (núcleo) com relógio/rede/WebRTC falsos: 85 verificações (72 ordens de negociação, 50% = ganho 1, mudo, fala, só-ouvir, queda/volta, lixo) |
| `node tools/voz-e2e.js` | Voz de verdade: servidor + 3 Chromium com microfone falso; `VOZ_VIEW=780x330` para paisagem, `VOZ_SHOTS=pasta` para capturas |
| `node tools/nettest.js` | Partida real com clientes WebSocket (não determinístico) |
| `node tools/metrics.js [--top N] [--json]` | V(G) por função, tamanho e média por arquivo |
| `node tools/bench.js [motor-antigo.js]` | Velocidade do motor (bot, `act`, `viewFor`), comparável com outro motor |
- Referência da v60 (base do `golden`/`uitest`): os `*.base.json` em `tools/`. **Nunca** regrave um baseline para "fazer passar" — só deliberadamente, depois de entender a diferença.
- Para testar a mão do jogador com o motor: o motor só deixa jogar com `mão > vidas`; nos testes encha a mão com Esquivas (`enche()` em `requisitos.js`).

## 8. Confirmação dos pedidos (últimos 5 prompts + otimização) — cada um tem teste (`node tools/requisitos.js`)
| Prompt | Pedido do usuário | Como ficou | Teste |
|---|---|---|---|
| A | "Deixe os fogos brancos dourados" | Fogos do Xerife 100 % dourados (`#ffe9a0 #ffd024 #ffc400 #ffe066 #ffb300 #ffd84a`), nenhum branco; Vice prata, Fora da Lei vermelho, Renegado preto e vermelho | A1, A2 |
| B | "Coloque mais fogos, tá poucos" | 34 faíscas por explosão, 3 explosões iniciais (~136 faíscas), ~21 explosões em 5 s, até ~253 faíscas por quadro | B1 |
| C | Descarte por seleção X/N; botão amarelo → azul "Passar a vez" | "Encerrar turno" com sobra → "Descartar k/N" (amarelo) → azul "Passar a vez N/N descartadas"; "Cancelar" volta | C1, C2 |
| D | Volcanic age como o Willy | BANG! ilimitados só se o turno começou com mais cartas que vidas (Volcanic = Willy: 3/3, normal 1, sem excesso 0/0) + textos das cartas | D1, D1b |
| D | "Concluir turno" azul | Fase de descarte com a mão dentro do limite: botão azul "Concluir turno" (envia `finish`) + "Voltar a jogar" | D7 |
| D | Dinamite estilo Akira + tela tremendo **depois** da explosão | bola → ponto piscando → explosão → só então tremor + flash em todas as telas | D8 |
| D | Câmera lenta quando a última carta é Índios | golpe final por Índios/BANG! refeito em câmera lenta (flecha/bala de 2 s) e dano só depois; sem fim de partida o dano é imediato | D9, D9b |
| D | Legendas "jogou Transporte + 3 cartas 🃏🃏🃏" / Carruagem | Exatamente nesse formato (Carruagem "+ 2 cartas 🃏🃏") | D2 |
| D | Tela inicial simples (criar / entrar / bots) | Criar sala · Entrar na sala · Jogar sozinho contra bots; sala: +bot / Iniciar / Sair | D6 |
| D | Esperar 10 min por quem sumiu; sem timer de jogada | Humano conectado pode ficar 30 min sem jogar e o jogo espera; desconectado: 10 min e depois um robô joga | D3, D4 |
| D | Sem "voltou ao jogo" no histórico | Sair e voltar não escreve nada no log | D5 |
| E | Regra dos bots (resposta sobre os bots) | Só "conhecem" papéis revelados; Fora da Lei foca Xerife revelado (383/383); Vice nunca ataca Xerife/aliado revelado (0 ataques); área evita Xerife (vice 0× vs fora 242×); Renegado prefere o alvo com mais vida (213× vs 0×); Cerveja só em si/aliado; só aliado como alvo → encerra o turno; defende 264/300 | E1–E8 |
| G | Metralhadora só atira depois de sair da tela de quem poupar; voice chat ao criar a partida, indicador de quem fala, volume por jogador começando em 50% (sem reduzir), mutar minha voz / mutar todos nas 3 barrinhas | Ver §1b; `gatling` | G1a–c (`node tools/requisitos.js G1`), `voicetest.js`, `voz-e2e.js` |
| F | Otimizar processamento e apresentação sem perder funções; contabilidade da versão; resumo para DLC | Métricas em §5; golden e tela idênticos à v58; v59 em `index.html`, canto da tela e banner; este arquivo + `LEIA-ME.md` | F1, F2, golden, uitest, fumaça |

## 9. Bugs achados e corrigidos na v59 (sem mudar nada do que o usuário aprovou)
1. **Mesa quebrava com 1 jogador na tela** (`renderTable`: a linha do 1×1 lia `pts[1]` inexistente quando N = 1 → TypeError) — guarda adicionada.
2. **Entrar na sala durante a escolha de personagem/dados** era aceito — agora recusado ("A partida já começou", `room.started()`).
3. **Toque duplo em "Iniciar"** sorteava tudo de novo — o segundo toque é ignorado.
4. **Textos de ajuda desatualizados** (Cerveja, Volcanic) — corrigidos para as regras reais.
5. **Paisagem: a tela do jogo escondida ficava desenhada por cima do início/lobby/escolha** (a regra `#game{display:grid!important}` da paisagem vencia o `.hidden`): aparecia "Compra", o menu ≡ e um bloco escuro no canto, e o botão **"Entrar na sala" ficava coberto** (era invisível aos testes de tela por DOM; achado pelo `fumaca.js`). Corrigido com `#game:not(.hidden)` — a tela do jogo em si continua idêntica (geometria de todos os elementos igual, antes/depois, em 6 tamanhos de celular; só mudou o que estava escondido). Teste F3.

## 10. Não verificado / pendências
- APK (Capacitor + GitHub Actions) e deploy no Render: configurados, **nunca testados**; o uso real é `http://IP:3000` na mesma rede Wi‑Fi.
- Efeitos só vistos por captura/teste automatizado, não em partida real pelo assistente (o sandbox não alcança o celular): explosão Akira, câmera lenta com Índios, borda de morte, tremor do nome, fogos por cor. Os testes `requisitos-tela.js` confirmam tempos/cores/ordem com relógio falso.
- **Voz nunca testada em celular real pelo assistente** (sandbox não alcança o celular): testada com Chromium + microfone falso e WebRTC falso. Pontos a observar: aviso do certificado no 1º acesso; redes 4G/restritas podem precisar de TURN (`window.BANG_ICE`); iOS/Safari não testado.
- Modo espectador existe só por URL de teste (`/?watch=1`), sem botão no app.
- `typescript` não é dependência do jogo (só das métricas); `fitness.js` F1/F7 são puladas sem ele.
