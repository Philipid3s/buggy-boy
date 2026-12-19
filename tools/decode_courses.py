"""Analyse statistique des circuits de COURSES.DAT (Buggy Boy, Atari ST).

Usage : python -I tools/decode_courses.py <COURSES.DAT>

Sort des statistiques de level design (densités, rythme, courbes). Ne sort pas
les tracés eux-mêmes : le but est de calibrer nos propres circuits.

Format (vérifié dans le code 68000 de BUGGYBOY.TOS, routines $0580 et $1706) :
- Le fichier est chargé à BASE ; le code lit les circuits via BASE+$1900+$5CE0
  + n*$2000, en reculant de 8 octets par rangée (masque $1FF8, donc 1024 rangées).
- Rangée de 8 octets :
    +0 word  masque des colonnes occupées (bits 14..0, 15 colonnes en travers)
    +2 byte  bits 0-2 : courbure (valeur - 3, de -3 à +4) ; bits 3-7 : longueur / pas
    +3..     un identifiant d'objet par bit du masque, de la colonne 14 vers la 0
    +6 word  si bit 15 : mot d'événement (codes $F0xx, $F012… traités à part)
- Les ids $0D, $10, $13 et $16 sont des objets de 3 colonnes (id, id+1, id+2).
"""
import collections
import statistics
import sys

NAMES = ["OFFROAD", "NORTH", "EAST", "WEST", "SOUTH"]
BASE = 0x1900 + 0x5CE0

# Classement déduit des positions (colonnes) et des fréquences. Hypothèses à
# confirmer visuellement dans un émulateur.
CATEGORIES = {
    "drapeaux (5 couleurs ?)": {0x01, 0x02, 0x03, 0x04, 0x05},
    "obstacles larges (3 colonnes)": {0x0D, 0x10, 0x13, 0x16},
    "banderole départ / checkpoint": {0x1A},
    "portes (paire de poteaux)": {0x2E},
    "bornes de bord de route": {0x28},
    "obstacles sur la piste": {0x00, 0x20, 0x22, 0x2B, 0x2C, 0x2D, 0x1D, 0x3C},
    "décor de bord (thème du circuit)": {0x26, 0x31, 0x32, 0x33, 0x34, 0x36, 0x3A, 0x3B, 0x3D},
}


def rows(data, n):
    end = BASE + n * 0x2000
    out = []
    for k in range(1024):
        o = end - k * 8
        if o < 0x5800:
            break
        r = data[o:o + 8]
        mask = (r[0] << 8) | r[1]
        cols = [i for i in range(14, -1, -1) if mask >> i & 1]
        objs = list(zip(cols, r[3:3 + min(len(cols), 3)]))
        out.append({"curve": (r[2] & 7) - 3, "step": r[2] & 0xF8, "objs": objs, "empty": not any(r)})
    return [x for x in out if not x["empty"]]


def gaps(idx):
    return [b - a for a, b in zip(idx, idx[1:])]


def main(path):
    data = open(path, "rb").read()
    for n, name in enumerate(NAMES):
        rs = rows(data, n)
        print(f"\n## {name} : {len(rs)} rangées")
        per_row = [len(r["objs"]) for r in rs]
        print(f"  objets / rangée : moyenne {statistics.mean(per_row):.2f}")
        for cat, ids in CATEGORIES.items():
            hits = [i for i, r in enumerate(rs) if any(o in ids for _, o in r["objs"])]
            g = gaps(hits)
            med = statistics.median(g) if g else 0
            print(f"  {cat:34s} rangées={len(hits):4d}  écart médian={med}")
        legs = [i for i, r in enumerate(rs) if any(o == 0x1A for _, o in r["objs"])]
        print(f"  banderoles aux rangées : {legs}")
        curves = [r["curve"] for r in rs]
        straight = sum(1 for c in curves if c == 0) / len(curves)
        runs, cur, last = [], 0, None
        for c in curves:
            s = (c > 0) - (c < 0)
            if s == last:
                cur += 1
            else:
                if last is not None:
                    runs.append(cur)
                cur, last = 1, s
        runs.append(cur)
        print(f"  courbure : {straight:.0%} de lignes droites, |courbe| moyenne "
              f"{statistics.mean(abs(c) for c in curves):.2f}, segment médian {statistics.median(runs)} rangées")


if __name__ == "__main__":
    main(sys.argv[1])
