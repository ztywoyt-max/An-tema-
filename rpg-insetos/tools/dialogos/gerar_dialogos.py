#!/usr/bin/env python3
"""Gera os diálogos do Bosque Âmbar em resources/dialogues/*.json.
Escrever aqui (Python) permite revisar o texto num só lugar; o jogo lê só os JSON.
Formato: ver docs/DIALOGOS.md."""
import json, os

OUT = os.path.join(os.path.dirname(__file__), '..', '..', 'resources', 'dialogues')
HER = {
    'taruma': {'nome': 'Tarumã', 'rig': 'res://assets/art/characters/besouro/costas'},
    'aurelia': {'nome': 'Aurélia', 'rig': 'res://assets/art/characters/borboleta/costas'},
    'quina': {'nome': 'Quina', 'rig': 'res://assets/art/characters/louva_deus/costas'},
}
ANCIA = {'nome': 'Anciã Ébano', 'rig': 'res://assets/art/npcs/ancia'}
Q = 'sombra_sobre_a_vila'


def save(name, d):
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, name + '.json'), 'w', encoding='utf-8') as f:
        json.dump(d, f, ensure_ascii=False, indent=1)


def falantes(**extra):
    d = dict(HER)
    d.update(extra)
    return d


# ------------------------------------------------------------------ introdução
save('intro', {
    'falantes': falantes(ancia=ANCIA),
    'inicio': 'a',
    'nos': {
        'a': {'quem': 'narrador', 'fala': [
            'Sob o toco de um carvalho caído, onde a luz chega em fatias de âmbar, vive a Vila do Toco.',
            'Para quem tem seis patas, uma folha é um telhado, uma gota de orvalho é um lago — e o céu nunca foi uma ameaça.',
            'Até três dias atrás. Ao meio-dia, uma sombra do tamanho do mundo passou sobre as casas. E duas operárias não voltaram da colheita.'],
            'ir': 'b'},
        'b': {'quem': 'taruma', 'fala': 'A vila inteira está falando baixo. A Anciã Ébano mandou nos chamar ao Salão do Toco.', 'ir': 'c'},
        'c': {'quem': 'quina', 'fala': 'Então vamos. Quanto antes soubermos o que caça aqui, antes eu decido onde cortar.', 'ir': 'd'},
        'd': {'quem': 'aurelia', 'fala': 'Calma, Quina. Primeiro, escutar. A casa-cogumelo fica a oeste da praça.',
              'acao': ['flag:intro_vista']},
    },
})

