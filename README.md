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

- **Identifiants** : doivent commencer par une lettre ASCII, suivie de lettres, chiffres ou `_` (ex. `2note` et `_x` interdits). Les lettres accentuées sont interdites dans les identifiants.
- **Nombres réels** : format `chiffres.chiffres` (ex. `12.5`). Les formes `12.` et `.5` sont invalides ; la virgule sert uniquement à séparer les noms de variables déclarées.
- **Commentaires** : commencent par `//` jusqu'à la fin de la ligne, n'importe où dans le fichier.
- **Mots-clés et casse** : la casse exacte est obligatoire (`fin` est un identifiant, pas le mot-clé `Fin`). Les variantes accentuées `Début`, `Réel` et `Écrire` sont acceptées.
- **Opérateurs et moins unaire** : le moins unaire `-` est accepté avec la priorité la plus forte (ex. `x <- -a;`). Les nombres négatifs littéraux sont lus comme l'opérateur `-` suivi d'un entier (`-5`).
- **Division et typage** : l'opérateur `/` effectue une division réelle et produit toujours un `Reel` (`n <- 7 / 2;` est invalide si `n` est `Entier`).
- **Conversions explicites** : `Entier(expression)` et `Reel(expression)` sont disponibles (ex. `n <- Entier(r);`).
- **Entrées / sorties** :
  - `Ecrire` accepte une seule expression arithmétique (pas de texte entre guillemets ni de multiples arguments).
  - `Lire` accepte une seule variable (`Lire(a, b)` est interdit).
- **Structure d'un algorithme** : la section `Variables` est facultative, mais si elle est présente elle doit contenir au moins une déclaration. Un corps `Debut ... Fin` vide est valide.
