"""Gera toda a arte procedural do projeto.

Uso:  python tools/art/build_all.py [alvo ...]
Sem argumentos gera tudo. Alvos: herois, inimigos, chefe, npcs, cenario, ui, vfx, logo.
"""
from __future__ import annotations

import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
ROOT = os.path.normpath(os.path.join(HERE, '..', '..'))
ART = os.path.join(ROOT, 'assets', 'art')


def out(*p):
    path = os.path.join(ART, *p)
    os.makedirs(path, exist_ok=True)
    return path


def herois(which=None):
    import hero_besouro, hero_borboleta, hero_louva
    jobs = {
        'louva': lambda: hero_louva.build_costas(out('characters', 'louva_deus', 'costas')),
        'besouro': lambda: hero_besouro.build_costas(out('characters', 'besouro', 'costas')),
        'borboleta': lambda: hero_borboleta.build_costas(out('characters', 'borboleta', 'costas')),
    }
    for k, fn in jobs.items():
        if which and k not in which:
            continue
        print('  -', k, flush=True)
        fn()


def inimigos(which=None):
    import enemies
    jobs = {
        'tesourinha': lambda: enemies.tesourinha(out('enemies', 'tesourinha')),
        'mosca': lambda: enemies.mosca(out('enemies', 'mosca_ladra')),
        'percevejo': lambda: enemies.percevejo(out('enemies', 'percevejo')),
    }
    for k, fn in jobs.items():
        if which and k not in which:
            continue
        print('  -', k, flush=True)
        fn()


def chefe(which=None):
    import boss_bird
    boss_bird.build(out('bosses', 'devorador'))


def npcs(which=None):
    import npcs as N
    jobs = {
        'formiga': lambda: N.formiga(out('npcs', 'formiga')),
        'formiga_guarda': lambda: N.formiga(out('npcs', 'formiga_guarda'), guarda=True, seed=72),
        'abelha': lambda: N.abelha(out('npcs', 'abelha')),
        'joaninha': lambda: N.joaninha(out('npcs', 'joaninha')),
        'joaninha_filhote': lambda: N.joaninha(out('npcs', 'joaninha_filhote'), filhote=True, seed=92),
        'ancia': lambda: N.ancia(out('npcs', 'ancia')),
    }
    for k, fn in jobs.items():
        if which and k not in which:
            continue
        t0 = time.time()
        fn()
        print(f'  - {k} ({time.time() - t0:.1f}s)', flush=True)


def cenario(which=None):
    import environment as E
    d = out('environment', 'bosque')
    t = out('environment', 'terreno')
    jobs = {
        'capim_1': lambda: E.capim(d, 'capim_1', 11, height=1700, lean=0.16, dry=0.35),
        'capim_2': lambda: E.capim(d, 'capim_2', 12, height=1400, lean=-0.22, dry=0.6, width=100),
        'capim_3': lambda: E.capim(d, 'capim_3', 13, height=1900, lean=0.05, dry=0.2, width=130),
        'folha_seca_1': lambda: E.folha_seca(d, 'folha_seca_1', 21),
        'folha_seca_2': lambda: E.folha_seca(d, 'folha_seca_2', 22, lobes=4, curl=0.5, hue=0.12),
        'folha_seca_3': lambda: E.folha_seca(d, 'folha_seca_3', 23, lobes=6, curl=0.25, hue=-0.1),
        'cogumelo_1': lambda: E.cogumelo(d, 'cogumelo_1', 31),
        'cogumelo_2': lambda: E.cogumelo(d, 'cogumelo_2', 32, cap_w=260, stem_h=360, spots=False),
        'cogumelo_luz': lambda: E.cogumelo(d, 'cogumelo_luz', 33, cap_w=200, stem_h=300, glow=1.0, cap_pal={
            'dark': E.rgb('#2a4a3a'), 'mid': E.rgb('#5aa08a'), 'light': E.rgb('#c8f4dc'), 'rim': E.rgb('#e0fff0'),
            'bounce': E.rgb('#60a080')}),
        'pedra_1': lambda: E.pedra(d, 'pedra_1', 41),
        'pedra_2': lambda: E.pedra(d, 'pedra_2', 42, w=420, h=300),
        'pedra_3': lambda: E.pedra(d, 'pedra_3', 43, w=820, h=520),
        'graveto': lambda: E.graveto(d, 'graveto', 51),
        'raiz': lambda: E.raiz(d, 'raiz', 52),
        'flor': lambda: E.flor(d, 'flor', 61),
        'flor_amarela': lambda: E.flor(d, 'flor_amarela', 62, petal=E.rgb('#f2c640'), center=E.rgb('#8a4a10'), height=1200),
        'trevo': lambda: E.trevo(d, 'trevo', 63),
        'casa_bolota': lambda: E.casa_bolota(d, 'casa_bolota', 71),
        'casa_bolota_2': lambda: E.casa_bolota(d, 'casa_bolota_2', 72, door_side=1),
        'casa_cogumelo': lambda: E.casa_cogumelo(d, 'casa_cogumelo', 73),
        'lanterna': lambda: E.lanterna(d, 'lanterna', 74),
        'bau': lambda: E.bau_noz(d, 'bau', 81),
        'bau_aberto': lambda: E.bau_noz(d, 'bau_aberto', 81, aberto=True),
        'flor_descanso': lambda: E.flor_descanso(d, 'flor_descanso', 82),
        'casca': lambda: E.casca_parede(d, 'casca', 83),
        'capinzal': lambda: E.capinzal(d, 'capinzal', 84),
        'teia': lambda: E.teia(d, 'teia', 85),
        'pena': lambda: E.pena_chao(d, 'pena', 86),
        'gota_resina': lambda: E.gota_resina(d, 'gota_resina', 87),
        'fundo_mata': lambda: E.fundo_mata(d, 'fundo_mata', 91),
        'fundo_clareira': lambda: E.fundo_mata(d, 'fundo_clareira', 92, sky_top=E.rgb('#d8a860'), sky_low=E.rgb('#fbe8b0'),
                                               far=E.rgb('#c49c64'), mid=E.rgb('#8a6c3c'), near=E.rgb('#5a4428')),
        'fundo_sombra': lambda: E.fundo_mata(d, 'fundo_sombra', 93, sky_top=E.rgb('#5a4630'), sky_low=E.rgb('#a08458'),
                                             far=E.rgb('#6a5236'), mid=E.rgb('#4a3a24'), near=E.rgb('#2a2016')),
        'chao_serapilheira': lambda: E.terreno(t, 'serapilheira', 101, 'serapilheira'),
        'chao_musgo': lambda: E.terreno(t, 'musgo', 102, 'musgo'),
        'chao_trilha': lambda: E.terreno(t, 'trilha', 103, 'trilha'),
    }
    for k, fn in jobs.items():
        if which and k not in which:
            continue
        t0 = time.time()
        fn()
        print(f'  - {k} ({time.time() - t0:.1f}s)', flush=True)


TARGETS = {'herois': herois, 'inimigos': inimigos, 'chefe': chefe, 'npcs': npcs, 'cenario': cenario}


def main(argv):
    names = [a for a in argv if not a.startswith('--')] or list(TARGETS)
    only = [a[7:] for a in argv if a.startswith('--only=')]
    for n in names:
        t = time.time()
        print(f'[arte] {n}...', flush=True)
        TARGETS[n](only[0].split(',') if only else None)
        print(f'[arte] {n} ok ({time.time() - t:.1f}s)', flush=True)


if __name__ == '__main__':
    main(sys.argv[1:])
