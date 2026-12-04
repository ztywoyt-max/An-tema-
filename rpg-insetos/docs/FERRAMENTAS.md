# Ferramentas

## Oficina (plugin do editor)

`addons/oficina/` — painel no lado direito do editor do Godot (ativado em `project.godot`).

| Seção | O que faz |
|---|---|
| Testar batalha | escolhe um encontro (`resources/data/encounters`) e abre a batalha; opção de heróis automáticos |
| Testar região | abre o Bosque Âmbar num ponto de interesse, com etapa da missão escolhida e introdução pulada |
| Opções de execução | perfil gráfico do teste e capturas automáticas a cada 3 s (`user://capturas`) |
| Verificações | roda os testes automáticos, a verificação de scripts e a simulação de balanceamento (processos Godot sem janela; resultado no painel) |
| Gerar conteúdo | regenera diálogos, efeitos sonoros, ambiências e música, e a arte (Python) e reimporta |

Os geradores Python precisam de Python 3 com `numpy`, `scipy`, `opencv-python`, `Pillow` e
`soundfile` (e `ffmpeg` no PATH para as faixas longas de áudio).

## Geradores

| Comando | Gera |
|---|---|
| `python3 tools/art/build_all.py [herois inimigos chefe npcs cenario ui vfx logo]` | arte pintada (`assets/art/`) |
| `python3 tools/audio/sintetizar.py [sfx\|amb\|musica] [--only=a,b]` | áudio (`assets/audio/`) |
| `python3 tools/dialogos/gerar_dialogos.py` | diálogos (`resources/dialogues/`) |
| `godot --headless --path . -s res://tools/godot/gerar_dados.gd` | dados de jogo (`resources/data/`) |
| `godot --headless --path . -s res://tools/godot/gerar_tema.gd` | tema da interface (`resources/ui/`) |

## Argumentos de desenvolvimento

Passados depois de `--` na linha de comando (ou pela Oficina). Não fazem nada sem eles.

| Argumento | Onde | Efeito |
|---|---|---|
| `--cena=<res://...>` | abertura | abre outra cena no lugar do menu |
| `--encontro=<id>` | batalha | encontro a carregar |
| `--auto` | batalha | heróis agem sozinhos (observação, capturas) |
| `--sem-intro` | região | pula a cena de introdução |
| `--pos=x,z[,graus]` | região | posição e direção iniciais |
| `--etapa=missao:n[,missao:n]` | região | inicia e avança missões |
| `--itens=id:n,...` | região | dá itens |
| `--flags=a,b` | região | liga bandeiras |
| `--tour=x,z,graus;...` `--tour-intervalo=s` | região | teleporta o grupo por pontos, captura em cada um |
| `--pausa=aba,aba,...` `--pausa-espera=s` | região | abre a pausa e percorre as abas, capturando cada uma |
| `--falar=<npc>` `--falar-intervalo=s` | região | conversa com o NPC ao carregar |
| `--sair-ao-fim` | região | fecha o jogo ao terminar o tour/pausa |
| `--perfil=0\|1\|2` | qualquer | perfil gráfico |
| `--capturar=<pasta>[,intervalo]` | qualquer | salva quadros PNG (intervalo 0 = só capturas pedidas) |
| `--capturar-em=s1;s2` | qualquer | capturas em instantes exatos |
| `--sair-apos=s` | qualquer | fecha o jogo depois de s segundos |

Capturas sem monitor (Linux): `xvfb-run -a -s "-screen 0 1600x900x24" godot --path . -- ...`.

## Exportação

Predefinições em `export_presets.cfg`:

- **Windows** — `builds/windows/SobARelva.exe`, x86_64, pacote embutido.
- **Android** — `builds/android/SobARelva.apk`, arm64-v8a, sem Gradle, tela cheia imersiva,
  paisagem, assinado. Precisa do Android SDK (platform-tools e build-tools) configurado em
  *Editor → Configurações do Editor → Exportar → Android*. A chave de loja vai por variáveis
  `GODOT_ANDROID_KEYSTORE_RELEASE_PATH/_USER/_PASSWORD` (ou segredos `ANDROID_KEYSTORE_*` no GitHub).

Sem Android SDK (por exemplo num servidor sem acesso ao repositório do Google),
`tools/android/preparar_sdk_minimo.sh <pasta>` monta um SDK mínimo só para exportar: um `apksigner`
compatível feito sobre a biblioteca oficial `apksig` (assinaturas v1/v2) e um `adb` substituto.

No GitHub, `.github/workflows/rpg-insetos.yml` faz tudo isso sozinho a cada push e publica os
arquivos como artefatos do run.
