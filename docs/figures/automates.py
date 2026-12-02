#!/usr/bin/env python3
"""Dessine les trois automates du rapport de la semaine 1 (fichiers SVG).

Usage : python3 docs/figures/automates.py
Conventions du cours : flèche entrante = état initial, double cercle = état
final, transition absente = état puits (non dessiné).
"""
import math
from html import escape
from pathlib import Path

R = 19                                   # rayon d'un état
SANS = "DejaVu Sans, Arial, sans-serif"
MONO = "DejaVu Sans Mono, Consolas, monospace"
BLEU, ROUGE, NOIR = "#12406b", "#a12b2b", "#1d1d1d"
DOSSIER = Path(__file__).resolve().parent


class Automate:
    def __init__(self, largeur, hauteur):
        self.largeur, self.hauteur = largeur, hauteur
        self.etats = {}
        self.svg = []

    # ---------- éléments de base ----------
    def texte(self, x, y, contenu, taille=11, police=SANS, couleur=NOIR, ancre="middle", gras=False):
        poids = ' font-weight="bold"' if gras else ""
        self.svg.append(f'<text x="{x:.1f}" y="{y:.1f}" font-family="{police}" font-size="{taille}" '
                        f'fill="{couleur}" text-anchor="{ancre}"{poids}>{escape(contenu)}</text>')

    def fleche(self, pointe, direction):
        """Pointe de flèche triangulaire en 'pointe', orientée selon 'direction'."""
        dx, dy = direction
        n = math.hypot(dx, dy)
        dx, dy = dx / n, dy / n
        bx, by = pointe[0] - 9 * dx, pointe[1] - 9 * dy
        p1 = (bx - 4 * dy, by + 4 * dx)
        p2 = (bx + 4 * dy, by - 4 * dx)
        self.svg.append(f'<polygon points="{pointe[0]:.1f},{pointe[1]:.1f} {p1[0]:.1f},{p1[1]:.1f} '
                        f'{p2[0]:.1f},{p2[1]:.1f}" fill="{NOIR}"/>')

    def etiquette(self, px, py, nx, ny, contenu):
        """Place une étiquette de transition près du point (px, py), du côté de la normale (nx, ny)."""
        x, y = px + 8 * nx, py + 8 * ny
        ancre = "start" if nx > 0.35 else "end" if nx < -0.35 else "middle"
        y = y if ny < -0.35 else y + 11 if ny > 0.35 else y + 4
        self.texte(x, y, contenu, taille=12, police=MONO, ancre=ancre)

    # ---------- états ----------
    def etat(self, nom, x, y, final=False, initial=False):
        self.etats[nom] = (x, y)
        self.svg.append(f'<circle cx="{x}" cy="{y}" r="{R}" fill="white" stroke="{NOIR}" stroke-width="1.4"/>')
        if final:
            self.svg.append(f'<circle cx="{x}" cy="{y}" r="{R - 4}" fill="none" stroke="{NOIR}" stroke-width="1.1"/>')
        self.texte(x, y + 4.5, nom, taille=12.5)
        if initial:
            self.svg.append(f'<line x1="{x - R - 26}" y1="{y}" x2="{x - R - 9}" y2="{y}" stroke="{NOIR}" stroke-width="1.4"/>')
            self.fleche((x - R, y), (1, 0))

    def note(self, x, y, lignes, couleur=BLEU, ancre="middle"):
        """Texte libre (token reconnu par un état final), une ligne tous les 12 px."""
        for i, ligne in enumerate(lignes):
            self.texte(x, y + 12 * i, ligne, taille=10.5, couleur=couleur, ancre=ancre, gras=(i == 0))

    # ---------- transitions ----------
    def transition(self, a, b, contenu, cote=+1, t=0.5):
        """Transition rectiligne de a vers b ; cote = +1 ou -1 choisit le côté de l'étiquette,
        t sa position le long de la flèche (0 : départ, 1 : arrivée)."""
        (xa, ya), (xb, yb) = self.etats[a], self.etats[b]
        dx, dy = xb - xa, yb - ya
        n = math.hypot(dx, dy)
        dx, dy = dx / n, dy / n
        debut = (xa + R * dx, ya + R * dy)
        pointe = (xb - R * dx, yb - R * dy)
        fin = (pointe[0] - 8 * dx, pointe[1] - 8 * dy)
        self.svg.append(f'<line x1="{debut[0]:.1f}" y1="{debut[1]:.1f}" x2="{fin[0]:.1f}" y2="{fin[1]:.1f}" '
                        f'stroke="{NOIR}" stroke-width="1.3"/>')
        self.fleche(pointe, (dx, dy))
        nx, ny = (dy, -dx) if cote > 0 else (-dy, dx)
        self.etiquette(debut[0] + t * (pointe[0] - debut[0]), debut[1] + t * (pointe[1] - debut[1]), nx, ny, contenu)

    def boucle(self, nom, contenu, cote="haut"):
        """Transition d'un état vers lui-même, dessinée en haut, en bas ou à droite."""
        x, y = self.etats[nom]
        # repère local : u = direction de la boucle, v = perpendiculaire
        u = {"haut": (0, -1), "bas": (0, 1), "droite": (1, 0)}[cote]
        v = (-u[1], u[0])
        def point(a, b):                 # a le long de u, b le long de v (en rayons)
            return (x + R * (a * u[0] + b * v[0]), y + R * (a * u[1] + b * v[1]))
        p0, c1, c2, p3 = point(0.866, -0.5), point(2.6, -1.1), point(2.6, 1.1), point(0.866, 0.5)
        self.svg.append(f'<path d="M {p0[0]:.1f} {p0[1]:.1f} C {c1[0]:.1f} {c1[1]:.1f} {c2[0]:.1f} {c2[1]:.1f} '
                        f'{p3[0]:.1f} {p3[1]:.1f}" fill="none" stroke="{NOIR}" stroke-width="1.3"/>')
        self.fleche(p3, (p3[0] - c2[0], p3[1] - c2[1]))
        sommet = point(2.17, 0)
        self.etiquette(sommet[0], sommet[1], u[0], u[1], contenu)

    def enregistrer(self, fichier):
        contenu = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.largeur}" height="{self.hauteur}" '
                   f'viewBox="0 0 {self.largeur} {self.hauteur}">\n'
                   f'<rect width="100%" height="100%" fill="white"/>\n' + "\n".join(self.svg) + "\n</svg>\n")
        (DOSSIER / fichier).write_text(contenu, encoding="utf-8")
        print("écrit :", DOSSIER / fichier)


