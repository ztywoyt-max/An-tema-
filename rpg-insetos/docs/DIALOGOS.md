# Diálogos

Os textos ficam em `tools/dialogos/gerar_dialogos.py` (um só lugar para revisar a escrita) e são
gerados como JSON em `resources/dialogues/<id>.json`. O jogo lê apenas os JSON. Para regenerar:

```bash
python3 tools/dialogos/gerar_dialogos.py        # ou: Oficina → "Regenerar diálogos"
```

Os testes (`tests/test_world.gd`) e a Oficina validam todos os arquivos com `DataValidator`:
nós de destino, falantes, missões e itens citados, e a sintaxe de condições e ações.

## Formato

```json
{
  "falantes": { "taruma": { "nome": "Tarumã", "rig": "res://assets/art/characters/besouro/costas" } },
  "inicio": "primeira",
  "inicios": [ { "cond": "missao_feita:resina_para_melina", "no": "amiga" } ],
  "nos": {
    "primeira": {
      "quem": "",
      "fala": ["Primeira página.", "Segunda página com {n:gota_resina} gotas."],
      "opcoes": [
        { "texto": "Trazemos a resina.", "ir": "aceita", "acao": ["missao:iniciar:resina_para_melina"] },
        { "texto": "Quero ver suas mercadorias.", "acao": ["loja:melina"], "ir": "fim" },
        { "texto": "Só se tivermos o item.", "cond": "item:gota_resina>=3", "ir": "entrega" }
      ]
    },
    "aceita": { "quem": "", "fala": "...", "ir": "fim", "acao": "flag:falou_com_melina;seiva:10" }
  }
}
```

| Campo | Significado |
|---|---|
| `falantes` | personagens extras do diálogo (nome e pasta do rig para o retrato) |
| `inicio` | nó inicial padrão |
| `inicios` | lista de `{cond, no}`: o primeiro cuja condição vale escolhe o nó inicial |
| `quem` | `""` = o NPC com quem se fala; `"lider"` = herói líder; `"narrador"`; ou um id de `falantes` |
| `fala` | texto ou lista de páginas |
| `opcoes` | escolhas; cada uma pode ter `cond` (só aparece se valer), `acao` e `ir` |
| `ir` | próximo nó; `"fim"` (ou ausente, sem opções) encerra |
| `acao` | lista ou texto separado por `;`, executado ao entrar no nó / escolher a opção |
| `missao` | atalho: inicia a missão citada |

Marcadores no texto: `{lider}` (nome do líder), `{seiva}` (saldo), `{n:<item>}` (quantidade do item).

## Condições

`&&` (e) tem precedência sobre `||` (ou); `!` nega um termo.

| Condição | Verdadeira quando |
|---|---|
| `missao:<id>==N` (também `>=`, `<=`, `>`, `<`, `!=`) | etapa atual; `-1` = não iniciada; concluída = nº de etapas |
| `missao_feita:<id>` | missão concluída |
| `item:<id>>=N` | quantidade no inventário (sem comparação = tem pelo menos 1) |
| `flag:<nome>` | bandeira da partida verdadeira |

## Ações

| Ação | Efeito |
|---|---|
| `missao:iniciar:<id>` / `missao:etapa:<id>:<n>` / `missao:concluir:<id>` | progresso de missão |
| `item:dar:<id>:<n>` / `item:tirar:<id>:<n>` | inventário |
| `seiva:<n>` | moeda (seiva cristalizada) |
| `flag:<nome>` ou `flag:<nome>=<valor>` | bandeiras |
| `descansar`, `salvar`, `loja:<id>`, `evento:<nome>` | pedidos à região (descanso, menu de salvar, loja, evento roteirizado) |
