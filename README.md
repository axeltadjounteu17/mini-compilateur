# Mini-compilateur INF325 · Projet 1 : déclarations et expressions arithmétiques

Vérificateur d'algorithmes écrits en pseudo-code, réalisé avec Flex, GNU Bison et C (UE INF325 Langages formels et compilation, Licence informatique). Il lit un fichier `.algo` sur l'entrée standard et réalise trois analyses : lexicale, syntaxique et sémantique. Il affiche ensuite `ALGORITHME VALIDE` ou `ALGORITHME INVALIDE`. Chaque erreur est signalée avec sa ligne, sa catégorie et sa cause, et le code de sortie indique le résultat.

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

## Démarrage rapide (Linux ou WSL2)

```bash
sudo apt update
sudo apt install flex bison gcc make git
git clone https://github.com/axeltadjounteu17/mini-compilateur.git
cd mini-compilateur
make                                                   # compile ./compilateur
./compilateur < tests/valides/valide_01_moyenne.algo   # verifie un algorithme
make test                                              # lance tous les tests
```

Sous Windows, installez d'abord WSL2 et Ubuntu : voir [`docs/guide_windows.md`](docs/guide_windows.md).

Compilation manuelle avec les commandes du sujet, depuis le dossier `src/` :

```bash
cd src
bison -d parser.y
flex lexer.l
gcc parser.tab.c lex.yy.c symbol_table.c -o compilateur -lfl
```

L'option `-lfl` est facultative : `lexer.l` utilise `%option noyywrap` et `main()` est dans `parser.y`.

## Utilisation

```text
./compilateur < fichier.algo            analyses lexicale, syntaxique et semantique, puis verdict
./compilateur --tokens < fichier.algo   affiche les tokens reconnus (demonstration de la semaine 1)
./compilateur --aide                    affiche l'aide
```

Algorithme valide (la table des symboles est affichée) :

```text
$ ./compilateur < tests/valides/valide_01_moyenne.algo
Analyse lexicale : OK
Analyse syntaxique : OK
Analyse semantique : OK
Table des symboles :
  Nom      Nature    Type    Portee   Ligne
  note1    variable  Reel    globale  3
  note2    variable  Reel    globale  3
  moyenne  variable  Reel    globale  3
ALGORITHME VALIDE
```

Algorithme invalide :

```text
$ ./compilateur < tests/invalides/sem_01_non_declaree.algo
Analyse lexicale : OK
Analyse syntaxique : OK
Analyse semantique : ECHEC
Ligne 6 : variable x non declaree.
ALGORITHME INVALIDE
```

| Code de sortie | Signification |
|---|---|
| 0 | algorithme valide |
| 1 | erreur lexicale (toutes sont listées) |
| 2 | erreur syntaxique (la première, puis arrêt) |
| 3 | erreur sémantique (toutes sont listées) |
| 4 | option inconnue ou erreur interne |

## Langage accepté

- **Structure** : `Algorithme Nom`, section `Variables` facultative, `Debut` … `Fin`.
- **Déclarations** : `a, b : Reel;` et `n : Entier;` (avant `Debut` seulement).
- **Instructions** : `x <- expr;`, `Lire(a, b);`, `Ecrire("texte : ", expr);`.
- **Expressions** : `+ - * /`, parenthèses, moins unaire, constantes `12` et `3.5`, conversions `Entier(e)` et `Reel(e)`. `*` et `/` sont prioritaires sur `+` et `-`, avec regroupement à gauche.
- **Types** : `+ - *` donnent un Entier entre deux Entier, sinon un Reel ; `/` donne toujours un Reel. Entier vers Reel est accepté à l'affectation ; Reel vers Entier exige `Entier(e)`.
- **Contrôles sémantiques** : double déclaration, variable non déclarée, affectation incompatible, division par la constante 0, variable portant le nom de l'algorithme.
- **Lexique** : 8 mots-clés sensibles à la casse (`Début`, `Réel` et `Écrire` acceptés), commentaires `//`. Les fichiers Windows sont acceptés : fins de ligne CRLF, marque BOM, espaces insécables.

Les choix laissés au groupe par le sujet sont décrits dans [`docs/decisions.md`](docs/decisions.md), la grammaire complète dans [`docs/grammaire.txt`](docs/grammaire.txt).

## Commandes make

| Commande | Effet |
|---|---|
| `make` | compile `./compilateur` (fichiers générés dans `build/`) |
| `make test` | lance tous les tests et affiche le bilan |
| `make demo` | rejoue les démonstrations des semaines 1 à 3 (`bash demo.sh --pause` pour avancer pas à pas) |
| `make conflits` | mesure les conflits de la grammaire ambiguë de comparaison (rapport S2) |
| `make memcheck` | relance les tests avec AddressSanitizer (fuites et erreurs mémoire) |
| `make docs` | régénère les rapports à partir de sorties réelles (voir plus bas) |
| `make clean` | supprime les fichiers générés |

