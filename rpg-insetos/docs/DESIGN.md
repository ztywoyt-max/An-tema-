# Design de jogo — fatia vertical 0.1

Documento vivo. Tudo o que está marcado como **(previsto)** existe nos dados, mas ainda não é jogável.

## Conceito

Civilizações de insetos inteligentes num mundo visto de seis patas. A escala é o tema:
uma árvore é uma cidade, uma poça é um mar, uma folha seca é um telhado e um pássaro é um
desastre natural. Nada de reino medieval com roupa de inseto: cada povo tem uma cultura que nasce
do próprio corpo (o besouro mede honra pelas marcas da carapaça; a borboleta guarda memória em
padrões de escamas; o louva-a-deus caça em silêncio e troca histórias uma vez por estação).

Tom: maravilhamento e perigo. Bonito de dia, ameaçador quando a sombra de uma asa cobre o sol.

## Fatia vertical: Bosque Âmbar

| Área | O que tem |
|---|---|
| **Vila do Toco** | sob um carvalho caído; Salão da Anciã Ébano (besouro), banca de Melina (abelha, loja), Dona Sete-Pintas e Pintinha (joaninhas), Cabo Saúva (formiga-guarda no portão de raízes), operária, baú, flor de descanso |
| **Trilha das Raízes** | penas caídas (pistas), gotas de resina (coleta), tesourinhas guardando uma fresta, mosca-ladra patrulhando; casca solta (Investida) com baú escondido; capinzal fechado (Lâmina) |
| **Raízes Sombrias** | luz verde e úmida, cogumelos bioluminescentes, teias; percevejo-escudo; Pintinha perdida (missão secundária); baú |
| **Recanto escondido** | só se chega **planando** sobre a poça de orvalho (Borboleta); amuleto e orvalho puro |
| **Clareira do Sabiá** | emboscada de tesourinhas na raiz; flor de descanso; o **Devorador do Céu** |

Missões: **Sombra sobre a Vila** (principal: falar com a Anciã → achar penas → levar à Anciã →
enfrentar o Devorador → voltar), **Pintinha Sumiu** e **Resina para Melina** (secundárias).

## Grupo jogável

| Herói | Espécie / linhagem | Papel | Recurso | Habilidade de campo |
|---|---|---|---|---|
| **Tarumã** | Besouro-rinoceronte | Guardião / quebra-postura | **Carapaça**: acumula ao golpear, defender, aparar e apanhar; acima de 60 reduz dano em 15% e alimenta o Contragolpe Blindado | **Investida** — derruba cascas, gravetos e paredes de terra |
| **Aurélia** | Borboleta, linhagem Helicônia | Suporte / dano de luz | **Pigmento**: gerado ao atacar, paga a **Muda de Padrão** (Aurora cura, Brasa +20% dano e queimadura, Véu protege, Miragem ilude) | **Planar** — atravessa vãos e alcança pontos altos |
| **Quina** | Louva-a-deus | Caçadora / dano crítico | **Foco de Caça**: cresce ao esperar e observar; gasto em golpes de execução | **Lâmina** — corta capins, teias e cipós |

## As 12 espécies

Todas têm atributos, recurso exclusivo, cultura, habilidade de exploração e linhagens nos dados
(`resources/data/species/`). Três são jogáveis nesta fatia; as outras nove estão descritas para as
próximas regiões.

