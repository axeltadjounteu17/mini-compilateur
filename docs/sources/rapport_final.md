---
title: "Mini-compilateur INF325 – Projet 1"
subtitle: "Rapport final : déclarations et expressions arithmétiques"
author: "UE INF325 Langages formels et compilation – enseignant : Kevin Fonkoua – groupe du Projet 1"
date: "Version du 14 décembre 2026 – tag Git v1.0-final"
---

# Introduction

Le Projet 1 vérifie des algorithmes de calcul écrits en pseudo-code, comme le calcul d'une moyenne. Le programme `compilateur` lit un fichier `.algo` sur l'entrée standard et effectue trois analyses dans l'ordre :

- **analyse lexicale** (Flex) : découpe du texte en tokens, signalement des caractères interdits ;
- **analyse syntaxique** (GNU Bison) : contrôle de la structure `Algorithme / Variables / Debut / Fin` et des expressions ;
- **analyse sémantique** (C) : table des symboles, déclarations multiples, variables non déclarées, types.

Il affiche un rapport par phase, puis `ALGORITHME VALIDE` ou `ALGORITHME INVALIDE`, et se termine avec un code de sortie qui indique le résultat. Il ne génère pas de code et n'exécute pas l'algorithme, comme le permet le sujet.

![Architecture du mini-compilateur.](figures/architecture){width=95%}

Les quatre fichiers de `src/` sont ceux qu'impose le sujet. `lexer.l` produit les tokens. `parser.y` contient la grammaire, les actions sémantiques et `main()`. `symbol_table.c` gère la table des symboles, le typage et la mémorisation des diagnostics. Les messages sont mémorisés pendant l'analyse, puis affichés phase par phase à la fin : le lexer et le parser avancent ensemble, et l'ordre des phases doit rester lisible.

Mode d'emploi, depuis la racine du dépôt (Linux ou WSL2, avec `flex`, `bison`, `gcc` et `make`) :

```
make                                                   compile ./compilateur
./compilateur < tests/valides/valide_01_moyenne.algo   verifie un algorithme
./compilateur --tokens < fichier.algo                  affiche les tokens (semaine 1)
make test                                              lance tous les tests
make demo                                              rejoue les demonstrations S1 a S3
```

# Spécification du langage

## Lexique

L'alphabet comprend les lettres ASCII, les chiffres, `_`, les symboles `+ - * / ( ) : , ;`, `<` (dans `<-`), `.` (dans un réel) et `"` (chaînes). Les blancs sont ignorés ; un commentaire va de `//` à la fin de la ligne. Les 8 mots-clés sont réservés et sensibles à la casse ; `Debut`, `Reel` et `Ecrire` acceptent aussi leur forme accentuée.

| Token(s) | Expression régulière Flex | Exemple |
|:----------------------------------|:--------------------------------------|:------------|
| ALGORITHME, VARIABLES, DEBUT, FIN, LIRE, ECRIRE | `"Algorithme"`, `"Variables"`, `"Debut"`, `"Fin"`, `"Lire"`, `"Ecrire"` | `Fin` |
| TYPE_ENTIER, TYPE_REEL | `"Entier"`, `"Reel"` | `Reel` |
| IDENTIFIANT | `[a-zA-Z][a-zA-Z0-9_]*` (sauf mots-clés) | `note1` |
| ENTIER, REEL | `[0-9]+` et `[0-9]+"."[0-9]+` | `12`, `3.5` |
| CHAINE | `\"[^\"\r\n]*\"` | `"Total : "` |
| AFFECTATION, PLUS, MOINS, FOIS, DIV | `"<-"`, `"+"`, `"-"`, `"*"`, `"/"` | `<-` |
| PAREN_OUVRANTE, PAREN_FERMANTE, DEUX_POINTS, VIRGULE, POINT_VIRGULE | `"("`, `")"`, `":"`, `","`, `";"` | `;` |

