# Checklist em aparelho real — GPMON

Marque cada item em pelo menos um aparelho real antes de publicar.

## Registro

- Aparelho/modelo: ______________________  Android: __________
- Versão do app (`versionName+versionCode`): ______________________
- Origem do build (APK por ABI / AAB faixa interna): ______________________

## Telas e layout

- [ ] Retrato e paisagem em ≥2 telas (pequena ~5" e grande ~6,7") e 1 tablet/
      emulador 16:9 e 20:9.
- [ ] Notch/recorte e barra de gestos não cobrem HUD nem botões.
- [ ] Em TODOS os mapas: enquadramento correto, jogador visível, portas e
      escadas funcionam.
- [ ] Fonte grande + PT/EN; contraste alto; sem overflow em menus.
- [ ] REDUZIR FLASHES (ACESSO): batalha/captura sem inversão forte (V-09).
- [ ] Logo GPMON, ícone e splash sem arte de terceiros.

## Jogo

- [ ] Batalha: selvagem, treinador, líder; menus legíveis; captura; evolução;
      troca; fuga.
- [ ] D-Pad: deslizar entre direções, multitoque com A/B, sem "travar tecla".
- [ ] Vibração (ACESSO > VIBRAÇÃO): liga/desliga; vibra em A/B/D-Pad/colisão/
      captura e nunca sem toque.
- [ ] Erro: forçar falha e conferir tela amigável com COPIAR LOG (log também em
      `crash.log` no suporte do app).
- [ ] Voltar do Android; minimizar no meio da batalha e voltar; matar o app e
      reabrir (save intacto).
- [ ] Migração: instalar por cima de um save antigo e continuar; save corrompido
      cai no backup `.bak`.

## Áudio

- [ ] Encontro audível sob a BGM; mudo/volumes funcionam.
- [ ] Ligação telefônica e app em segundo plano pausam/retomam o áudio.

## Desempenho e instalação

- [ ] Bateria/temperatura estáveis em 30 min de jogo; sem quedas visíveis de FPS.
- [ ] 30 min de encontros seguidos: memória estável e áudio sem vozes presas
      (o teste acelerado `test/stress_soak_test.dart` cobre o contrato).
- [ ] APK instala por cima da versão anterior (versionCode maior).
- [ ] Tamanho do APK aceitável; abre em <3 s.
