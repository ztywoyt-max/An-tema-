# Sob a Relva *(título provisório)* — RPG de turnos com insetos

Projeto **Godot 4.7.2 (GDScript)**, nativo para **Windows** e **Android** (iOS previsto).
Esta pasta contém a **primeira fatia vertical jogável: o Bosque Âmbar**.

> Nome, narrativa final e antagonista continuam em aberto. "Sob a Relva", o Devorador do Céu e
> a Vila do Toco são escolhas provisórias, fáceis de trocar (textos em `resources/`).

## O que dá para jogar hoje

- **Menu principal animado** (diorama 3D ao vivo, sombra de pássaro cruzando a clareira).
- **Exploração 2.5D** do Bosque Âmbar: Vila do Toco, Trilha das Raízes, Raízes Sombrias, um recanto
  secreto e a Clareira do Sabiá. Grupo de três, câmera em terceira pessoa, área caminhável,
  NPCs com diálogos ramificados, missão principal e duas secundárias, baús, coleta, pontos de
  descanso, loja, inimigos visíveis com patrulha e emboscada, e habilidades de campo por espécie
  (Besouro **Investida** quebra cascas, Louva-a-deus **Lâmina** corta capinzal, Borboleta **Planar**
  atravessa a poça de orvalho).
- **Combate frontal por turnos**: heróis de costas, ordem de turnos por agilidade, recursos
  raciais (Carapaça, Pigmento, Foco de Caça), Ímpeto e supremas, combinados entre espécies,
  itens, defender, fugir, pontos fracos e partes quebráveis, quebra de postura, **esquiva / aparar /
  contragolpe em tempo real** com telegrafia justa (anel de reação), câmera cinematográfica,
  hitstop e tremor.
- **Inimigos comuns**: Tesourinha-do-tronco, Mosca-ladra e Percevejo-escudo (+ emboscada).
- **Chefe colossal**: *O Devorador do Céu* (ave), com fases, partes (olho, asas, garras) e captura de herói.
- **Progressão**: experiência, níveis, Pontos de Muda, árvore de habilidades, evoluções/linhagens
  que mudam o corpo, equipamento adaptado à anatomia, inventário, bestiário.
- **Menus**: pausa com Grupo, Inventário, Equipamento, Habilidades, Evoluções, Bestiário, Mapa,
  Diário, Salvar, Configurações e Sair; salvamento manual em espaços + automático, com versão e migração.
- **Configurações**: volumes, perfil gráfico (baixo/médio/alto), tela cheia, vsync, janela de reação,
  reações assistidas, tremor de câmera, reduzir clarões, números de dano, velocidade do texto,
  controles de toque, idioma.
- **Controles**: teclado e mouse, controle (gamepad) e toque (analógico virtual) no Android, em paisagem.

## Como abrir

1. Instale o **Godot 4.7.2** (versão padrão, não a .NET).
2. Abra `rpg-insetos/project.godot`. A primeira importação leva alguns minutos.
3. Aperte **F5** (abre na tela de abertura → menu principal).

O painel **Oficina** (lado direito do editor) abre batalhas e pontos da região já no estado desejado,
roda os testes e regenera arte, áudio e diálogos procedurais.

## Controles

| Ação | Teclado | Controle |
|---|---|---|
| Mover | WASD / setas | analógico esquerdo / direcional |
| Correr | Shift | X |
| Interagir / confirmar | E ou Enter | A |
| Habilidade de campo | F | Y |
| Trocar líder | Tab | RB |
| Girar câmera | Z / C | analógico direito |
| Menu | Esc ou I | Start |
| Esquivar (combate) | Espaço | B ou LB |
| Aparar (combate) | E | RB ou X |

No Android aparecem controles de toque (analógico flutuante à esquerda, botões à direita).

## Comandos úteis (linha de comando)

```bash
# testes automáticos (31 testes)
godot --headless --path . res://tests/test_runner.tscn
# verificação de todos os scripts
godot --headless --path . res://tools/godot/verificar.tscn
# simulação de balanceamento (gera docs/balanceamento_simulacao.txt)
godot --headless --path . res://tools/godot/simular_balanceamento.tscn
# abrir direto uma batalha / um ponto da região
godot --path . res://scenes/battle/battle.tscn -- --encontro=enc_devorador
godot --path . res://scenes/world/bosque_ambar.tscn -- --sem-intro --pos=0,-80,0
# exportar
godot --headless --path . --export-release "Windows" builds/windows/SobARelva.exe
godot --headless --path . --export-release "Android" builds/android/SobARelva.apk
```

Todos os argumentos de desenvolvimento estão em [`docs/FERRAMENTAS.md`](docs/FERRAMENTAS.md).

## Builds automáticas

O workflow `.github/workflows/rpg-insetos.yml` roda a cada push que mexe nesta pasta: importa,
verifica, testa, exporta **Windows (.exe)**, **Android (.apk)** e o **projeto (.zip)**, tira capturas reais
e anexa tudo como artefatos do run (aba *Actions* do GitHub). Ele **não** cria releases, porque as
releases deste repositório alimentam a atualização automática do launcher do ANÁTEMA.

## Documentação

| Documento | Conteúdo |
|---|---|
| [`docs/DESIGN.md`](docs/DESIGN.md) | Conceito, mundo, 12 espécies, combate, exploração, progressão |
| [`docs/BIBLIA_ARTISTICA.md`](docs/BIBLIA_ARTISTICA.md) | Direção de arte, paleta, luz, escala, pipeline pictórico |
| [`docs/ARQUITETURA.md`](docs/ARQUITETURA.md) | Organização do código, autoloads, cenas, dados, fluxo |
| [`docs/DIALOGOS.md`](docs/DIALOGOS.md) | Formato dos diálogos, condições e ações |
| [`docs/FERRAMENTAS.md`](docs/FERRAMENTAS.md) | Oficina, geradores, argumentos de desenvolvimento, exportação |
| [`docs/DECISOES.md`](docs/DECISOES.md) | Decisões tomadas (reversíveis) e por quê |
| [`docs/TESTES.md`](docs/TESTES.md) | Registro de testes realmente executados |
| [`docs/LIMITACOES.md`](docs/LIMITACOES.md) | O que ainda é provisório ou não foi verificado |
| [`docs/capturas/`](docs/capturas/) | Capturas reais do jogo rodando |

## Estrutura

```
addons/oficina/        plugin de editor (ferramentas internas)
assets/art/            arte pintada procedural (personagens, inimigos, chefe, NPCs, cenário, UI)
assets/audio/          música, ambiências e efeitos (OGG, sintetizados)
assets/shaders/        shaders de inseto, cenário pintado, céu, chão, luz, VFX, transições
resources/data/        espécies, habilidades, inimigos, itens, encontros, missões... (.tres)
resources/dialogues/   diálogos (JSON gerado por tools/dialogos)
scenes/                cenas (abertura, menus, batalha, região)
scripts/               código (core, data, battle, world, ui, menu, characters, tools)
tests/                 testes automatizados
tools/                 geradores de arte/áudio/diálogos (Python), utilitários Godot e Android
```