## Tests

| Dossier et préfixe | Mode | Code attendu |
|---|---|---|
| `tests/valides/*.algo` | analyse complète | 0 |
| `tests/invalides/lex_*.algo` | analyse complète | 1 |
| `tests/invalides/syn_*.algo` | analyse complète | 2 |
| `tests/invalides/sem_*.algo` | analyse complète | 3 |
| `tests/tokens/ok_*.algo`, `lex_*.algo` | `--tokens` | 0, 1 |

Chaque `.algo` a un fichier `.attendu` qui contient la sortie complète attendue : `make test` vérifie le code de sortie et compare la sortie. Pour ajouter un test :

1. écrire le fichier `.algo` dans le bon dossier, avec le bon préfixe ;
2. lancer `bash tests/run_tests.sh --creer-attendus`, qui crée le `.attendu` manquant et l'affiche ;
3. relire ce `.attendu` : il doit contenir la sortie juste, pas seulement la sortie actuelle ;
4. ajouter les deux fichiers au dépôt.

## Organisation du dépôt

```text
mini-compilateur/
├── src/
│   ├── lexer.l            analyse lexicale (Flex) et mode --tokens
│   ├── parser.y           grammaire (Bison), actions semantiques, main()
│   ├── symbol_table.c     table des symboles, typage, diagnostics
│   └── symbol_table.h     declarations partagees
├── tests/
│   ├── valides/  invalides/  tokens/     fichiers .algo et .attendu
│   └── run_tests.sh       script lance par make test
├── docs/
│   ├── rapport_s1.pdf, rapport_s2.pdf, rapport.pdf    rapports (et .docx modifiables)
│   ├── grammaire.txt, decisions.md, guide_windows.md
│   ├── figures/           automates, arbres syntaxiques, architecture (PDF et PNG)
│   ├── conflits/          grammaire ambigue de comparaison et mesure des conflits
│   └── sources/           sources Markdown et TikZ, generateur des documents
├── demo.sh                demonstrations de la soutenance
├── Makefile
└── README.md
```

## Documents

Les rapports existent en PDF et en Word (`.docx`, modifiable). Toutes les sorties qu'ils montrent sont de vraies exécutions du programme, insérées par `docs/sources/generer_docs.py`. Après une modification du code ou d'une source Markdown, `make docs` les met à jour. Il faut alors installer :

```bash
sudo apt install pandoc texlive-xetex texlive-latex-extra texlive-pictures \
                 texlive-lang-french fonts-texgyre fonts-dejavu-core poppler-utils
```

La génération a été vérifiée avec pandoc 3.8 et TeX Live 2025. Pour une simple correction de texte, modifier directement le `.docx` suffit.

## Environnements vérifiés

Le 14 décembre 2026, `make` (sans avertissement) et `make test` (tous les tests réussis) ont été vérifiés dans ces environnements :

| Système | Flex | Bison | GCC | Make |
|---|---|---|---|---|
| Ubuntu 22.04 (conteneur vierge) | 2.6.4 | 3.8.2 | 11.4 | 4.3 |
| Ubuntu 24.04 (conteneur vierge) | 2.6.4 | 3.8.2 | 13.3 | 4.3 |
| Ubuntu 26.04 | 2.6.4 | 3.8.2 | 15.2 | 4.4.1 |

Bison 3.6 au minimum est nécessaire : Ubuntu 20.04, avec Bison 3.5, ne convient pas. Un clonage par Git for Windows (`core.autocrlf=true`) a aussi été simulé : grâce au fichier `.gitattributes`, le projet compile et passe les tests sans modification.

## Versions

| Tag | Contenu |
|---|---|
| `v0.1-lexique` | analyseur lexical, mode `--tokens`, tests de la semaine 1, rapport S1 |
| `v0.2-syntaxe` | grammaire, analyseur syntaxique, conflits, arbres, rapport S2 |
| `v1.0-final` | analyse sémantique, tous les tests, rapport final |

Une première version S1, publiée le 2 décembre 2026, a été entièrement révisée les 13 et 14 décembre 2026 ; les changements sont listés dans `docs/decisions.md`.

## Rôles

Le travail est réparti par rôle ; l'historique Git indique qui a livré chaque fichier.

| Rôle | Fichiers principaux |
|---|---|
| Coordination | `README.md`, `docs/decisions.md` |
| Intégration, Git, Makefile | `Makefile`, `.gitignore`, `.gitattributes`, `demo.sh`, `docs/guide_windows.md` |
| Analyse lexicale | `src/lexer.l` ; automates et rapport S1 |
| Analyse syntaxique | `src/parser.y` ; grammaire, conflits, arbres et rapport S2 |
| Analyse sémantique | `src/symbol_table.h`, `src/symbol_table.c` ; tests de typage |
| Tests et qualité | `tests/run_tests.sh` |
| Documentation | rapport final, génération des documents (`docs/sources/`) |
