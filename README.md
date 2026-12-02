# Mini-compilateur INF 325 · Projet 1 : déclarations et expressions arithmétiques

Vérificateur d'algorithmes écrits en pseudo-code, réalisé avec Flex, GNU Bison et C. Il lit un fichier `.algo` sur l'entrée standard, contrôle le lexique, la syntaxe et la sémantique, puis affiche un verdict : `ALGORITHME VALIDE` ou `ALGORITHME INVALIDE`. Chaque erreur est signalée avec son numéro de ligne, sa catégorie et sa cause.

Exemple d'algorithme accepté (sujet du Projet 1) :

```text
Algorithme CalculMoyenne
Variables
  note1, note2, moyenne : Reel;
Debut
  Lire(note1); Lire(note2);
  moyenne <- (note1 + note2) / 2;
  Ecrire(moyenne);
Fin
```

## État d'avancement

| Semaine | Contenu | Version | État |
|---|---|---|---|
| S1 | Langage, tokens, analyseur lexical (`src/lexer.l`) | `v0.1-lexique` | terminé |
| S2 | Grammaire et analyseur syntaxique (`src/parser.y`) | `v0.2-syntaxe` | à venir |
| S3 | Table des symboles, contrôles sémantiques, tests, rapport final | `v1.0-final` | à venir |

## Prérequis

Linux (Ubuntu 22.04 ou plus récent) ou Windows avec WSL2 et Ubuntu. Versions utilisées pour le développement : Flex 2.6.4, GNU Bison 3.8.2, GCC 15.2, GNU Make 4.4.

```bash
sudo apt update
sudo apt install flex bison gcc make git
```

## Compilation

```bash
make          # bison -d, puis flex, puis gcc ; les fichiers générés vont dans build/
make clean    # supprime build/ et l'exécutable
```

Compilation manuelle avec les commandes du sujet, depuis le dossier `src/` :

```bash
bison -d parser.y
flex lexer.l
gcc parser.tab.c lex.yy.c symbol_table.c -o compilateur
```

L'option `-lfl` du sujet est facultative : `lexer.l` utilise `%option noyywrap` et `main()` est fourni par `parser.y`.

## Utilisation

```bash
./compilateur < tests/valides/v01_moyenne.algo          # vérifie un algorithme
./compilateur --tokens < tests/valides/v01_moyenne.algo # affiche les tokens reconnus
echo "x <- 12 + 5;" | ./compilateur --tokens            # démonstration de la semaine 1
./compilateur --aide                                    # rappel de l'usage
```

Sortie de la démonstration de la semaine 1 :

```text
Ligne 1 : IDENTIFIANT(x)
Ligne 1 : AFFECTATION(<-)
Ligne 1 : ENTIER(12)
Ligne 1 : PLUS(+)
Ligne 1 : ENTIER(5)
Ligne 1 : PV(;)
Analyse lexicale    : OK (6 tokens)
```

Exemple d'erreur lexicale (`tests/invalides/lex01_caractere_interdit.algo`) :

```text
Analyse lexicale    : ECHEC
Ligne 5 : erreur lexicale : caractere interdit '#'.
ALGORITHME INVALIDE
```

En semaine 1, seule l'analyse lexicale est réalisée : un fichier sans erreur lexicale affiche `Analyse lexicale : OK`.

### Codes de sortie

| Code | Signification |
|---|---|
| 0 | algorithme valide (en semaine 1 : aucune erreur lexicale) |
| 1 | erreur lexicale |
| 2 | erreur syntaxique (semaine 2) |
| 3 | erreur sémantique (semaine 3) |
| 4 | mauvaise utilisation de la commande |

## Tests

```bash
make test
```

Le script `tests/lancer_tests.sh` exécute chaque fichier `.algo`, vérifie le code de sortie, puis compare la sortie complète au fichier `.attendu` du même nom, écrit à la main. Il affiche un bilan du type `6/6 tests conformes`.

| Dossier et préfixe | Code de sortie attendu |
|---|---|
| `tests/valides/*.algo` | 0 |
| `tests/invalides/lex*.algo` | 1 |
| `tests/invalides/syn*.algo` | 2 |
| `tests/invalides/sem*.algo` | 3 |

Pour ajouter un test : créer le fichier `.algo` dans le bon dossier avec le bon préfixe, écrire la sortie attendue dans le fichier `.attendu`, puis lancer `make test`.

## Organisation du dépôt

```text
mini-compilateur/
├── src/
│   ├── lexer.l          analyse lexicale (Flex) et mode --tokens
│   ├── parser.y         tokens, grammaire (S2) et main()
│   ├── symbol_table.c   diagnostics (S1), table des symboles (S3)
│   └── symbol_table.h   déclarations C partagées
├── tests/
│   ├── valides/         algorithmes corrects (.algo et .attendu)
│   ├── invalides/       algorithmes erronés (.algo et .attendu)
│   └── lancer_tests.sh  script lancé par make test
├── docs/
│   ├── decisions.md          règles du langage choisies par le groupe
│   ├── rapport_S1_lexique.md rapport de la semaine 1 (source)
│   ├── rapport_S1_lexique.pdf
│   ├── figures/              automates (SVG) et script qui les dessine
│   └── generer_pdf.sh        régénère figures et PDF (pandoc, weasyprint)
├── Makefile
└── README.md
```

## Règles du langage

Les choix laissés au groupe par le cahier des charges (noms des tokens, format des réels, commentaires, accents, division, conversions…) sont décrits dans [`docs/decisions.md`](docs/decisions.md). Le vérificateur applique exactement ces règles.

## Équipe

| Membre | Rôle |
|---|---|
| *(à compléter)* | Coordination et suivi |
| *(à compléter)* | Intégration, Git, Makefile |
| *(à compléter)* | Analyse lexicale |
| *(à compléter)* | Analyse lexicale |
| *(à compléter)* | Analyse syntaxique |
| *(à compléter)* | Analyse syntaxique |
| *(à compléter)* | Analyse sémantique |
| *(à compléter)* | Analyse sémantique |
| *(à compléter)* | Tests et qualité |
| *(à compléter)* | Documentation et soutenance |