Flex choisit la plus longue correspondance, puis la première règle écrite : `Entier2` est un identifiant, `Debut` un mot-clé, `<-` une affectation. Les constantes n'ont pas de signe : `-3` donne MOINS puis ENTIER. Un lexème interdit est signalé avec sa ligne puis ignoré, ce qui permet de lister toutes les erreurs lexicales : caractère hors alphabet (`@`, `←`), réel incomplet (`3.`, `.5`), identifiant commençant par un chiffre (`2x`) ou accentué (`année`), chaîne non fermée, fichier enregistré en ANSI au lieu d'UTF-8. Les fichiers écrits sous Windows sont acceptés : retour chariot des fins de ligne CRLF, marque BOM et espace insécable sont ignorés.

## Automates finis

![Automates des tokens de plusieurs caractères.](figures/automates){width=80%}

A2 reconnaît les deux sortes de constantes avec un seul automate ; un lexème qui s'arrête dans l'état non final $q_2$ (`3.`) est un réel mal formé. A5 montre pourquoi `//` ouvre un commentaire au lieu de produire deux divisions. Démonstration de la semaine 1 :

<!-- EXEC: echo 'x <- 12 @ 5;' | ./compilateur --tokens -->

## Choix laissés au groupe

Le sujet laisse plusieurs points ouverts. Les décisions complètes sont dans `docs/decisions.md` ; voici celles qui changent le verdict :

