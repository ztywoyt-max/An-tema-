# Arquitetura

Godot 4.7.2, GDScript tipado, renderizador Forward+ no PC e Mobile no Android.
~12 300 linhas de GDScript em `scripts/`, sem dependências externas em tempo de execução.

## Autoloads (`project.godot`)

| Nome | Script | Papel |
|---|---|---|
| `Events` | `core/events.gd` | barramento de sinais globais (grupo mudou, item, missão, aviso...) |
| `DB` | `core/db.gd` | carrega e indexa os dados (`resources/data/**/*.tres`) e os diálogos JSON |
| `Settings` | `core/settings.gd` | configurações persistentes, mapa de controles, perfis gráficos |
| `GameState` | `core/game_state.gd` | estado da partida: grupo, inventário, seiva, missões, bandeiras, bestiário, posição, tempo |
| `SaveSystem` | `core/save_system.gd` | espaços de salvamento, automático, versão e migração |
| `Atmosphere` | `core/atmosphere.gd` | aplica perfis atmosféricos (luz, névoa, céu, globais de shader `atmo_*`) |
| `AudioDirector` | `core/audio_director.gd` | música por estado com transição, ambiências em laço, efeitos 2D/3D com variações |
| `SceneRouter` | `core/scene_router.gd` | troca de cenas com transição; leva o grupo da exploração ao combate e de volta |
| `Dev` | `core/dev.gd` | utilidades ativadas só por argumentos de linha de comando (capturas, saída automática) |

## Dados (Resources)

Classes em `scripts/data/`, instâncias em `resources/data/`:
`SpeciesData` (12), `AbilityData` (33), `StatusData` (18), `EnemyData` (4) com `EnemyPartData` e
`EnemyActionData`, `EncounterData` (5), `ItemData` (23), `QuestData` (3), `SynergyData` (9),
`AtmosphereProfile` (9), além de `StatBlock`, `EffectData`, `LineageData`, `EvolutionData`,
`SkillNodeData` e `DropData`.

Os `.tres` são gerados por `tools/godot/gerar_dados.gd` (fonte única dos números) e podem ser
editados no Inspector do Godot. Os diálogos são JSON gerados por `tools/dialogos/gerar_dialogos.py`
(ver `DIALOGOS.md`).

## Cenas

| Cena | Raiz | Fluxo |
|---|---|---|
| `scenes/boot/boot.tscn` | `boot.gd` | marca → menu principal (ou `--cena=`) |
| `scenes/menu/main_menu.tscn` | `main_menu.gd` | diorama 3D + opções → região salva |
| `scenes/world/bosque_ambar.tscn` | `bosque_ambar.gd` (herda `WorldRegion`) | exploração; encontros → batalha |
| `scenes/battle/battle.tscn` | `battle_controller.gd` | combate; vitória volta à região, derrota → fim de jogo |
| `scenes/menu/pause_menu.tscn` | `pause_menu.gd` | aberto pela região (árvore pausada) |
| `scenes/menu/game_over.tscn` | `game_over.gd` | tentar de novo (último salvamento) ou menu |

A troca exploração ↔ combate passa por `SceneRouter.start_battle(encounter, ctx)`: a região guarda a
posição e o contexto (`field_id`, vantagem, emboscada, o que fazer na vitória) e, ao voltar,
`WorldRegion._process_battle_return()` remove o inimigo vencido, aplica recompensas e eventos.

## Exploração (`scripts/world/`)

- `WorldRegion` (base): ambiente pintado, `WalkArea`, grupo (`ExplorerPlayer`), `ChaseCamera`,
  `ExploreHUD`, zonas (música, ambiência, atmosfera), gatilhos, interações, diálogos, loja,
  descanso, mapa visitado, ganchos de desenvolvimento.
- `BosqueAmbar`: conteúdo da região (cenário, NPCs, inimigos, baús, obstáculos, eventos da missão).
- `WalkArea`: área caminhável como união de corredores e clareiras, com bloqueios removíveis.
  Sem física: o movimento é projetado de volta para dentro da área (barato e estável no celular).
- `Interactable`, `NPC`, `FieldEnemy` (patrulha, cone de visão, perseguição, ataque pelas costas),
  `PaintedProp3D` (cenário), `Scenery` (construtores compartilhados com o combate),
  `DialogueLogic` (condições e ações).

## Combate (`scripts/battle/`)

- `BattleController`: fluxo de turnos, comandos, alvos e partes, habilidades, itens, sinergias,
  supremas, reações em tempo real, IA, fases do chefe, vitória/derrota e recompensas.
- `CombatRules`: fórmulas puras (dano, crítico, acerto, postura, ordem) — cobertas por testes.
- `Combatant`: estado de cada participante. `BattleAI`: escolha de ação e alvo por perfil.
- `BattleArena` (palco em camadas), `BattleCamera` (planos), `BattleUI`, `BattleVFX`, `ReactionRing`.
- `BalanceSim`: simulador numérico sem cena usado pelo teste de balanceamento.

## Personagens (`scripts/characters/`)

`PaintedRig3D` monta o personagem a partir de `rig.json` + PNGs (cor, normal, material) e cria as
animações com `RigAnims` (por família: besouro, borboleta, louva, tesourinha, mosca, percevejo, pássaro e NPCs).

## Interface (`scripts/ui/`, `scripts/menu/`)

`UIKit` concentra estilos, fontes e componentes; `ModalPanel` é a base dos painéis sobrepostos
(configurações, salvar/carregar, loja, confirmação, créditos). Tudo é construído em código, com a
mesma linguagem visual, e escala com `canvas_items` (base 1280×720, proporção expandida).

## Áudio

`assets/audio/{music,ambience,sfx}` em OGG Vorbis, gerados por `tools/audio/sintetizar.py`.
`AudioDirector.set_state(&"combate")` escolhe a faixa; efeitos aceitam variações `nome_1..5.ogg`.
Barramentos: Master, Musica, Efeitos, Ambiente (`default_bus_layout.tres`).

## Perfis gráficos

`Settings.profile()` (Baixo / Médio / Alto) controla escala de renderização, sombras (e suavidade),
MSAA/FXAA, SSAO, glow, névoa volumétrica, profundidade de campo, densidade de partículas e de capim
e sombras dos personagens; o Android começa no Médio.

## Salvamento

`user://saves/slot_N.json` (0 = automático). Cada arquivo tem número de versão; `SaveSystem.migrate()`
converte formatos antigos. Gravação atômica (arquivo temporário + renomear).
