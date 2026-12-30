---
title: "Mini-compilateur INF325 – Projet 1"
subtitle: "Rapport de la semaine 2 : grammaire et analyse syntaxique"
author: "UE INF325 Langages formels et compilation – enseignant : Kevin Fonkoua – groupe du Projet 1"
date: "Version du 14 décembre 2026 – tag Git v0.2-syntaxe"
---

# Objet

Cette étape formalise la grammaire du Projet 1 et livre l'analyseur syntaxique `src/parser.y` (GNU Bison), intégré à l'analyseur lexical `src/lexer.l` (Flex) et compilé par le `Makefile`. L'analyseur accepte un algorithme bien formé et rejette le premier écart à la grammaire, avec sa ligne et la liste des symboles attendus.

# Grammaire G = (N, T, P, S)

- **S** = `programme`.
- **T** = les 22 tokens du rapport S1 : IDENTIFIANT, ENTIER, REEL, CHAINE, les 8 mots-clés (ALGORITHME, VARIABLES, DEBUT, FIN, LIRE, ECRIRE, TYPE_ENTIER, TYPE_REEL), AFFECTATION, PLUS, MOINS, FOIS, DIV, PAREN_OUVRANTE, PAREN_FERMANTE, DEUX_POINTS, VIRGULE, POINT_VIRGULE.
- **N** = { programme, entete, section_var, liste_decl, decl, liste_id, type, liste_instr, instr, affectation, lecture, ecriture, liste_sortie, sortie, expr, terme, facteur } (17 non-terminaux).
- **P** = les 36 productions ci-dessous, en BNF (copie de `docs/grammaire.txt`) :

<!-- EXTRAIT: docs/grammaire.txt | 1  programme | 36   -->

Choix de conception :

- `Variables` est facultative (règle 3) et peut être vide (règle 5) ; le corps `Debut ... Fin` peut être vide (règle 12). Les déclarations ne sont permises qu'avant `Debut`.
- `Lire` reçoit une liste de variables (règle 18) ; `Ecrire` reçoit une liste d'expressions et de chaînes (règles 19 à 23), par exemple `Ecrire("Moyenne : ", moyenne);`.
- Les règles 35 et 36 sont les conversions explicites `Entier(expr)` et `Reel(expr)`. Le sujet évoque la conversion explicite sans en donner la syntaxe.
- Toutes les listes sont récursives à gauche : la pile de Bison reste petite et les éléments sont traités dans l'ordre du texte.

# Priorités et associativité

| Niveau | Construction | Associativité | Règles |
|:-------|:--------------------------|:--------------|:------|
| 1 (le plus fort) | `( expr )`, `Entier( expr )`, `Reel( expr )` | sans objet | 31, 35, 36 |
| 2 | moins unaire `- facteur` | à droite | 30 |
| 3 | `*` et `/` | à gauche | 27, 28 |
| 4 (le plus faible) | `+` et `-` binaires | à gauche | 24, 25 |

La grammaire est **stratifiée** : un niveau de non-terminal par niveau de priorité. Un `terme` (produits et quotients) ne contient un `+` qu'entre parenthèses ; `2 + 3 * 4` se lit donc forcément `2 + (3 * 4)`. La récursivité à gauche de `expr ::= expr PLUS terme` donne l'associativité à gauche : `8 - 3 - 1` se lit `(8 - 3) - 1`.

# Conflits et leur résolution

Pour mesurer les conflits, nous avons aussi écrit la version ambiguë usuelle des expressions (`expr ::= expr PLUS expr | expr FOIS expr | ...`, fichier `docs/conflits/expr_ambigue.y`), puis la même avec des déclarations de priorité (`expr_priorites.y`). La commande `make conflits` passe les trois grammaires à Bison :

<!-- EXEC: make -s conflits -->