| Réf. | Décision |
|:--|:--------------------------------------------------------------------|
| D01 | Noms des tokens de la démonstration du sujet ; `POINT_VIRGULE` pour `;` (le sujet l'abrège en `PV`). |
| D04 | Mots-clés sensibles à la casse ; `Début`, `Réel` et `Écrire` acceptés. |
| D07 | Section `Variables` facultative, éventuellement vide ; corps `Debut ... Fin` éventuellement vide. |
| D09 | Conversions explicites `Entier(e)` et `Reel(e)` (à confirmer par l'enseignant). |
| D10 | `/` donne toujours un Reel, même entre deux Entier (à confirmer). |
| D15 | Toutes les erreurs lexicales et sémantiques sont listées ; la première erreur de syntaxe arrête l'analyse. |
| D18 | Division par la constante `0` ou `0.0` : erreur sémantique. |
| D19 | Une variable ne peut pas porter le nom de l'algorithme. |
| D23 | `Lire(a, b)` et `Ecrire("texte", expr)` acceptés ; les chaînes n'existent que dans `Ecrire`. |
| D24 | Fichiers Windows acceptés (CRLF, BOM, espace insécable) ; un fichier ANSI reçoit un message clair. |

# Syntaxe

## Grammaire

G = (N, T, P, S) avec S = `programme`, 17 non-terminaux, les 22 tokens comme terminaux et les 36 productions suivantes (`docs/grammaire.txt`) :

<!-- EXTRAIT: docs/grammaire.txt | 1  programme | 36   -->

La section `Variables` est facultative et peut être vide ; le corps peut être vide. `Lire` reçoit une liste de variables, `Ecrire` une liste d'expressions et de chaînes. Les règles 35 et 36 sont les conversions explicites `Entier(expr)` et `Reel(expr)` : le sujet exige une conversion explicite pour passer de Reel à Entier, sans en donner la syntaxe.

## Priorités, associativité et conflits

La grammaire est stratifiée : `facteur` (parenthèses, conversions, moins unaire, opérandes), puis `terme` (`*`, `/`), puis `expr` (`+`, `-`). La récursivité à gauche donne l'associativité à gauche : `2 + 3 * 4` se lit `2 + (3 * 4)` et `8 - 3 - 1` se lit `(8 - 3) - 1`. Bison ne signale **aucun conflit**.

À titre de comparaison, nous avons écrit la version ambiguë usuelle (`expr ::= expr PLUS expr | expr FOIS expr | ...`, dans `docs/conflits/`). Sans déclaration de priorité, Bison y trouve 20 conflits décalage/réduction ; avec `%left PLUS MOINS`, `%left FOIS DIV` et `%precedence UMOINS`, il les résout tous :

<!-- EXEC: make -s conflits | sed -n '1,4p' -->

Par exemple, après `expr PLUS expr` avec `*` en symbole suivant, Bison doit choisir entre réduire (calculer la somme d'abord) et décaler (calculer le produit d'abord). La priorité de `FOIS`, plus forte, impose le décalage. Le détail de cet état figure dans le rapport S2. Nous avons gardé la version stratifiée : les priorités sont visibles dans les règles, aucune résolution n'est cachée et les arbres correspondent exactement aux réductions de l'analyseur.

## Arbres syntaxiques

![Arbre de `moyenne <- (note1 + note2) / 2;` : la somme entre parenthèses forme un `facteur`, divisé au niveau `terme`.](figures/arbre_moyenne){width=40%}

![Arbre de `x <- 1 + 2 * 3;` : le produit forme un `terme` placé sous le `+`, il est donc regroupé en premier.](figures/arbre_priorite){width=46%}

![Arbre du programme complet `Algorithme Test / Variables / n : Entier; / Debut / Lire(n); / Fin`.](figures/arbre_programme){width=76%}

## Intégration Flex et Bison

Les `%token` de `parser.y` sont la seule définition des tokens : `bison -d` écrit `parser.tab.h`, que `lexer.l` inclut. Le `%union` transporte le nom d'un identifiant et la valeur d'une constante ; `%locations` fournit la ligne de chaque symbole. Avec `%define parse.error custom` et `%define parse.lac full`, la fonction `yyreport_syntax_error()` écrit le message en français avec la liste exacte des tokens attendus. L'analyse s'arrête à la première erreur de syntaxe, ce que le sujet accepte. Pour un point-virgule oublié, que Bison ne voit qu'au token suivant, le message cite la ligne de l'instruction incomplète.

# Analyse sémantique

## Table des symboles

Chaque variable déclarée est une entrée : **nom**, **nature** (`variable`, seule nature du Projet 1), **type** (`Entier` ou `Reel`), **portée** (`globale`, un seul niveau) et **ligne** de déclaration. La table est une liste chaînée dans l'ordre de déclaration, ce qui rend l'affichage déterministe. Le type d'une déclaration `a, b : Reel;` n'est connu qu'à la fin : `liste_id` accumule les noms dans une liste temporaire, insérés avec leur type lors de la réduction de `decl`. Résultat final exigé par le sujet, pour l'exemple CalculMoyenne :

<!-- EXEC: ./compilateur < tests/valides/valide_01_moyenne.algo -->

## Règles sémantiques

| Code | Règle | Exemple refusé | Message |
|:--|:-----------------------------|:---------------------|:------------------------------|
| S01 | Une variable n'est déclarée qu'une fois ; la première déclaration est conservée | `x : Entier;` puis `x : Reel;` | `variable x deja declaree (ligne 3).` |
| S02 | Toute variable utilisée (cible, `Lire`, expression) est déclarée | `x <- 5;` | `variable x non declaree.` |
| S03 | Une expression Reel ne s'affecte pas à une variable Entier | `n <- 2.5;` | `affectation incompatible : Reel vers Entier (variable n).` |
| S04 | Pas de division par la constante 0 ou 0.0 | `x <- 5 / 0;` | `division par zero.` |
| S05 | Une variable ne porte pas le nom de l'algorithme | `Calcul : Entier;` | `Calcul est deja le nom de l'algorithme.` |

## Typage des expressions

| Opération | Entier et Entier | Entier et Reel | Reel et Reel |
|:-------------------|:--------:|:--------:|:--------:|
| `+`, `-`, `*` | Entier | Reel | Reel |
| `/` | Reel | Reel | Reel |

`-e` et `(e)` gardent le type de `e` ; `Entier(e)` est Entier et `Reel(e)` est Reel. À l'affectation, Entier ← Entier, Reel ← Reel et Reel ← Entier (conversion implicite autorisée par le sujet) sont acceptés ; Entier ← Reel est refusé (S03). La division donne toujours un Reel : `n <- 4 / 2;` est refusé si `n` est Entier, et `Entier(4 / 2)` est la forme acceptée.

## Mise en œuvre et erreurs en cascade

Chaque `expr` porte une valeur `InfoExpr` : son type et un indicateur « constante nulle » pour S04. Une variable non déclarée est signalée à sa première utilisation seulement ; l'expression reçoit le type interne `T_ERREUR`, qui ne déclenche aucun autre message. Une action en milieu de règle vérifie la variable cible d'une affectation avant l'expression, pour que les messages suivent l'ordre du texte :

<!-- EXTRAIT: src/parser.y | affectation  : IDENTIFIANT <type> | free($1); -->

Toutes les erreurs sémantiques sont listées, chacune une seule fois :

<!-- EXEC: ./compilateur < tests/invalides/sem_07_erreurs_multiples.algo -->

Ligne 8, `n <- total * 2;` ne produit aucun message : `total` a déjà été signalé et l'expression a le type `T_ERREUR`.

# Diagnostics et codes de sortie

Le rapport est écrit sur la sortie standard, en ASCII sans accents comme les exemples du sujet. Les phases s'affichent dans l'ordre jusqu'à la première en échec. Chaque diagnostic tient sur une ligne `Ligne N : cause.`, et sa catégorie est la phase indiquée juste au-dessus. Le mode `--tokens` affiche les tokens un par un (démonstration de la semaine 1).

| Code | Signification | Erreurs signalées |
|:--:|:------------------------------|:------------------------------------|
| 0 | algorithme valide | aucune ; la table des symboles est affichée |
| 1 | erreur lexicale | toutes les erreurs lexicales du fichier |
| 2 | erreur syntaxique | la première, puis arrêt |
| 3 | erreur sémantique | toutes, une fois par cause |
| 4 | option inconnue ou erreur interne | message d'usage sur la sortie d'erreur |

<!-- EXEC: ./compilateur < tests/invalides/syn_02_point_virgule.algo -->

# Tests et validation

## Organisation

Les tests sont dans `tests/valides/` (code attendu 0), `tests/invalides/` (préfixes `lex_`, `syn_`, `sem_`, codes 1, 2 et 3) et `tests/tokens/` (mode `--tokens`). Chaque fichier `.algo` a un fichier `.attendu` qui contient la sortie complète attendue. `make test` lance `tests/run_tests.sh`, qui compare le code de sortie et la sortie de chaque test. Le tableau ci-dessous est produit par ce script, et chaque message est la sortie réelle du programme.

<!-- TESTS -->

<!-- BILAN_TESTS -->

Le sujet demande au moins 15 tests (5 valides, 3 lexicaux, 3 syntaxiques, 4 sémantiques). Les cas limites couverts : fichier vide, corps vide, section `Variables` vide, fins de ligne Windows, marque BOM, fichier ANSI, caractères copiés depuis Word, dernière ligne sans saut de ligne, mots-clés en minuscules utilisés comme identifiants, plusieurs erreurs dans un fichier, erreur lexicale placée après une erreur de syntaxe.

## Robustesse et environnements

Une imbrication excessive ne fait pas planter le programme :

<!-- EXEC: python3 -c "print('Algorithme P\nDebut\n  Ecrire(' + '(' * 20000 + '1' + ')' * 20000 + ');\nFin')" | ./compilateur -->

- **Mémoire** : `make memcheck` relance tous les tests avec un exécutable instrumenté par AddressSanitizer et UndefinedBehaviorSanitizer. Un test échouerait au moindre message de fuite, de débordement ou de comportement indéfini, car sa sortie ne serait plus identique au fichier `.attendu` :

<!-- EXEC: make -s memcheck | tail -n 1 -->

- **Entrées extrêmes** : expression de 200 000 termes, identifiant de 100 000 caractères, 4 000 octets aléatoires, octet nul : aucun plantage. Au-delà de 20 erreurs pour une phase, les suivantes sont comptées sans être affichées.
- **Machines propres** (vérification du 14 décembre 2026) : compilation sans avertissement (`gcc -Wall -Wextra`) et tous les tests réussis sur Ubuntu 22.04 (GCC 11.4), 24.04 (GCC 13.3) et 26.04 (GCC 15.2), avec Flex 2.6.4 et Bison 3.8.2. Les deux premières versions ont été testées dans des conteneurs vierges. La commande manuelle du sujet (`gcc ... -lfl`, depuis `src/`) fonctionne aussi.
- **Windows** : un clonage avec la conversion de fins de ligne de Git for Windows (`core.autocrlf=true`) a été simulé ; grâce au fichier `.gitattributes`, `make` et `make test` fonctionnent sans modification. L'environnement conseillé est WSL2 (guide : `docs/guide_windows.md`).

# Limites et améliorations possibles

- **Division par zéro** : seule la constante `0` (éventuellement entre parenthèses ou précédée de `-`) est détectée ; `a / (b - b)` ne l'est pas, puisque le vérificateur n'évalue pas les expressions.
- **Variables non initialisées** : non vérifiées ; le code étant séquentiel dans le Projet 1, un avertissement serait facile à ajouter.
- **Erreurs de syntaxe** : arrêt à la première. Le token `error` de Bison permettrait de reprendre après un `;` et de signaler plusieurs erreurs.
- **Chaînes** : seulement dans `Ecrire` ; le langage n'a pas de type chaîne.
- **Outils** : Bison 3.6 au minimum (messages personnalisés) ; la compilation native sous Windows (MSYS2, Cygwin) n'a pas été testée.
- **Extensions** possibles : arbre syntaxique abstrait, génération de code C, interprétation des algorithmes.

# Répartition du travail et conclusion

| Rôle | Contribution dans le dépôt |
|:------------------------------|:--------------------------------------------------------|
| Coordination | `README.md`, `docs/decisions.md`, tags ; tests valide_01, valide_08 |
| Intégration, Git, Makefile | `Makefile`, `.gitattributes`, `.gitignore`, `demo.sh`, guide Windows ; tests des fichiers Windows (valide_11 à 13, lex_09, lex_10) |
| Analyse lexicale : analyseur | `src/lexer.l` ; tests lex_01 à lex_06, valide_14 |
| Analyse lexicale : automates | automates, rapport S1 ; tests `--tokens` |
| Analyse syntaxique : analyseur | `src/parser.y` ; tests syn_01 à syn_06 |
| Analyse syntaxique : grammaire | `docs/grammaire.txt`, conflits, arbres, rapport S2 ; tests syn_07 à syn_12, valide_03 |
| Analyse sémantique : table | `src/symbol_table.h`, `src/symbol_table.c` ; tests sem_01, sem_02, sem_06 |
| Analyse sémantique : typage | tests de typage et de conversion : sem_03 à sem_05, sem_07, sem_08, valide_04, valide_06 |
| Tests et qualité | `tests/run_tests.sh` ; tests valide_05, valide_07, valide_10, lex_07, lex_08 |
| Documentation et soutenance | rapport final, génération des documents ; tests valide_02, valide_09 |

Chaque rôle a été livré sur sa propre branche Git : l'historique du dépôt indique l'auteur de chaque fichier.

Le vérificateur réalise les trois analyses exigées et respecte les exigences F01 à F08 du sujet. Il accepte l'exemple CalculMoyenne avec la table des symboles attendue (`note1`, `note2`, `moyenne`, de type Reel) et rejette les erreurs lexicales, syntaxiques et sémantiques en citant leur ligne et leur cause. Tous les tests réussissent sur des machines propres. Les choix laissés au groupe sont consignés dans `docs/decisions.md`, et tous les documents se régénèrent avec `make docs` à partir de sorties réelles du programme.
