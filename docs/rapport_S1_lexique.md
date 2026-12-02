---
title: "Semaine 1 : définition du langage et analyse lexicale"
subtitle: "TPE INF 325 · Projet 1 : Déclarations et expressions arithmétiques · rendu v0.1-lexique"
author: "Groupe n° ___ : (noms des membres)"
date: "Rendu du 6 décembre 2026"
lang: fr-FR
---

# Objet

Ce document accompagne le rendu de la semaine 1 (tag `v0.1-lexique`). Il définit l'alphabet, les mots-clés et les tokens du langage, leurs expressions régulières et trois automates finis, puis présente l'analyseur lexical `src/lexer.l` et ses tests. Les règles choisies par le groupe sont décrites dans `docs/decisions.md` (décisions D1 à D14).

# Alphabet

L'alphabet Σ du langage contient les lettres non accentuées `A` à `Z` et `a` à `z`, les chiffres `0` à `9`, les symboles `<  -  +  *  /  ;  ,  :  (  )  .  _` et les blancs (espace, tabulation, fin de ligne). Tout autre caractère est interdit, sauf dans un commentaire `//`, qui est ignoré jusqu'à la fin de la ligne. Pour accepter les fichiers venant de Windows ou copiés d'un PDF, le `\r` des fins de ligne Windows, le BOM UTF-8 et l'espace insécable sont traités comme des blancs. Les mots-clés `Début`, `Réel` et `Écrire` sont acceptés (décision D5).

# Tokens et expressions régulières

Le langage compte 21 tokens. Un mot-clé est reconnu par son texte exact ; la casse compte (`fin` est un identifiant).

| Token | Lexèmes ou expression régulière | Token | Lexèmes ou expression régulière |
|------------|---------------------|------------------------|-----------------------|
| ALGORITHME | `Algorithme` | IDENTIFIANT | `[A-Za-z][A-Za-z0-9_]*` |
| VARIABLES | `Variables` | ENTIER | `[0-9]+` |
| DEBUT | `Debut`, `Début` | REEL | `[0-9]+\.[0-9]+` |
| FIN | `Fin` | AFFECTATION | `<-` |
| TYPE_ENTIER | `Entier` | PLUS, MOINS | `+`, `-` |
| TYPE_REEL | `Reel`, `Réel` | FOIS, DIVISE | `*`, `/` |
| LIRE | `Lire` | PV, VIRGULE, DEUX_POINTS | `;`, `,`, `:` |
| ECRIRE | `Ecrire`, `Écrire` | PAREN_OUVRANTE, PAREN_FERMANTE | `(`, `)` |
| *ignorés* : blancs | `[ \t\r\n]+` | *ignoré* : commentaire | `"//".*` |

Le mot-clé `Entier` donne le token `TYPE_ENTIER`, car `ENTIER` désigne déjà les constantes entières (décision D1, conforme à la démonstration du sujet).

# Lever les ambiguïtés

Flex applique deux règles quand plusieurs expressions régulières reconnaissent le début de l'entrée : il garde **le plus long préfixe**, puis, à longueur égale, **la règle écrite en premier**. C'est pourquoi les mots-clés sont écrits avant la règle des identifiants dans `lexer.l`.

- `Fin` vérifie les motifs de `FIN` et de `IDENTIFIANT` avec la même longueur : la règle `FIN`, écrite avant, l'emporte.
- `Finale` est plus long que `Fin` : c'est un `IDENTIFIANT`.
- `12.5` donne un seul `REEL`, et non `ENTIER` suivi de `.5`.
- `<-` donne `AFFECTATION` ; `<` seul est un caractère interdit. `//` ouvre un commentaire ; `/` seul est `DIVISE`.
- `a-1` donne `IDENTIFIANT MOINS ENTIER` : le lexer ne reconnaît pas les nombres négatifs (décision D6), sinon `a-1` serait découpé en `a` et `-1`.

# Automates finis

