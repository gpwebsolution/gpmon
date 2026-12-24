# Changelog

Todas as mudanças relevantes do GPMON. O formato segue o
[Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/) e o
[Versionamento Semântico](https://semver.org/lang/pt-BR/).

A versão canônica fica em `pubspec.yaml` (`version: X.Y.Z+build`): `X.Y.Z` vira
o `versionName` e o número após `+` vira o `versionCode` do Android.

## [2.0.0] — em desenvolvimento

Build Android: `6`

### Correções e limpeza recentes

- **Blackout e save:** `BlackoutService` resolve ponto seguro dos Centros,
  corrige `state.x/y` defasado, recupera saves presos atrás de balcões e mantém
  o retorno em casa; Corda de Fuga e cura usam o centro resolvido.
- **Menu de Opções:** layout compacto com fonte 6 px lógicos (escala 0.75),
  linhas sem sobreposição, rolagem com cursor visível, labels PT/EN encurtadas
  e opções de paleta `SUPER GB`/`GAME BOY`; goldens das opções atualizados.
- **Limpeza de código/assets:** removidos `tiles.dart`, getters e constantes
  sem referências, `PaletteService.mapToGb()`, 16 ícones de itens órfãos,
  `generate_berries.py` e código morto correlato; sprites dinâmicos e arquivos
  usados por testes/overrides preservados.
- **Modo VERDE (A7/B6):** removido o filtro global aproximado; UI, textos,
  sprites, mundo e FX usam os quatro tons exatos de `GbTones`, com filtros de
  FX por matriz afim exata e goldens VERDE de batalha/fase 1/UI C regenerados;
  APKs release recompilados e smoke x86_64 COR/GB validado no emulador Android 15.
- **Experiência Red:** faixa temporária de 2 s com o nome da área no canto
  superior esquerdo (some em modal e ajusta-se ao HUD do Safari); START também
  confirma no menu do título, SELECT troca páginas na entrada de nomes e START
  leva o cursor para OK.
- **Mapas sincronizados:** 24 mapas regenerados do `pokered` com a tradução
  `pokeazul-ptbr`; paridade byte a byte de 223 arquivos + atlas/manifesto OK,
  incluindo textos completos da Casa do Bill, pedras de Força, ajustes de
  terminologia e o teste do oponente dos Cabos Link (antes pulado).
- Validação: `flutter analyze` sem issues, `flutter test --concurrency=1` com
  1197 testes verdes (0 skip) e auditorias de escopo/assets/strings/verde OK.
- **Red-only:** runtime Gen 1 estrito, sem shiny/raridade, clima, ciclo dia/noite,
  Mew pós-jogo ou código Gen 3; saves antigos v≤5 são descartados com aviso.
- **Mundo e campanha:** 222 mapas, 145 scripts/vínculos, 340 treinadores de
  mapa, 58 áreas selvagens, eventos de Viridian, Museu, S.S. Anne, Bill, Torre
  de Lavender/Fuji, Dojô, Avaliador de Apelidos, Cassino, Safari, trocas,
  prêmios, ginásios e insígnias/TMs fiéis ao Red.
- **Batalha e scripts:** 165 golpes com efeitos Gen 1, IA do Red, animações
  compiladas de golpes/captura, transições SGB, HUD/menus na fonte Red,
  encontros estáticos, eventos ocultos, PCs, barrancos, Corte/Força/Surf/Fly e
  itens recebidos com recibos localizados.
- **Arte, áudio e UI:** sprites e retratos nativos, 151 ícones, fonte bitmap do
  Red (173 glifos), paletas por espécie/treinador e 14 paletas de mapa,
  GPDex/Town Map/ficha/troca/Cabo Link/caça-níqueis, campanha com escolha do
  inicial nas Poké Bolas, acessibilidade e 151 gritos + 46 músicas + 94 SFX
  derivados do `pret/pokered`.
- **Qualidade e release:** 1183 testes à época da Etapa 1, auditores de escopo,
  paridade de scripts/mapas, NPCs, obtenção, assets e áudio; APKs release
  assinados por ABI gerados (arm64-v8a, armeabi-v7a, x86_64). Histórico
  detalhado de execução e decisões em `docs/STATUS.md`, `docs/ROADMAP.md` e
  `docs/DECISOES.md`.