# ------------------------------------------------------------------ Anciã Ébano
save('ancia', {
    'falantes': falantes(ancia=ANCIA),
    'inicio': 'encontro',
    'inicios': [
        {'cond': 'missao_feita:' + Q, 'no': 'depois'},
        {'cond': 'missao:%s==4' % Q, 'no': 'relato'},
        {'cond': 'missao:%s==3' % Q, 'no': 'lembrete_clareira'},
        {'cond': 'missao:%s==2' % Q, 'no': 'penas'},
        {'cond': 'missao:%s==1' % Q, 'no': 'lembrete_trilha'},
    ],
    'nos': {
        'encontro': {'quem': 'ancia', 'fala': [
            'Tarumã. Aurélia. Quina. Que bom que vieram antes do meio-dia... a sombra costuma voltar quando o sol fica a pino.',
            'Sou velha o bastante para lembrar do último inverno longo. Nunca vi nada assim. Uma asa que apaga o sol inteiro.'],
            'opcoes': [
                {'texto': 'O que exatamente a senhora viu?', 'ir': 'viu'},
                {'texto': 'Onde as operárias desapareceram?', 'ir': 'onde'},
                {'texto': 'Diga o que precisa de nós.', 'ir': 'pedido'},
            ]},
        'viu': {'quem': 'ancia', 'fala': [
            'Primeiro o vento mudou. As folhas do teto se curvaram todas para o mesmo lado, como se respirassem fundo.',
            'Depois, o escuro. E um grito tão alto que a resina das paredes rachou. Era um grito com bico, filhos. Com bico.'],
            'opcoes': [
                {'texto': 'Onde as operárias desapareceram?', 'ir': 'onde'},
                {'texto': 'Diga o que precisa de nós.', 'ir': 'pedido'},
            ]},
        'onde': {'quem': 'ancia', 'fala': 'Na Trilha das Raízes, a caminho da Clareira do Sabiá. A colheita de sementes daquela clareira alimenta metade da vila.',
                 'opcoes': [
                     {'texto': 'O que exatamente a senhora viu?', 'ir': 'viu'},
                     {'texto': 'Diga o que precisa de nós.', 'ir': 'pedido'},
                 ]},
        'pedido': {'quem': 'ancia', 'fala': [
            'Sigam pela Trilha das Raízes. Procurem sinais: o que cai de uma criatura dessas não passa despercebido.',
            'Tragam-me o que encontrarem. Um inimigo que se conhece é metade de um inimigo. Vou avisar o Cabo Saúva para abrir o portão.'],
            'ir': 'aceite'},
        'aceite': {'quem': 'taruma', 'fala': 'Pode contar conosco, Anciã. Nenhuma sombra vai pousar nesta vila enquanto eu tiver chifre.',
                   'acao': ['missao:etapa:%s:1' % Q, 'flag:portao_liberado']},
        'lembrete_trilha': {'quem': 'ancia', 'fala': 'A Trilha das Raízes começa no portão norte. Procurem sinais da sombra... e voltem inteiros.'},
        'penas': {'quem': 'ancia', 'fala': [
            'Penas... Deixem-me ver. Cada uma é mais longa que a minha casa.',
            'Isto é de um sabiá, filhos. Um pássaro jovem e faminto. Aprendeu que a clareira tem comida fácil — e nós somos a comida.',
            'Não podemos vencer um céu. Mas podemos ensiná-lo a ter medo de nós. Vão até a clareira e façam esse pássaro desistir.'],
            'acao': ['item:tirar:pena_caida:3', 'missao:etapa:%s:3' % Q], 'ir': 'penas_b'},
        'penas_b': {'quem': 'quina', 'fala': 'Um pássaro não tem carapaça nas asas. Se ele pousar perto do chão, é ali que eu corto.',
                    'ir': 'penas_c'},
        'penas_c': {'quem': 'ancia', 'fala': 'E se alguém de vocês for levado no bico, os outros não hesitem. Ataquem o bico. Ele solta.'},
        'lembrete_clareira': {'quem': 'ancia', 'fala': 'A Clareira do Sabiá fica no fim da trilha, depois da raiz grande. Descansem na flor antes de seguir.'},
        'relato': {'quem': 'ancia', 'fala': [
            'Vocês voltaram. Todos os três. Ouvi o grito dele daqui — mas desta vez era um grito de fuga.',
            'O Devorador vai lembrar desta clareira como um lugar que morde. É assim que os pequenos sobrevivem aos grandes.',
            'Levem isto. Uma pena do próprio céu, pendurada num fio de seda. Que lembre vocês de que nada é grande demais.'],
            'acao': ['missao:concluir:%s' % Q, 'flag:vila_salva'], 'ir': 'relato_b'},
        'relato_b': {'quem': 'aurelia', 'fala': 'E as operárias da colheita, Anciã? Acha que...',
                     'ir': 'relato_c'},
        'relato_c': {'quem': 'ancia', 'fala': 'Encontraram o caminho de casa pelas raízes, ao amanhecer. Assustadas, mas vivas. A vila deve isso a vocês.'},
        'depois': {'quem': 'ancia', 'fala': [
            'A vila dorme tranquila outra vez. Mas o bosque é maior que esta clareira, e o céu é maior que o bosque.',
            'Quando quiserem ir além das raízes, venham falar comigo. Há histórias sobre o Mar de Orvalho que nunca contei a ninguém.'],
            'opcoes': [
                {'texto': 'Conte uma dessas histórias.', 'ir': 'historia'},
                {'texto': 'Até logo, Anciã.', 'ir': 'fim'},
            ]},
        'historia': {'quem': 'ancia', 'fala': 'Dizem que, depois da poça grande, as libélulas constroem cidades de vidro sobre a água. Um dia vocês verão. (Fim da fatia vertical.)'},
    },
})

# ------------------------------------------------------------------ Cabo Saúva
save('cabo_sauva', {
    'falantes': falantes(),
    'inicio': 'fechado',
    'inicios': [
        {'cond': 'flag:vila_salva', 'no': 'heroi'},
        {'cond': 'flag:portao_liberado', 'no': 'aberto'},
    ],
    'nos': {
        'fechado': {'quem': '', 'fala': [
            'Alto! Desde a sombra, o portão norte está fechado. Ordem da Anciã Ébano.',
            'Querem passar? Falem com ela no Salão do Toco, a casa-cogumelo a oeste. Sem a palavra dela, nem uma formiga sai.']},
        'aberto': {'quem': '', 'fala': [
            'A Anciã mandou abrir para vocês. Que a colônia os proteja.',
            'Um conselho de soldado: tesourinhas guardam a fresta logo depois da raiz. Se chegarem por trás delas, golpeiem primeiro.'],
            'opcoes': [
                {'texto': 'Alguma outra dica sobre a trilha?', 'ir': 'dica'},
                {'texto': 'Obrigado, Cabo.', 'ir': 'fim'},
            ]},
        'dica': {'quem': '', 'fala': 'Há cascas soltas e capinzais fechando trilhas antigas. Um chifre forte ou uma lâmina abrem passagem. E não confiem em sombra parada nas raízes escuras.'},
        'heroi': {'quem': '', 'fala': 'Bate-pernas! Digo, bem-vindos! A colônia inteira já sabe o que fizeram na clareira.'},
    },
})

