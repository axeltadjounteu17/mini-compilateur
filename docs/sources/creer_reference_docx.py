#!/usr/bin/env python3
"""
creer_reference_docx.py - Cree docs/sources/reference.docx, le modele de styles
utilise par pandoc pour produire les rapports Word (.docx).

A lancer une seule fois (le resultat est conserve dans le depot) :
    python3 docs/sources/creer_reference_docx.py
Prerequis : pandoc et le module python-docx (pip install python-docx).
"""
import os
import subprocess

from docx import Document
from docx.enum.style import WD_STYLE_TYPE
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Pt, RGBColor, Cm

ICI = os.path.dirname(os.path.abspath(__file__))
SORTIE = os.path.join(ICI, "reference.docx")
BLEU = RGBColor(0x1F, 0x4E, 0x79)


def police(style, nom, taille=None, couleur=None, gras=None):
    style.font.name = nom
    rpr = style.element.get_or_add_rPr()
    fonts = rpr.find(qn("w:rFonts"))
    if fonts is None:
        fonts = OxmlElement("w:rFonts")
        rpr.append(fonts)
    for attribut in ("w:ascii", "w:hAnsi", "w:cs", "w:eastAsia"):
        fonts.set(qn(attribut), nom)
    for attribut in ("w:asciiTheme", "w:hAnsiTheme", "w:cstheme", "w:eastAsiaTheme"):
        if fonts.get(qn(attribut)) is not None:
            del fonts.attrib[qn(attribut)]
    if taille:
        style.font.size = Pt(taille)
    if couleur is not None:
        style.font.color.rgb = couleur
    if gras is not None:
        style.font.bold = gras


def bordures_tableau(style):
    """Bordures fines sur toutes les cellules du style de tableau."""
    tblpr = style.element.find(qn("w:tblPr"))
    if tblpr is None:
        tblpr = OxmlElement("w:tblPr")
        style.element.append(tblpr)
    ancien = tblpr.find(qn("w:tblBorders"))
    if ancien is not None:
        tblpr.remove(ancien)
    bordures = OxmlElement("w:tblBorders")
    for cote in ("top", "left", "bottom", "right", "insideH", "insideV"):
        b = OxmlElement("w:" + cote)
        b.set(qn("w:val"), "single")
        b.set(qn("w:sz"), "4")
        b.set(qn("w:space"), "0")
        b.set(qn("w:color"), "A6A6A6")
        bordures.append(b)
    tblpr.append(bordures)


def main():
    subprocess.run(["pandoc", "-o", SORTIE, "--print-default-data-file", "reference.docx"],
                   check=True)
    doc = Document(SORTIE)
    styles = doc.styles

    for nom in ("Normal", "Body Text", "First Paragraph", "Compact"):
        if nom in [s.name for s in styles]:
            police(styles[nom], "Calibri", 11)
    for nom, taille in (("Title", 22), ("Subtitle", 14), ("Heading 1", 16),
                        ("Heading 2", 13), ("Heading 3", 11.5)):
        if nom in [s.name for s in styles]:
            police(styles[nom], "Calibri", taille, BLEU, True)
    for nom in ("Author", "Date"):
        if nom in [s.name for s in styles]:
            police(styles[nom], "Calibri", 11)
    for s in styles:
        if s.name in ("Source Code", "Verbatim Char"):
            police(s, "Consolas", 9)
        if s.type == WD_STYLE_TYPE.TABLE and s.name == "Table":
            bordures_tableau(s)

    for section in doc.sections:
        section.left_margin = section.right_margin = Cm(2)
        section.top_margin = section.bottom_margin = Cm(2)
    doc.save(SORTIE)
    print("cree : " + SORTIE)


if __name__ == "__main__":
    main()
