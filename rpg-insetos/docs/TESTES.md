# Registro de testes

Só o que foi **realmente executado**. O que não foi testado está no fim e em `LIMITACOES.md`.
Ambiente: Linux, Godot 4.7.2 oficial; telas com Xvfb e Vulkan por software (lavapipe), 1600×900.

## Testes automáticos — `res://tests/test_runner.tscn`

Resultado da última execução: **31 ok, 0 falharam**.

| Arquivo | Testes |
|---|---|
| `test_combat_rules.gd` | dano simétrico, variação limitada, crítico e execução, fraqueza da tesourinha, ordem por agilidade, postura e quebra, Carapaça reduz dano, status expiram, limites de acerto |
| `test_data.gd` | contagens mínimas (12 espécies etc.), espécies jogáveis completas, espécies futuras descritas, inimigos, habilidades, recompensas de missão, sinergias, diálogos citam missões existentes |
| `test_progression.gd` | curva de experiência, subir de nível, árvore de habilidades, evolução troca o visual, equipamento respeita a anatomia |
| `test_save.gd` | salvar e carregar (ida e volta), migração de save de versão antiga |
| `test_balance.gd` | encontros comuns vencíveis, chefe exige habilidade (simulação) |
| `test_world.gd` | todos os diálogos válidos, referências entre dados, área caminhável limita o movimento, condições e ações de diálogo, nó inicial condicional |

## Verificação de scripts — `res://tools/godot/verificar.tscn`

Carrega e compila todos os scripts do projeto: **83 scripts, 0 com erro**.

## Simulação de balanceamento — `res://tools/godot/simular_balanceamento.tscn`

Resultado completo em `balanceamento_simulacao.txt`. Resumo: os quatro encontros comuns são vencidos
em 92–100% das simulações já no nível 2, mesmo sem reações; o **Devorador do Céu** (nível 5) é vencido
em **20%** sem reagir, **95%** com metade das reações certas e **100%** reagindo bem.

## Execuções com captura de tela

Cada linha é uma execução real do jogo com os argumentos de `FERRAMENTAS.md`. As imagens escolhidas
estão em `capturas/`.

| O que | Resultado |
|---|---|
| Abertura → menu principal | diorama 3D animado e menu; `01_menu_principal.jpg` |
| Passeio por 9 pontos do Bosque Âmbar | vila, trilha, Raízes Sombrias, poça de orvalho, clareira; `02`–`06` |
| Conversa com a Anciã Ébano | câmera por cima do ombro, retrato, opções; `07_dialogo.jpg` |
| Batalha comum e chefe | menu de comandos ao lado do herói ativo, ordem de turnos, barras; `08`, `09` |
| Batalha automática (percevejo-escudo e mosca-ladra), até a vitória | ataques inimigos com status, habilidades, golpe combinado, tela de vitória; `10a`–`10d` |
| Pausa: as 9 abas | Grupo, Inventário, Equipamento, Habilidades, Evoluções, Bestiário, Mapa, Diário, Salvar; `11`–`19` |
| Configurações | `20_configuracoes.jpg` |

Problemas que essas execuções revelaram e que foram **corrigidos**:

- o menu principal pulava direto para a região (método com nome reservado pelo motor);
- painéis (configurações, salvar) apareciam com tamanho zero no canto da tela;
- na conversa, as opções cobriam o NPC (câmera refeita por cima do ombro);
- no combate, heróis enormes e inimigos pequenos, e o menu cobria o herói ativo (lente e posição refeitas);
- a aba destacada da pausa não acompanhava a aba aberta;
- erro "!is_inside_tree" ao fechar a pausa enquanto a região era descarregada;
- avisos de áudio não liberado ao fechar o jogo.

Depois das correções, a pausa (abrir abas, fechar, sair) roda sem nenhum erro nem aviso no registro.

## Exportação

| Alvo | Resultado |
|---|---|
| Windows (`--export-release "Windows"`) | `SobARelva.exe` gerado sem erro (≈160 MB, pacote embutido) |
| Android (`--export-release "Android"`) | `SobARelva.apk` gerado sem erro (≈82 MB, arm64-v8a); assinatura conferida com `apksigner verify`: esquema v2 válido |
| Pacote do jogo exportado (mesmo conteúdo do EXE) | executado com `godot --main-pack` no Linux: abertura e menu principal normais, sem erros nem avisos no registro |

O plugin Oficina, os testes, as ferramentas e esta pasta `docs/` ficam fora dos pacotes exportados.

## Não testado

- APK num celular Android real; EXE num Windows real.
- Controle físico (gamepad) e tela de toque real.
- iOS (precisa de Mac).
- A missão principal inteira jogada por uma pessoa, do começo ao fim.