# ------------------------------------------------------------------ Melina (abelha mercadora)
R = 'resina_para_melina'
save('melina', {
    'falantes': falantes(),
    'inicio': 'primeira',
    'inicios': [
        {'cond': 'missao_feita:' + R, 'no': 'amiga'},
        {'cond': 'missao:%s==1' % R, 'no': 'entrega'},
        {'cond': 'missao:%s==0' % R, 'no': 'lembrete'},
    ],
    'nos': {
        'primeira': {'quem': '', 'fala': [
            'Zzz... bem-vindos à banca da Melina! Néctar, seiva, âmbar quente — tudo pago em seiva cristalizada, nada de fiado.',
            'Ah, e se forem para a trilha: preciso de resina fresca para selar a banca antes da chuva. Três gotas. Pago bem.'],
            'opcoes': [
                {'texto': 'Trazemos a resina.', 'ir': 'aceita', 'acao': ['missao:iniciar:' + R]},
                {'texto': 'Quero ver suas mercadorias.', 'acao': ['loja:melina'], 'ir': 'fim'},
                {'texto': 'Agora não.', 'ir': 'fim'},
            ]},
        'aceita': {'quem': '', 'fala': 'Zzz! As gotas brilham como pequenas lanternas, ficam presas às raízes e às cascas. Não deixem a resina grudar nas antenas!'},
        'lembrete': {'quem': '', 'fala': 'Já tem {n:gota_resina} de 3 gotas de resina. Enquanto isso, quer comprar algo?',
                     'opcoes': [
                         {'texto': 'Quero ver suas mercadorias.', 'acao': ['loja:melina'], 'ir': 'fim'},
                         {'texto': 'Volto depois.', 'ir': 'fim'},
                     ]},
        'entrega': {'quem': '', 'fala': ['Três gotas! E que cheiro... resina de raiz velha, a melhor.',
                                         'Tome. Um anel de seda para as antenas: faz o ar parecer mais claro. E um pouco de seiva pelo trabalho.'],
                    'acao': ['item:tirar:gota_resina:3', 'missao:concluir:' + R],
                    'opcoes': [
                        {'texto': 'Quero ver suas mercadorias.', 'acao': ['loja:melina'], 'ir': 'fim'},
                        {'texto': 'Obrigado, Melina.', 'ir': 'fim'},
                    ]},
        'amiga': {'quem': '', 'fala': 'Zzz, meus fregueses favoritos! A banca está selada e o estoque, cheio. O que vai ser?',
                  'opcoes': [
                      {'texto': 'Quero ver suas mercadorias.', 'acao': ['loja:melina'], 'ir': 'fim'},
                      {'texto': 'Só passando.', 'ir': 'fim'},
                  ]},
    },
})

# ------------------------------------------------------------------ Dona Sete-Pintas e Pintinha
P = 'pintinha_sumiu'
save('sete_pintas', {
    'falantes': falantes(),
    'inicio': 'aflita',
    'inicios': [
        {'cond': 'missao_feita:' + P, 'no': 'grata'},
        {'cond': 'missao:%s==1' % P, 'no': 'alivio'},
        {'cond': 'missao:%s==0' % P, 'no': 'lembrete'},
    ],
    'nos': {
        'aflita': {'quem': '', 'fala': [
            'Vocês vão para a trilha? Por favor... minha caçula, Pintinha, foi brincar perto das raízes ontem e não voltou.',
            'Ela é pequena, tem só duas pintas ainda. Gosta de se esconder atrás do capinzal alto, onde a gente não alcança.'],
            'opcoes': [
                {'texto': 'Vamos encontrá-la.', 'acao': ['missao:iniciar:' + P], 'ir': 'promessa'},
                {'texto': 'Faremos o possível.', 'acao': ['missao:iniciar:' + P], 'ir': 'promessa'},
            ]},
        'promessa': {'quem': 'quina', 'fala': 'Capinzal alto? Deixe comigo. Minhas lâminas abrem qualquer cortina de capim.'},
        'lembrete': {'quem': '', 'fala': 'Alguma notícia da Pintinha? O capinzal fica à direita da trilha, depois da fresta das tesourinhas...'},
        'alivio': {'quem': '', 'fala': ['Ela está bem? Ela está bem! Ah, céus de folha...',
                                        'Tomem, por favor. Tarsos de cera — minha avó dizia que dão passos que não escorregam.'],
                   'acao': ['missao:concluir:' + P]},
        'grata': {'quem': '', 'fala': 'Pintinha não para de contar sobre a "louva-a-deus gigante que cortou o mundo". Obrigada, de verdade.'},
    },
})

