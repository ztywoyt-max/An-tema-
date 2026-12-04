# Decisões tomadas

O pedido original deixou várias escolhas em aberto e pediu para não parar em perguntas pequenas.
Estas são as decisões tomadas até aqui. Todas são reversíveis; ao lado de cada uma está o motivo e
o que mudar para desfazer.

## Produto

| Decisão | Motivo | Para mudar |
|---|---|---|
| Título provisório **Sob a Relva** | o projeto precisava de um nome para a tela de título e os arquivos; o nome final continua em aberto | `project.godot` (`config/name`), `export_presets.cfg`, logotipo em `tools/art/` |
| Antagonista da fatia: **O Devorador do Céu** (sabiá colossal), vila: **Vila do Toco** | o pedido pedia um chefe pássaro; narrativa e antagonista finais continuam em aberto | `resources/data/enemies/`, `tools/dialogos/gerar_dialogos.py` |
| Projeto na pasta `rpg-insetos/` do repositório do ANÁTEMA | era o único repositório disponível nesta sessão; a pasta é independente (não usa nada de fora dela) | mover a pasta para um repositório próprio junto com `.github/workflows/rpg-insetos.yml` |
| Identificador Android `org.sobarelva.fatiavertical`, versão 0.1.0 | provisório, até haver nome e editora | `export_presets.cfg` (trocar antes de publicar em loja: depois de publicado não muda) |
| Idioma principal pt-BR | pedido em português; inglês só nos menus por enquanto | `localization/textos.csv` |

## Motor e código

| Decisão | Motivo |
|---|---|
| **Godot 4.7.2 padrão** (não a versão .NET), **GDScript tipado** | exporta para Windows, Android e iOS sem dependências; .NET no Android ainda é experimental |
| Forward+ no PC, **Mobile** no Android | o renderizador Mobile é o recomendado para celulares Vulkan; os shaders funcionam nos dois |
| Dados como **Resources `.tres`** gerados por `tools/godot/gerar_dados.gd` | os números ficam num lugar só, versionáveis e editáveis no Inspector. **Atenção:** regenerar sobrescreve edições feitas no Inspector — escolha um dos dois caminhos |
| Diálogos em **JSON** gerados de um arquivo Python | toda a escrita fica num lugar só para revisão; o JSON é validado pelos testes |
| Salvamento em **JSON** com número de versão e migração | legível, fácil de depurar, tolerante a mudanças de formato |
| Autoloads pequenos e com papel único (ver `ARQUITETURA.md`) | evita um "GameManager" gigante |
| Ferramentas internas como **plugin de editor** (Oficina) e **argumentos de linha de comando** | o mesmo mecanismo serve ao editor, aos testes automáticos e às capturas da CI |

## Arte e áudio

| Decisão | Motivo |
|---|---|
| **2.5D de partes pintadas** (cartões 3D por parte do corpo, com normal map e material) em vez de modelos 3D com esqueleto | é o caminho mais curto para o visual pictórico pedido, reage à luz 3D e permite trocar a arte por ilustrações de artistas sem mudar código |
| Arte e áudio **procedurais e provisórios** (Python) | não havia ilustrações, sons nem músicas disponíveis (os anexos não chegaram) e não se usou nada de terceiros; tudo é gerado no próprio repositório, sem questão de licença |
| Heróis com arte só **de costas** | o pedido define heróis de costas no combate; na exploração a câmera fica atrás do líder pelo mesmo motivo. Andar em direção à câmera mostra as costas (ver `LIMITACOES.md`) |
| Interface desenhada **em código** (`UIKit`), sem texturas | uma linguagem visual única (resina, âmbar, quitina) aplicada a todos os menus; troca de estilo num lugar só |
| Fontes **Alegreya / Alegreya SC / Alegreya Sans** | licença OFL (livre para jogos comerciais), serifada com caráter de livro antigo sem cair no medieval |
| Áudio em OGG Vorbis | menor que WAV e com laço sem emenda no Godot |

## Jogo

| Decisão | Motivo |
|---|---|
| Exploração com **área caminhável sem física** (`WalkArea`) | barato e estável no celular, sem personagem preso em quinas; o custo é não haver pulos nem desníveis livres |
| Câmera de exploração **atrás do líder**, girável (Z/C, analógico direito) | heróis só têm arte de costas e o estilo pede enquadramento de cinema |
| Salvamento automático ao **trocar de área**, **antes de cada combate** e ao **descansar** | perder pouco progresso sem salvar a cada passo (gravação no celular custa) |
| Reações em tempo real com **telegrafia** (pose, brilho, som, anel que se fecha) e **janela ajustável** | justiça e acessibilidade pedidas; "reações assistidas" garante que ninguém fica preso por reflexo |
| **Simulação de balanceamento** como teste automático | evita mudanças de números que deixem encontros impossíveis ou triviais |
| Perfil gráfico padrão: **Alto** no PC, **Médio** no Android | prioriza fluidez no celular; o jogador pode mudar em Configurações |
| APK **arm64-v8a**, sem build Gradle | cobre os celulares Android atuais; Gradle só será preciso para plugins nativos (lojas, conquistas) |

## Entrega

| Decisão | Motivo |
|---|---|
| Builds como **artefatos do GitHub Actions**, sem releases | as releases deste repositório alimentam a atualização automática do launcher do ANÁTEMA; uma release do RPG seria baixada pelos launchers instalados |
| APK assinado com **chave de teste** quando não há segredos `ANDROID_KEYSTORE_*` | permite instalar e testar já; para a loja é preciso uma chave definitiva (guardar com cuidado: perdê-la impede atualizar o app) |
| SDK Android mínimo (`tools/android/preparar_sdk_minimo.sh`) | o ambiente de desenvolvimento desta sessão não alcança o repositório do Google; a CI usa o SDK oficial do runner |

## Notas técnicas (para não repetir erros)

- Em Godot 4.7, um método chamado `_enter_world` num `Node3D` é tratado como virtual do motor e
  chamado sozinho; no menu principal isso fazia o jogo pular direto para a região. O método se chama
  `_ir_para_o_mundo`.
- `set_anchors_preset(FULL_RECT)` num nó que já está na árvore mantém tamanho zero; use
  `set_anchors_and_offsets_preset`.
- O `libsndfile` trava ao gravar Vorbis longos; o sintetizador grava WAV temporário e converte com `ffmpeg`.