| Espécie | Papel | Recurso | Exploração | Linhagens |
|---|---|---|---|---|
| Besouro | Guardião / quebra-postura | Carapaça | Investida | rinoceronte, veado, bombardeiro, joia, rolador |
| Borboleta | Suporte / dano de luz | Pigmento | Planar | Helicônia, Morpho, Olho-de-coruja |
| Louva-a-deus | Caçadora / crítico | Foco de Caça | Lâmina | orquídea, comum, folha-seca, espinho |
| Formiga **(previsto)** | Coordenação / controle | Feromônios | Trilha de Feromônio | cortadeira, de-fogo, tecelã |
| Abelha **(previsto)** | Cura / sustento | Néctar | Polinizar | — |
| Vespa **(previsto)** | Dano contínuo / execução | Toxicidade | Ferrão | caçadora, oleira |
| Mariposa **(previsto)** | Controle / dano noturno | Fototropismo | Atração | atlas, lua |
| Vaga-lume **(previsto)** | Suporte / revelação | Luminescência | Iluminar | — |
| Libélula **(previsto)** | Velocidade / caça aérea | Impulso | Voo Rasante | imperador, rubi |
| Gafanhoto **(previsto)** | Mobilidade / explosivo | Tensão | Salto | migratório, pintado |
| Cigarra **(previsto)** | Controle sonoro / bardo | Ressonância | Canto | do-cerrado, verde, periódica |
| Lagarta **(previsto)** | Resistência / transformação | Metamorfose | Ponte de Seda | de-fogo, mede-palmos |

Sinergias: 9 ataques combinados registrados, 3 jogáveis (pares entre Besouro, Borboleta e Louva-a-deus).

## Combate

- **Frontal**, três heróis de costas no primeiro plano, inimigos à frente; câmera dirigida por plano
  (geral, comando do herói, seleção de alvo, habilidade, ataque inimigo, revelação do chefe, vitória).
- **Ordem de turnos** por agilidade, visível à esquerda (medalhões), com previsão de várias rodadas.
- **Comandos** ao lado do herói ativo: Atacar, Habilidades, Combinado, Itens, Defender, Fugir
  (e a ação de recurso, como Muda de Padrão).
- **Ímpeto**: barra que enche ao agir e reagir bem; libera a **suprema** de cada herói.
- **Pontos fracos e partes**: alvos por parte (o olho, as asas e as garras do Devorador); quebrar
  partes muda o comportamento do chefe.
- **Postura**: dano de impacto e aparar enchem a postura; quebrada, o inimigo perde o turno e
  recebe dano extra.
- **Reações em tempo real**: cada ataque inimigo telegrafa o golpe (pose, brilho, som e anel que se
  fecha). **Esquivar** evita o dano; **aparar** no instante certo anula e enche postura; aparar
  perfeito abre **contragolpe**. Acessibilidade: janela de reação ajustável (×0,75 a ×2) e
  **reações assistidas** (o jogo reage por você com dano reduzido).
- **Juice**: hitstop, tremor e soco de câmera (ajustáveis), números de dano (desligáveis), clarões
  (redutíveis), VFX de corte, ondas e partículas, música que muda para o chefe.
- **Balanceamento** verificado por simulação (`docs/balanceamento_simulacao.txt`): encontros comuns
  vencíveis em todos os níveis testados; o chefe exige usar habilidades e reagir.

## Exploração

Movimento livre do líder relativo à câmera, grupo seguindo a trilha de passos, área caminhável
com colisão, interação por proximidade (falar, pegar, abrir, examinar, quebrar, cortar, planar,
descansar), inimigos visíveis com cone de visão e patrulha (atacar primeiro pelas costas dá vantagem;
ser visto pode virar emboscada), caminhos alternativos abertos pelas habilidades de campo, segredos,
baús, pontos de descanso (curam e salvam), loja, mapa com névoa do que não foi visitado, diário de
missões e bestiário.

## Progressão

Experiência e níveis por personagem; **Pontos de Muda** compram nós da árvore de habilidades;
**evoluções** por linhagem mudam atributos, habilidades e o corpo (variante visual do rig);
equipamento por **anatomia** (cabeça, dorso, membros, amuleto, conforme a espécie); materiais
raros vindos de inimigos e do chefe.

## Salvamento

Espaços manuais + salvamento automático (ao descansar, ao entrar numa nova área e antes de cada
combate), com
número de versão e migração de formatos antigos (testado).