save('pintinha', {
    'falantes': falantes(),
    'inicio': 'achada',
    'inicios': [{'cond': 'flag:pintinha_salva', 'no': 'em_casa'}],
    'nos': {
        'achada': {'quem': '', 'fala': [
            'Ah! Vocês não são a sombra, são? ...Ufa.',
            'Eu me escondi aqui quando o céu escureceu, e aí o capim fechou e eu não sabia voltar. Minha mãe deve estar furiosa.'],
            'ir': 'achada_b'},
        'achada_b': {'quem': 'aurelia', 'fala': 'Ela está aflita, não furiosa. Vá para casa pelo caminho aberto, rente às raízes. Nós vigiamos daqui.',
                     'acao': ['missao:iniciar:' + P, 'missao:etapa:%s:1' % P, 'flag:pintinha_salva']},
        'em_casa': {'quem': '', 'fala': 'Quando eu crescer quero ter sete pintas e um chifre igual ao seu, Tarumã!'},
    },
})

# ------------------------------------------------------------------ Operária (sabor e dicas)
save('operaria', {
    'falantes': falantes(),
    'inicio': 'a',
    'inicios': [{'cond': 'flag:vila_salva', 'no': 'paz'}],
    'nos': {
        'a': {'quem': '', 'fala': 'Desculpem, carga pesada. Sementes da última colheita — as que conseguimos salvar antes da sombra.',
              'opcoes': [
                  {'texto': 'Precisa de ajuda?', 'ir': 'ajuda'},
                  {'texto': 'Viu alguma coisa na trilha?', 'ir': 'trilha'},
                  {'texto': 'Boa sorte com a carga.', 'ir': 'fim'},
              ]},
        'ajuda': {'quem': '', 'fala': 'Ajuda? Uma formiga carrega cinquenta vezes o próprio peso! ...Mas obrigada. Ninguém nunca pergunta.'},
        'trilha': {'quem': '', 'fala': [
            'Vi uma casca solta na raiz à esquerda da trilha. Atrás dela tem um oco — as velhas falam de um baú esquecido ali.',
            'E dizem que, depois da poça de orvalho, só quem plana chega ao outro lado.']},
        'paz': {'quem': '', 'fala': 'A colheita recomeçou! Dá até para ouvir as cigarras de novo.'},
    },
})

# ------------------------------------------------------------------ Flor de descanso
save('descanso', {
    'inicio': 'a',
    'nos': {
        'a': {'quem': 'narrador', 'fala': 'O perfume da flor acalma as antenas. O néctar no fundo da corola ainda está morno.',
              'opcoes': [
                  {'texto': 'Descansar (recupera vida e energia)', 'acao': ['descansar'], 'ir': 'fim'},
                  {'texto': 'Descansar e salvar o jogo', 'acao': ['descansar', 'salvar'], 'ir': 'fim'},
                  {'texto': 'Seguir viagem', 'ir': 'fim'},
              ]},
    },
})

# ------------------------------------------------------------------ Clareira (antes do chefe) e bloqueios
save('clareira', {
    'falantes': falantes(),
    'inicio': 'a',
    'nos': {
        'a': {'quem': 'narrador', 'fala': [
            'A trilha se abre numa clareira de terra batida. Sementes espalhadas. Penas por toda parte, cada uma do tamanho de uma ponte.',
            'O vento muda. As folhas se curvam todas para o mesmo lado.'], 'ir': 'b'},
        'b': {'quem': 'aurelia', 'fala': 'Está vindo. Sinto nas asas — o ar inteiro está sendo puxado para cima.', 'ir': 'c'},
        'c': {'quem': 'taruma', 'fala': 'Formação! Eu seguro a frente. Quina, nas pernas dele. Aurélia, mantenha a gente de pé!',
              'acao': ['evento:chefe']},
    },
})

save('clareira_cedo', {
    'falantes': falantes(),
    'inicio': 'a',
    'nos': {
        'a': {'quem': 'quina', 'fala': 'Penas enormes adiante, e o chão marcado por garras. Melhor entender o que enfrentamos antes de entrar. A Anciã precisa ver as penas.'},
    },
})

save('clareira_pos', {
    'falantes': falantes(),
    'inicio': 'a',
    'nos': {
        'a': {'quem': 'narrador', 'fala': 'O Devorador do Céu sobe em espiral, gritando, e some além das copas. Na clareira, só o silêncio — e uma chuva lenta de penugem.', 'ir': 'b'},
        'b': {'quem': 'aurelia', 'fala': 'Ele foi embora. Não para sempre, talvez... mas vai pensar duas vezes.', 'ir': 'c'},
        'c': {'quem': 'taruma', 'fala': 'Vamos contar à Anciã. A vila pode voltar a colher.'},
    },
})

print('diálogos gerados em', os.path.abspath(OUT))
