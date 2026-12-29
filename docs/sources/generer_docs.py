#!/usr/bin/env python3
"""
generer_docs.py - Produit les rapports du mini-compilateur.

Toutes les sorties montrees dans les documents sont de vraies executions :
le script lance le compilateur et insere ce qu'il affiche. Apres une
modification du code, relancer ce script (ou : make docs) met les documents
a jour.

Etapes :
  1. compile le mini-compilateur (make) ;
  2. compile les figures TikZ (figures/*.tex) en PDF et en PNG dans docs/figures/ ;
  3. remplace les directives des sources Markdown (une directive par ligne) :
       <!-- EXEC: commande -->           commande lancee depuis la racine du projet,
                                         avec sa sortie et son code de sortie
       <!-- FICHIER: chemin -->          contenu d'un fichier, lignes numerotees
       <!-- BRUT: chemin -->             contenu d'un fichier, sans numeros
       <!-- EXTRAIT: chemin | debut | fin -->
                                         lignes d'un fichier, de la premiere ligne
                                         qui contient "debut" a la ligne suivante
                                         qui contient "fin" (texte exact)
       <!-- TESTS: motif -->             tableau des resultats de tests/run_tests.sh
                                         (motif : expression reguliere facultative
                                         sur le nom du test)
       <!-- BILAN_TESTS -->              lignes "Repartition" et "Bilan" des tests
  4. appelle pandoc : PDF (XeLaTeX) et DOCX pour les rapports, dans docs/.
     Si prive/presentation.md existe (dossier ignore par Git, jamais publie),
     produit aussi la presentation de soutenance en PDF (beamer) et PPTX dans prive/.

Prerequis (Ubuntu ou WSL) :
  sudo apt install pandoc texlive-xetex texlive-latex-extra texlive-pictures \
                   texlive-fonts-extra poppler-utils
Usage : python3 docs/sources/generer_docs.py [nom_du_document ...]
        (sans argument : tous les documents)
"""
import os
import re
import shutil
import subprocess
import sys
import tempfile

SOURCES = os.path.dirname(os.path.abspath(__file__))
DOCS = os.path.dirname(SOURCES)
RACINE = os.path.dirname(DOCS)
FIGURES_SRC = os.path.join(SOURCES, "figures")
FIGURES = os.path.join(DOCS, "figures")

PRIVE = os.path.join(RACINE, "prive")    # documents internes, ignores par Git

# (source Markdown, dossier de sortie, nom des fichiers produits, type, obligatoire)
DOCUMENTS = [
    (os.path.join(SOURCES, "rapport_s1.md"), DOCS, "rapport_s1", "rapport", True),
    (os.path.join(SOURCES, "rapport_s2.md"), DOCS, "rapport_s2", "rapport", True),
    (os.path.join(SOURCES, "rapport_final.md"), DOCS, "rapport", "rapport", True),
    (os.path.join(PRIVE, "presentation.md"), PRIVE, "presentation", "presentation", False),
]

OUTILS = ["pandoc", "xelatex", "pdftoppm", "make", "bash"]

LANGAGES = {".l": "lex", ".y": "yacc", ".c": "c", ".h": "c", ".sh": "bash",
            ".algo": "", ".txt": "", "Makefile": "makefile"}

ENV = dict(os.environ, LC_ALL="C.UTF-8", LANG="C.UTF-8")


def erreur(message):
    print("ERREUR : " + message, file=sys.stderr)
    sys.exit(1)


