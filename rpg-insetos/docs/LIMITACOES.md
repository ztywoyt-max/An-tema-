# Limitações conhecidas

O que ainda é provisório, incompleto ou **não foi verificado**. Mantido junto com `TESTES.md`.

## Material recebido

- As **ilustrações anexas** e a **"primeira imagem"** citadas no pedido **não chegaram** a esta sessão.
  A direção de arte foi definida só pelo texto. Quando chegarem, a paleta, as proporções e os
  personagens devem ser revistos contra elas.

## Arte e áudio

- Toda a arte é **procedural e provisória** (gerada por Python com pintura simulada). Valida escala,
  luz, leitura e animação, mas não tem o acabamento de ilustração feita à mão que o projeto pede.
  O formato (`rig.json` + PNGs de cor/normal/material) permite trocar por arte de artistas sem mudar código.
- As animações são **procedurais** (movimento das partes pintadas), sem quadros desenhados.
- Os heróis só têm arte **de costas**. Na exploração, andar em direção à câmera mostra as costas.
  Arte de frente e de perfil é o próximo passo de arte.
- Música, ambiências e efeitos são **sintetizados** e provisórios. Não há vozes.
- A interface é desenhada em código (formas e cores); molduras e ornamentos pintados ainda não existem.

## Conteúdo

- Uma região (Bosque Âmbar). Não há mapa-múndi nem outras regiões.
- 3 das 12 espécies são jogáveis; as outras 9 estão só nos dados (atributos, recursos, cultura).
- 3 dos 9 ataques combinados são jogáveis (os que usam Besouro, Borboleta e Louva-a-deus).
- Inglês cobre só os ~50 textos dos menus; diálogos, itens e habilidades estão só em português.
- O balanceamento foi verificado por **simulação** (`balanceamento_simulacao.txt`), não por
  pessoas jogando.

## Plataformas

- **O APK não foi instalado num celular real** e o **EXE não foi executado no Windows**. Os dois
  foram exportados sem erro; o pacote do jogo exportado foi executado no Linux (ver `TESTES.md`).
  Desempenho, toque e o renderizador Mobile no aparelho ainda precisam ser conferidos.
- O APK é assinado com **chave de teste**. Para publicar numa loja é preciso uma chave definitiva
  (segredos `ANDROID_KEYSTORE_*` no GitHub). APKs com chaves diferentes não se atualizam por cima:
  desinstale antes de instalar outro.
- Só **arm64-v8a** (sem celulares Android 32 bits antigos).
- **iOS não foi exportado**: precisa de um Mac com Xcode e conta de desenvolvedor da Apple.
- O **controle (gamepad)** e o **toque** estão mapeados e programados, mas não foram testados com
  um controle físico nem numa tela de toque real.

## Técnico

- A exploração não tem física: sem pulo, sem desníveis livres (o chão é plano por região).
- A missão principal não foi jogada do começo ao fim por uma pessoa; cada parte foi verificada
  separadamente (testes, conversas, batalhas e passeios automáticos com capturas).
- Regenerar os dados com `gerar_dados.gd` sobrescreve mudanças feitas no Inspector.
- O avanço automático de diálogos (`--falar`, só para desenvolvimento) não escolhe opções.
- As capturas foram feitas com renderização por software (sem placa de vídeo); numa GPU real a
  imagem é a mesma, mas mais fluida.