Dans l'état affiché, Bison vient de lire `expr PLUS expr`. Si le symbole suivant est `*`, il peut réduire (calculer d'abord la somme) ou décaler (calculer d'abord le produit) : c'est un conflit décalage/réduction, et la grammaire ambiguë en compte 20 de ce type. Par défaut, Bison choisit toujours de décaler, ce qui rendrait aussi `+` et `-` associatifs à droite : `8 - 3 - 1` vaudrait alors `8 - (3 - 1)`.

Les déclarations `%left PLUS MOINS`, `%left FOIS DIV` et `%precedence UMOINS` résolvent ces conflits. Une déclaration placée plus bas est plus prioritaire. Bison réduit donc sur `+` (associativité à gauche) et décale sur `*` (priorité plus forte), comme l'indiquent les lignes « Conflict ... resolved » ci-dessus.

**Choix retenu : la grammaire stratifiée de `src/parser.y`**, sans conflit. Les priorités y sont visibles dans les règles elles-mêmes, aucune résolution n'est cachée dans des déclarations, et les arbres dessinés ci-dessous correspondent exactement aux réductions de l'analyseur.

# Arbres syntaxiques

Les arbres suivent la grammaire G : les non-terminaux sont en italique, les tokens dans les cadres, avec leur lexème.

![Arbre de `moyenne <- (note1 + note2) / 2;` (démonstration du sujet). La somme entre parenthèses forme un `facteur`, divisé par `2` au niveau `terme`.](figures/arbre_moyenne){width=44%}

![Arbre de `x <- 1 + 2 * 3;`. Le produit `2 * 3` est un `terme` placé sous le `+` : il est regroupé en premier.](figures/arbre_priorite){width=48%}

![Arbre du programme complet `Algorithme Test / Variables / n : Entier; / Debut / Lire(n); / Fin`.](figures/arbre_programme){width=80%}

# Intégration de Flex et Bison

- **Tokens partagés.** Les `%token` de `parser.y` sont la seule définition des tokens. `bison -d` écrit `parser.tab.h`, que `lexer.l` inclut : les deux analyseurs utilisent les mêmes codes.
- **Valeurs et positions.** Le `%union` décrit les valeurs portées par les tokens : nom d'un IDENTIFIANT (`char *`), valeur d'un ENTIER (`long`) ou d'un REEL (`double`). Avec `%locations`, le lexer remplit `yylloc` et chaque action connaît la ligne de ses symboles (`@1.first_line`). Les types C du `%union` viennent de `symbol_table.h`, inclus par `%code requires`.
- **Messages d'erreur.** `%define parse.error custom` fait appeler notre fonction `yyreport_syntax_error()`, qui écrit le message en français avec la liste exacte des tokens attendus (`%define parse.lac full`). L'analyse s'arrête à la première erreur de syntaxe, ce que le sujet accepte.
- **Point-virgule oublié.** Bison ne détecte l'oubli qu'au token suivant, souvent sur la ligne d'après. Quand `;` fait partie des tokens attendus et que le token trouvé est sur une ligne plus loin, le message cite la ligne du dernier token correct, celle de l'instruction incomplète.
- **Chaîne de compilation.** Le `Makefile` place les fichiers générés dans `build/` :

<!-- EXTRAIT: Makefile | $(BUILD)/parser.tab.c: | $(CC) $(CFLAGS) $(CPPFLAGS) -->

# Démonstration

Programme accepté (exemple du sujet) :

<!-- EXEC: ./compilateur < tests/valides/valide_01_moyenne.algo -->

Programme rejeté pour une parenthèse manquante (ligne 6 du fichier `syn_01_parenthese_manquante.algo`) :

<!-- FICHIER: tests/invalides/syn_01_parenthese_manquante.algo -->

<!-- EXEC: ./compilateur < tests/invalides/syn_01_parenthese_manquante.algo -->

Point-virgule oublié à la fin de la ligne 6 de `syn_02_point_virgule.algo` (`x <- x + 1`) : l'erreur est détectée sur `Ecrire`, ligne 7, mais le message cite la ligne 6.

<!-- EXEC: ./compilateur < tests/invalides/syn_02_point_virgule.algo -->

# Tests de la semaine 2

Dix tests : cinq valides et cinq invalides pour une erreur de syntaxe. `make test` vérifie le code de sortie (0 si valide, 2 en cas d'erreur de syntaxe) et compare la sortie complète au fichier `.attendu`.

<!-- TESTS: ^(valides/valide_0[1-5]|invalides/syn_0[1-5]) -->