def lancer(commande, cwd=RACINE):
    """Execute une commande bash ; renvoie (sortie combinee, code de sortie)."""
    r = subprocess.run(["bash", "-c", commande], cwd=cwd, env=ENV,
                       stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    return r.stdout.decode("utf-8", errors="replace"), r.returncode


def bloc_code(texte, langage=""):
    """Bloc de code Markdown dont la cloture ne peut pas apparaitre dans le texte."""
    cloture = "```"
    while cloture in texte:
        cloture += "`"
    if not texte.endswith("\n"):
        texte += "\n"
    return cloture + langage + "\n" + texte + cloture + "\n"


def lire(chemin):
    with open(os.path.join(RACINE, chemin), encoding="utf-8") as f:
        return f.read()


def langage_de(chemin):
    nom = os.path.basename(chemin)
    if nom in LANGAGES:
        return LANGAGES[nom]
    return LANGAGES.get(os.path.splitext(nom)[1], "")


# ----------------------------------------------------------------- directives

def d_exec(argument):
    sortie, code = lancer(argument)
    return bloc_code("$ " + argument + "\n" + sortie + "[code de sortie : %d]" % code)


def d_fichier(argument):
    lignes = lire(argument).splitlines()
    largeur = len(str(len(lignes)))
    texte = "\n".join("%*d  %s" % (largeur, i + 1, l) for i, l in enumerate(lignes))
    return bloc_code(texte)


def d_brut(argument):
    return bloc_code(lire(argument))


def d_extrait(argument):
    morceaux = [m.strip() for m in argument.split("|")]
    if len(morceaux) != 3:
        erreur("EXTRAIT attend 'chemin | debut | fin' : " + argument)
    chemin, debut, fin = morceaux
    lignes = lire(chemin).splitlines()
    try:
        i = next(k for k, l in enumerate(lignes) if debut in l)
        j = next(k for k in range(i, len(lignes)) if fin in lignes[k])
    except StopIteration:
        erreur("EXTRAIT introuvable dans %s : %s ... %s" % (chemin, debut, fin))
    return bloc_code("\n".join(lignes[i:j + 1]), langage_de(chemin))


def resultats_tests():
    """Lignes du tableau de tests/run_tests.sh : (test, attendu, obtenu, resultat)."""
    sortie, _ = lancer("bash tests/run_tests.sh -q")
    lignes = []
    for l in sortie.splitlines():
        m = re.match(r"\|\s*((?:valides|invalides|tokens)/\S+)\s*\|\s*(\d+)\s*\|"
                     r"\s*(\d+)\s*\|\s*(\S+)\s*\|\s*(\S+)\s*\|", l)
        if m:
            lignes.append((m.group(1), m.group(2), m.group(3), m.group(5)))
    bilan = [l for l in sortie.splitlines() if l.startswith(("Repartition", "Bilan"))]
    return lignes, bilan


def premier_message(test):
    """Premier diagnostic (ou verdict) affiche par le compilateur pour un test."""
    option = "--tokens " if test.startswith("tokens/") else ""
    sortie, _ = lancer("./compilateur %s< tests/%s.algo" % (option, test))
    lignes = sortie.splitlines()
    diags = [l for l in lignes if l.startswith("Ligne ")]
    if option:
        bilan = [l for l in lignes if l.startswith("Bilan")]
        erreurs = [l for l in diags if "ERREUR LEXICALE" in l]
        texte = erreurs[0] if erreurs else (bilan[0] if bilan else "")
        if len(erreurs) > 1:
            texte += " (+%d)" % (len(erreurs) - 1)
        return texte
    if not diags:
        return lignes[-1] if lignes else ""
    texte = diags[0]
    if len(diags) > 1:
        texte += " (+%d)" % (len(diags) - 1)
    return texte


def d_tests(argument):
    lignes, _ = resultats_tests()
    if argument:
        lignes = [l for l in lignes if re.search(argument, l[0])]
    if not lignes:
        erreur("aucun test ne correspond au motif : " + argument)
    # Les tirets fixent la largeur relative des colonnes dans le PDF
    t = ["| Test | Code attendu | Code obtenu | Premier message obtenu | Résultat |",
         "|:------------------------------|:-----:|:-----:|:---------------------------------|:-----:|"]
    for test, attendu, obtenu, resultat in lignes:
        message = premier_message(test).replace("`", "'")
        t.append("| `%s` | %s | %s | `%s` | %s |" % (test, attendu, obtenu, message, resultat))
    return "\n".join(t) + "\n"


def d_bilan_tests(argument):
    _, bilan = resultats_tests()
    return bloc_code("\n".join(bilan))


DIRECTIVES = {"EXEC": d_exec, "FICHIER": d_fichier, "BRUT": d_brut,
              "EXTRAIT": d_extrait, "TESTS": d_tests, "BILAN_TESTS": d_bilan_tests}
MOTIF = re.compile(r"^\s*<!--\s*([A-Z_]+)\s*:?\s*(.*?)\s*-->\s*$")


def pretraiter(texte):
    resultat = []
    for ligne in texte.splitlines(keepends=True):
        m = MOTIF.match(ligne)
        if m and m.group(1) in DIRECTIVES:
            resultat.append(DIRECTIVES[m.group(1)](m.group(2)))
        else:
            resultat.append(ligne)
    return "".join(resultat)


# -------------------------------------------------------------------- figures

def compiler_figures():
    os.makedirs(FIGURES, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        for nom in sorted(os.listdir(FIGURES_SRC)):
            if not nom.endswith(".tex"):
                continue
            chemin = os.path.join(FIGURES_SRC, nom)
            with open(chemin, encoding="utf-8") as f:
                if "\\documentclass" not in f.read():
                    continue                       # fichier inclus (styles)
            base = nom[:-4]
            r = subprocess.run(["xelatex", "-interaction=nonstopmode", "-halt-on-error",
                                "-output-directory=" + tmp, nom],
                               cwd=FIGURES_SRC, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
            if r.returncode != 0:
                print(r.stdout.decode("utf-8", errors="replace")[-3000:])
                erreur("compilation de la figure " + nom)
            shutil.copy(os.path.join(tmp, base + ".pdf"), os.path.join(FIGURES, base + ".pdf"))
            subprocess.run(["pdftoppm", "-png", "-r", "200", "-singlefile",
                            os.path.join(FIGURES, base + ".pdf"), os.path.join(FIGURES, base)],
                           check=True)
            print("  figure  docs/figures/%s.pdf et .png" % base)


# --------------------------------------------------------------------- pandoc

def pandoc(entree, sortie, options):
    r = subprocess.run(["pandoc", entree, "-o", sortie, "--resource-path=" + DOCS] + options,
                       cwd=DOCS, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    message = r.stdout.decode("utf-8", errors="replace")
    if r.returncode != 0:
        print(message[-4000:])
        erreur("pandoc n'a pas pu produire " + sortie)
    for l in message.splitlines():
        if "WARNING" in l.upper() or "Missing character" in l:
            print("    pandoc : " + l)
    print("  document  " + os.path.relpath(sortie, RACINE))


def produire(source, dossier, nom, genre, tmp):
    with open(source, encoding="utf-8") as f:
        texte = pretraiter(f.read())
    md = os.path.join(tmp, nom + ".md")
    with open(md, "w", encoding="utf-8") as f:
        f.write(texte)
    commun = ["--from=markdown", "--syntax-highlighting=tango"] if pandoc_recent() else \
             ["--from=markdown", "--highlight-style=tango"]
    # La langue des PDF est reglee dans entete*.tex (babel ou polyglossia) ;
    # pour Word et PowerPoint, elle active la verification en francais.
    francais = ["--metadata=lang:fr-FR"]
    if genre == "rapport":
        pandoc(md, os.path.join(dossier, nom + ".pdf"), commun + [
            "--pdf-engine=xelatex", "--include-in-header=" + os.path.join(SOURCES, "entete.tex"),
            "--default-image-extension=pdf", "--number-sections"])
        pandoc(md, os.path.join(dossier, nom + ".docx"), commun + francais + [
            "--reference-doc=" + os.path.join(SOURCES, "reference.docx"),
            "--default-image-extension=png", "--number-sections"])
    else:
        pandoc(md, os.path.join(dossier, nom + ".pdf"), commun + [
            "--to=beamer", "--pdf-engine=xelatex", "--slide-level=2",
            "--include-in-header=" + os.path.join(SOURCES, "entete_beamer.tex"),
            "--default-image-extension=pdf"])
        pandoc(md, os.path.join(dossier, nom + ".pptx"), commun + francais + [
            "--slide-level=2", "--default-image-extension=png"])


_recent = None


def pandoc_recent():
    """pandoc >= 3.8 remplace --highlight-style par --syntax-highlighting."""
    global _recent
    if _recent is None:
        version = subprocess.run(["pandoc", "--version"], stdout=subprocess.PIPE).stdout.decode()
        m = re.search(r"pandoc\S* (\d+)\.(\d+)", version)
        _recent = bool(m) and (int(m.group(1)), int(m.group(2))) >= (3, 8)
    return _recent


def main():
    manquants = [o for o in OUTILS if shutil.which(o) is None]
    if manquants:
        erreur("outils manquants : %s\nInstallez-les (voir l'en-tete de ce script)."
               % ", ".join(manquants))
    demandes = sys.argv[1:]
    noms = [d[2] for d in DOCUMENTS]
    inconnus = [d for d in demandes if d not in noms]
    if inconnus:
        erreur("documents inconnus : %s (choix : %s)"
               % (", ".join(inconnus), ", ".join(noms)))

    print("Compilation du mini-compilateur")
    sortie, code = lancer("make -s compilateur")
    if code != 0:
        print(sortie)
        erreur("make a echoue")
    print("Figures")
    compiler_figures()
    print("Documents")
    with tempfile.TemporaryDirectory() as tmp:
        for source, dossier, nom, genre, obligatoire in DOCUMENTS:
            if demandes and nom not in demandes:
                continue
            if not os.path.isfile(source):
                if obligatoire:
                    erreur("source introuvable : " + source)
                print("  %s ignoree : %s absent" % (nom, os.path.relpath(source, RACINE)))
                continue
            produire(source, dossier, nom, genre, tmp)


if __name__ == "__main__":
    main()