def automate_identifiants():
    """A1 : identifiants et mot-clé Fin (extrait de l'AFD construit par Flex)."""
    a = Automate(470, 280)
    a.etat("q0", 55, 82, initial=True)
    a.etat("q1", 175, 82, final=True)
    a.etat("q2", 295, 82, final=True)
    a.etat("q3", 415, 82, final=True)
    a.etat("q4", 235, 212, final=True)
    a.transition("q0", "q1", "F")
    a.transition("q1", "q2", "i")
    a.transition("q2", "q3", "n")
    a.transition("q0", "q4", "autre", cote=-1)
    a.transition("q1", "q4", "autre", cote=-1, t=0.3)
    a.transition("q2", "q4", "autre", cote=+1, t=0.3)
    a.transition("q3", "q4", "L, C, _", cote=+1)
    a.boucle("q4", "L, C, _", cote="bas")
    a.note(175, 52, ["IDENTIFIANT"])
    a.note(295, 52, ["IDENTIFIANT"])
    a.note(415, 40, ["FIN", "(prioritaire)"])
    a.note(262, 240, ["IDENTIFIANT"], ancre="start")
    a.enregistrer("automate_identifiants.svg")


def automate_nombres():
    """A2 : constantes entières et réelles, avec deux lexèmes mal formés."""
    a = Automate(510, 272)
    a.etat("q0", 55, 82, initial=True)
    a.etat("q1", 185, 82, final=True)
    a.etat("q2", 315, 82, final=True)
    a.etat("q3", 445, 82, final=True)
    a.etat("q4", 185, 192, final=True)
    a.transition("q0", "q1", "C")
    a.transition("q1", "q2", ".")
    a.transition("q2", "q3", "C")
    a.transition("q1", "q4", "L, _")
    a.boucle("q1", "C")
    a.boucle("q3", "C")
    a.boucle("q4", "L, C, _", cote="bas")
    a.note(176, 115, ["ENTIER"], ancre="end")
    a.note(315, 115, ["ERREUR :", "réel mal formé"], couleur=ROUGE)
    a.note(445, 115, ["REEL"])
    a.note(214, 188, ["ERREUR :", "identifiant invalide"], couleur=ROUGE, ancre="start")
    a.enregistrer("automate_nombres.svg")


def automate_operateurs():
    """A3 : affectation <-, moins, division et commentaire //."""
    a = Automate(480, 292)
    a.etat("q0", 55, 148, initial=True)
    a.etat("q1", 185, 62, final=True)
    a.etat("q2", 330, 62, final=True)
    a.etat("q3", 185, 148, final=True)
    a.etat("q4", 185, 234, final=True)
    a.etat("q5", 330, 234, final=True)
    a.transition("q0", "q1", "<")
    a.transition("q1", "q2", "-")
    a.transition("q0", "q3", "-")
    a.transition("q0", "q4", "/", cote=-1)
    a.transition("q4", "q5", "/")
    a.boucle("q5", "tout sauf \\n", cote="droite")
    a.note(185, 30, ["ERREUR : « < » seul"], couleur=ROUGE)
    a.note(330, 30, ["AFFECTATION"])
    a.note(212, 152, ["MOINS"], ancre="start")
    a.note(185, 270, ["DIVISE"])
    a.note(330, 270, ["commentaire", "(ignoré)"])
    a.enregistrer("automate_operateurs.svg")


if __name__ == "__main__":
    automate_identifiants()
    automate_nombres()
    automate_operateurs()
