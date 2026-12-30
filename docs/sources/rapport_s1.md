---
title: "Mini-compilateur INF325 – Projet 1"
subtitle: "Rapport de la semaine 1 : définition du langage et analyse lexicale"
author: "UE INF325 Langages formels et compilation – enseignant : Kevin Fonkoua – groupe du Projet 1"
date: "Version du 14 décembre 2026 – tag Git v0.1-lexique"
---

# Objet

Le Projet 1 vérifie des algorithmes de calcul écrits en pseudo-code : déclarations `Entier` et `Reel`, affectations, `Lire`, `Ecrire` et expressions arithmétiques. Ce rapport définit le lexique du langage et présente l'analyseur lexical `src/lexer.l`, écrit avec Flex. Exemple du sujet (`tests/valides/valide_01_moyenne.algo`) :

<!-- FICHIER: tests/valides/valide_01_moyenne.algo -->

# Alphabet, mots-clés et séparateurs

- **Lettres et chiffres** : `a` à `z`, `A` à `Z`, `0` à `9`, et le souligné `_`.
- **Symboles** : `+ - * / ( ) : , ;`, le `<` (seulement dans `<-`), le `.` (seulement dans un réel) et le guillemet `"` qui délimite une chaîne.
- **Séparateurs ignorés** : espace, tabulation, retour chariot, saut de ligne. Chaque saut de ligne incrémente le compteur de lignes, qui sert aux messages.
- **Commentaire** : de `//` jusqu'à la fin de la ligne. Les accents y sont permis, ainsi que dans les chaînes.
- **Mots-clés** (8, réservés, sensibles à la casse) : `Algorithme`, `Variables`, `Debut`, `Fin`, `Lire`, `Ecrire`, `Entier`, `Reel`. `Debut`, `Reel` et `Ecrire` s'écrivent aussi `Début`, `Réel` et `Écrire`.

Tout autre caractère, en dehors d'un commentaire ou d'une chaîne, est une erreur lexicale.

# Tokens et expressions régulières

| Token(s) | Expression régulière Flex | Exemple |
|:----------------------------------|:--------------------------------------|:------------|
| ALGORITHME, VARIABLES, DEBUT, FIN, LIRE, ECRIRE | `"Algorithme"`, `"Variables"`, `"Debut"`, `"Fin"`, `"Lire"`, `"Ecrire"` (et `Début`, `Écrire`) | `Debut` |
| TYPE_ENTIER, TYPE_REEL | `"Entier"`, `"Reel"` (et `Réel`) | `Reel` |
| IDENTIFIANT | `[a-zA-Z][a-zA-Z0-9_]*` (sauf les mots-clés) | `note1` |
| ENTIER | `[0-9]+` | `12` |
| REEL | `[0-9]+"."[0-9]+` | `3.5` |
| CHAINE | `\"[^\"\r\n]*\"` | `"Moyenne : "` |
| AFFECTATION | `"<-"` | `<-` |
| PLUS, MOINS, FOIS, DIV | `"+"`, `"-"`, `"*"`, `"/"` | `*` |
| PAREN_OUVRANTE, PAREN_FERMANTE | `"("`, `")"` | `(` |
| DEUX_POINTS, VIRGULE, POINT_VIRGULE | `":"`, `","`, `";"` | `;` |

Le langage compte 22 tokens. Les mots-clés de type s'appellent `TYPE_ENTIER` et `TYPE_REEL`, car le sujet réserve `ENTIER` aux constantes (`ENTIER(12)`). Le token `PV` de la démonstration du sujet correspond à notre `POINT_VIRGULE`.

# Règles de reconnaissance et erreurs lexicales

1. **Plus longue correspondance** : `Entier2` donne IDENTIFIANT, `<-` donne AFFECTATION (et non `<` puis `-`), `3.5` donne REEL.
2. **À longueur égale, la première règle l'emporte** : les mots-clés sont écrits avant IDENTIFIANT dans `lexer.l`, donc `Debut` donne DEBUT. La casse compte : `debut` est un identifiant.
3. **Pas de signe dans les constantes** : `-3` donne MOINS puis ENTIER ; le moins unaire relève de la grammaire.
4. **Reprise** : une erreur lexicale est mémorisée avec sa ligne, le lexème fautif est ignoré et l'analyse continue. Toutes les erreurs lexicales du fichier sont donc listées.
5. **Fichiers Windows ou copiés** : sont ignorés le retour chariot `\r` des fins de ligne CRLF, la marque BOM UTF-8 en début de fichier et l'espace insécable d'un texte copié depuis un PDF.

| Lexème interdit | Exemple | Message (précédé de `Ligne N : `) |
|:---------------------|:----------|:----------------------------------------------|
| Caractère hors alphabet | `@`, `#`, `←` | `caractere interdit '@'.` |
| Réel incomplet | `3.` ou `.5` | `reel mal forme '3.' : chiffre attendu apres le point.` |
| Identifiant commençant par un chiffre | `2x` | `identifiant invalide '2x' : un identifiant commence par une lettre.` |
| Identifiant accentué | `année` | `identifiant invalide 'année' : lettres accentuees interdites (...)` |
| Chaîne non fermée | `"Bonjour` | `chaine non fermee '"Bonjour' : guillemet fermant attendu (...)` |
| Fichier enregistré en ANSI | `é` sur un octet | `octet 0xE9 invalide : le fichier doit etre enregistre en UTF-8.` |
| Caractère de contrôle | octet 0x07 | `caractere de controle interdit (code 7).` |

# Automates finis

![Automates des tokens de plusieurs caractères (états doublement cerclés : états finaux).](figures/automates){width=88%}

A2 reconnaît les deux sortes de constantes avec un seul automate : $q_1$ accepte un ENTIER, $q_3$ un REEL. A5 explique pourquoi `//` ouvre un commentaire au lieu de donner deux divisions.

# Analyseur lexical `src/lexer.l`

Chaque règle Flex renvoie un code de token déclaré par Bison dans `parser.tab.h`, fichier partagé avec l'analyseur syntaxique. La fonction `tok()` renvoie ce code ; en mode `--tokens`, elle affiche aussi le token. La valeur du lexème passe par `yylval` (nom de l'identifiant, valeur de la constante) et sa ligne par `yylloc` (`%option yylineno`). Extrait :

<!-- EXTRAIT: src/lexer.l | {CHIFFRE}+"."{CHIFFRE}+ | \"[^\"\r\n]*\" -->

Compilation, depuis la racine du dépôt : `make`. La commande manuelle du sujet fonctionne aussi, depuis `src/` : `bison -d parser.y && flex lexer.l && gcc parser.tab.c lex.yy.c symbol_table.c -o compilateur -lfl`.

# Démonstration

Sorties réelles du programme (copiées automatiquement depuis le terminal) :

<!-- EXEC: echo 'x <- 12 + 5;' | ./compilateur --tokens -->

<!-- EXEC: echo 'x <- 12 @ 5;' | ./compilateur --tokens -->

Le caractère interdit `@` est signalé avec sa ligne, puis l'analyse continue. Le code de sortie 1 signale l'erreur lexicale.

# Tests de la semaine 1

Les 5 tests sont dans `tests/tokens/` : 3 valides (`ok_`) et 2 invalides (`lex_`). La commande `make test` les lance en mode `--tokens` et compare chaque sortie à la sortie attendue enregistrée dans le fichier `.attendu` voisin.

<!-- TESTS: ^tokens/ -->