Flex réunit toutes les expressions régulières en un ε-AFN (construction de Thompson), puis le déterminise par la méthode des sous-ensembles : pour notre `lexer.l`, `flex -v` annonce 258 états AFN et 109 états AFD. Flex ne minimise pas cet AFD ; il compresse seulement ses tables de transitions. Chaque automate ci-dessous est l'AFD obtenu pour un groupe de règles ; les autres règles sont omises pour la lisibilité. Notations : `L` lettre, `C` chiffre ; une transition absente mène à un état puits (rejet) ; chaque état final porte le token qu'il reconnaît.

::: {.figure-gauche}
![A1 : identifiants et mot-clé `Fin` (règles FIN et IDENTIFIANT).](figures/automate_identifiants.svg)
:::

Depuis q0, « autre » désigne une lettre autre que `F` ; depuis q1 (resp. q2), une lettre, un chiffre ou `_` autre que `i` (resp. `n`).

L'état q3 reconnaît à la fois `FIN` et `IDENTIFIANT` : la priorité de la règle `FIN`, écrite en premier, tranche. Les états q1, q2 et q4 sont tous finaux pour `IDENTIFIANT` mais ne sont pas équivalents : depuis q1 le mot `in`, et depuis q2 la lettre `n`, mènent à `FIN`, alors que depuis q4 ils restent dans `IDENTIFIANT`.

Dans un analyseur lexical, la partition initiale de l'algorithme de Moore sépare les états finaux selon le token reconnu : q3 et q4 ne peuvent donc pas être fusionnés.

::: {.figure-gauche .large}
![A2 : constantes entières et réelles, avec deux lexèmes mal formés.](figures/automate_nombres.svg)
:::

::: {.tableau-droite}
| δ | C | . | L ou _ |
|----|----|----|----|
| q0 | q1 | | |
| q1 | q1 | q2 | q4 |
| q2 | q3 | | |
| q3 | q3 | | |
| q4 | q4 | | q4 |
:::

::: {.sous-flottants}
A2 = (Q, Σ, δ, q0, F) avec Q = {q0, q1, q2, q3, q4} et F = {q1, q2, q3, q4}. Les états q2 et q4 sont finaux pour des **règles d'erreur** : `12.` est signalé comme réel mal formé, `2note` comme identifiant invalide. Sur `12.5`, Flex ne s'arrête pas en q2 : il avance tant qu'une transition existe, puis garde le dernier état final atteint (q3, `REEL`).
:::

::: {.figure-gauche}
![A3 : affectation, moins, division et commentaire.](figures/automate_operateurs.svg)
:::

`<` seul (q1) est final pour une règle d'erreur, dont le message rappelle que l'affectation s'écrit `<-`. Sur `<-`, Flex poursuit jusqu'à q2 et rend `AFFECTATION` (plus long préfixe).

Après `/` (q4, `DIVISE`), un second `/` mène au commentaire (q5), qui absorbe tout jusqu'à la fin de la ligne.

Les symboles `+ * ; , : ( )` ont chacun leur propre état final, à une transition de q0 (non dessinés).

# Erreurs lexicales

Chaque erreur est signalée avec son numéro de ligne (`%option yylineno`), puis l'analyse continue : toutes les erreurs lexicales du fichier apparaissent en une seule exécution (exigence F02).

| Lexème interdit | Exemple | Message affiché |
|-----------------|----------|------------------------------------|
| Caractère hors de l'alphabet | `#`, `@`, `€` | `caractere interdit '#'` |
| `=` ou `<` seul | `x = 5;` | `caractere interdit '=' (l'affectation s'ecrit <-)` |
| Identifiant commençant par un chiffre ou `_` | `2note`, `_x` | `identifiant invalide '2note' (un identifiant commence par une lettre)` |
| Lettre accentuée dans un identifiant | `élève` | `identifiant invalide 'élève' (lettres accentuees interdites)` |
| Réel incomplet | `12.`, `.5` | `nombre reel mal forme '12.' (chiffre attendu apres le point)` |
| Chaîne entre guillemets (D9) | `"Bonjour"` | `chaine de caracteres non autorisee "Bonjour"` |
| Fichier qui n'est pas en UTF-8 | `é` en Windows-1252 | `octet 0xE9 invalide (le fichier doit etre enregistre en UTF-8)` |

