# Bíblia artística

## Pilares

1. **Escala**: a câmera vive na altura de um inseto. Capim é floresta, cogumelo é casa, uma pena
   caída é um destroço do tamanho de um navio, um pássaro ocupa o céu inteiro.
2. **Pintura viva**: tudo parece pintado à mão (pinceladas orientadas, contornos coloridos,
   sombreamento suave), mas reage à luz da cena em 3D — normal map, brilho e iridescência por parte.
3. **Luz conta a história**: cada área tem um perfil atmosférico (cor da luz, névoa, céu, saturação,
   contraste, umidade, temperatura) que tinge personagens e cenário juntos.
4. **Insetos de verdade**: anatomia correta (três pares de patas, élitros, antenas, palpos), materiais
   de quitina, escama e asa membranosa; nada de mascote arredondado.
5. **Legibilidade**: silhuetas claras, personagens destacados do fundo por névoa, contraluz e contorno.

## Referências de espírito (sem copiar)

- *Clair Obscur: Expedition 33* — combate frontal, grupo de costas, ordem de turnos, câmera dramática,
  chefes colossais, reações em tempo real.
- *Calpan* — acabamento pictórico, luz quente filtrada.
- *O Enigma do Medo* — personagens 2D/2.5D em cenários 3D.

As ilustrações e a "primeira imagem" citadas no pedido original **não chegaram** a esta sessão
(nenhum anexo foi recebido). A direção abaixo foi definida a partir do texto do pedido.

## Paleta do Bosque Âmbar

| Uso | Cor |
|---|---|
| Luz do sol filtrada | âmbar `#F2C46B` → mel `#E8A23C` |
| Chão de serapilheira | ferrugem `#8A4B22`, folha seca `#B8652A` |
| Musgo / vegetação | oliva `#7E8A3A`, capim `#B5B04A` |
| Sombra | vinho-acastanhado `#4A2A2E` (nunca preto puro) |
| Raízes Sombrias | verde úmido `#3E5A3A`, bioluminescência ciano `#7FF0D8` |
| Interface | resina escura `#2A1A10`, borda âmbar `#D9A55A`, texto marfim `#F1E2C4` |

## Personagens (2.5D)

- Cada personagem é um **rig de partes pintadas** (cabeça, tórax, abdômen, patas, asas, antenas,
  élitros...) gerado por `tools/art/*.py` com três mapas por parte: cor, **normal** e **material**
  (R iridescência, G emissão, B brilho).
- O rig é montado em 3D (`PaintedRig3D`) como cartões voltados para a câmera, com profundidade por
  parte, sombra projetada e animações por família anatômica (`RigAnims`: idle, walk, attack, skill,
  cast, hit, defend, dodge, talk, defeat; o chefe ainda tem roar, takeoff, airborne, dive, talon,
  wing_gust, fury e land).
- **Heróis** têm arte de **costas** (são vistos por trás no combate e na exploração); NPCs e inimigos
  têm arte de **frente**.
- Shaders `insect_part` / `insect_part_translucent`: iridescência dependente do ângulo (élitros da
  Aurélia, carapaça do Tarumã), brilho especular de quitina, translucidez de asa com luz por trás,
  contorno de luz (rim) na cor da atmosfera, dissolução para quedas e evoluções.
- Evoluções trocam a **variante visual** do rig (ex.: o chifre do Tarumã cresce e ganha dentes).

## Cenário

Camadas de profundidade em todas as cenas:

1. **Horizonte pintado** (`backdrop.gdshader`) com névoa e rolagem de paralaxe.
2. **Fundo** de capins gigantes, cogumelos e raízes (cartões pintados com balanço de vento).
3. **Plano médio** jogável: casas de cogumelo e bolota, lanternas, flores, pedras, folhas, penas.
4. **Chão pintado** (`ground_painted.gdshader`): serapilheira, musgo e trilha misturados por um mapa
   de pintura (splat) gerado da própria área caminhável.
5. **Primeiro plano** que vaza do quadro (capins perto da câmera somem com pontilhado quando
   atrapalham a visão — `prop_near_fade`).
6. **Ar**: raios de luz volumétricos falsos (`light_shaft`), pólen, esporos, poeira, bioluminescência,
   gotas de orvalho com refração (`dew_drop`).

## Atmosferas

Nove perfis em `resources/data/atmospheres/` (Bosque Âmbar, Vila, Raízes Sombrias, Clareira do
Devorador e cinco previstos para próximas regiões: Mata Carmesim, Mar de Orvalho, Extensão Ocre,
Profundezas de Vidro, Ruínas Gigantes). A troca entre zonas é interpolada.

## Interface

Materiais do mundo: **resina** (painéis), **âmbar** (bordas e destaque), **quitina** (botões),
**seda** (texto claro). Medalhões redondos para retratos e ordem de turnos, barras pintadas com
rastro de dano. Fontes livres (OFL): **Alegreya SC** (títulos), **Alegreya** itálico (frases),
**Alegreya Sans** (interface).

## O que é provisório

Toda a arte atual é **procedural** (gerada por código Python com pintura simulada) e serve para
validar escala, luz, leitura e animação. Ela deve ser substituída ou retocada por arte feita por
artistas mantendo os mesmos formatos (`rig.json` + PNGs de cor/normal/material), sem mudar código.