# Compilation et démonstration

```text
sudo apt install flex bison gcc make      # une fois, sous Ubuntu ou WSL2
make                                      # bison -d, flex puis gcc (fichiers générés dans build/)
make test                                 # rejoue tous les tests
```

Compilation manuelle depuis `src/`, avec les commandes du sujet : `bison -d parser.y`, `flex lexer.l`, `gcc parser.tab.c lex.yy.c symbol_table.c -o compilateur`. En semaine 1, `parser.y` ne contient que la déclaration des tokens (Bison en tire `parser.tab.h`, inclus par `lexer.l`) et `main()` ; la grammaire arrive en semaine 2. Sorties réelles des deux démonstrations demandées :

```text
$ echo "x <- 12 + 5;" | ./compilateur --tokens    $ echo "x <- 12 # 5;" | ./compilateur --tokens
Ligne 1 : IDENTIFIANT(x)                          Ligne 1 : IDENTIFIANT(x)
Ligne 1 : AFFECTATION(<-)                         Ligne 1 : AFFECTATION(<-)
Ligne 1 : ENTIER(12)                              Ligne 1 : ENTIER(12)
Ligne 1 : PLUS(+)                                 Ligne 1 : erreur lexicale : caractere interdit '#'.
Ligne 1 : ENTIER(5)                               Ligne 1 : ENTIER(5)
Ligne 1 : PV(;)                                   Ligne 1 : PV(;)
Analyse lexicale    : OK (6 tokens)               Analyse lexicale    : ECHEC (1 erreur)
```

Sans option, `./compilateur < fichier.algo` affiche `Analyse lexicale : OK` (code de sortie 0), ou `ECHEC`, la liste des erreurs et `ALGORITHME INVALIDE` (code 1).

# Tests

Chaque test a une sortie attendue écrite à la main (fichier `.attendu`) ; `make test` la compare à la sortie obtenue et vérifie le code de sortie.

| Fichier | Contenu | Résultat attendu | Obtenu |
|------------------------|----------------------------------|--------------------------|----------|
| `v01_moyenne` | exemple `CalculMoyenne` du sujet | OK, code 0 | conforme |
| `v03_priorites` | les quatre opérateurs, parenthèses, moins unaire, réel `2.5` | OK, code 0 | conforme |
| `v05_mise_en_forme` | commentaires, tabulations, lignes vides, plusieurs instructions par ligne | OK, code 0 | conforme |
| `lex01_caractere_interdit` | `x <- 12 # 5;` à la ligne 5 | ECHEC, ligne 5, `#`, code 1 | conforme |
| `lex02_identifiant_invalide` | `2note` aux lignes 3 et 5 | ECHEC, deux erreurs, code 1 | conforme |
| `lex03_reel_mal_forme` | `x <- 12.;` à la ligne 5 | ECHEC, ligne 5, `12.`, code 1 | conforme |

Bilan : **6/6 tests conformes** (3 valides, 3 invalides). Des cas limites ont aussi été vérifiés à la main : fichier Windows (`\r\n` et BOM), espace insécable, mots-clés accentués, `Finale`, `fin`, fichier vide.

# Répartition du travail

| Membre | Contribution en semaine 1 |
|--------------------|--------------------------------------------------------|
| *(à compléter)* | Expressions régulières, automates, `lexer.l` |
| *(à compléter)* | Tests et sorties attendues, script `make test` |
| *(à compléter)* | `Makefile`, dépôt GitHub, tag `v0.1-lexique` |
| *(à compléter)* | Rédaction de ce document, relecture |
