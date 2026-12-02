# Règles du langage et décisions de conception

Le cahier des charges laisse plusieurs choix au groupe (exigence F04 : « productions et priorités des opérateurs définies par le groupe »). Ce document fixe les règles que le vérificateur applique. Le critère de réception parle de règles **documentées** : en cas de doute sur un verdict, c'est ce document qui fait foi.

Statuts : **adoptée** (appliquée par le vérificateur), **à confirmer** (question posée à l'enseignant ; la règle s'applique en attendant sa réponse).

| N° | Question | Règle adoptée | Statut | Semaine |
|---|---|---|---|---|
| D1 | Noms des tokens | Ceux de la démonstration du Projet 1 : `IDENTIFIANT`, `AFFECTATION`, `ENTIER`, `PLUS`, `PV`. Les mots-clés de type s'appellent `TYPE_ENTIER` et `TYPE_REEL`, car `ENTIER` et `REEL` désignent les constantes. Liste complète dans le rapport S1. | à confirmer | S1 |
| D2 | Forme d'un identifiant | Une lettre ASCII, puis des lettres, des chiffres ou `_`. `2note` et `_x` sont des lexèmes interdits. | adoptée | S1 |
| D3 | Format d'un réel | Chiffres, point, chiffres : `12.5`. `12.` et `.5` sont des réels mal formés. La virgule n'est pas un séparateur décimal (elle sépare les noms déclarés). | adoptée | S1 |
| D4 | Commentaires | `//` jusqu'à la fin de la ligne, n'importe où dans le fichier. | adoptée | S1 |
| D5 | Casse et accents des mots-clés | Casse exacte du sujet (`fin` est un identifiant, pas le mot-clé `Fin`). Les variantes `Début`, `Réel` et `Écrire` sont acceptées. Les lettres accentuées sont interdites dans les identifiants. | à confirmer | S1 |
| D6 | Moins unaire | Accepté (`x <- -a;`), avec la priorité la plus forte. Le lexer ne reconnaît pas les nombres négatifs : `-5` donne `MOINS` puis `ENTIER`. | adoptée | S1, S2 |
| D7 | Type de `Entier / Entier` | `Reel` : `/` est la division réelle. `n <- 7 / 2;` est rejeté si `n` est `Entier`. | à confirmer | S3 |
| D8 | Conversion explicite | `Entier(expression)` et `Reel(expression)`. `n <- Entier(r);` est accepté. | à confirmer | S2, S3 |
| D9 | `Ecrire` avec du texte ou plusieurs arguments | Interdit : `Ecrire` reçoit une seule expression arithmétique. Une chaîne entre guillemets est signalée comme erreur lexicale. | à confirmer | S1, S2 |
| D10 | `Lire(a, b)` | Interdit : `Lire` reçoit une seule variable. | adoptée | S2 |
| D11 | Section `Variables`, corps vide | `Variables` est facultative ; si elle est présente, elle contient au moins une déclaration. Un corps `Debut … Fin` vide est accepté. | adoptée | S2 |
| D12 | Format des diagnostics | `Ligne N : erreur <catégorie> : <cause>.`, sans accents comme dans les exemples du sujet. En-têtes de phase (`Analyse lexicale : OK`/`ECHEC`), puis `ALGORITHME VALIDE` ou `ALGORITHME INVALIDE`. | adoptée | S1 à S3 |
| D13 | Codes de sortie | 0 : algorithme valide (ou, en semaine 1, lexicalement correct) ; 1 : erreur lexicale ; 2 : erreur syntaxique ; 3 : erreur sémantique ; 4 : mauvaise utilisation de la commande. | adoptée | S1 à S3 |
| D14 | Variable non déclarée utilisée plusieurs fois | Signalée une seule fois, à sa première utilisation (comme GCC). Une expression qui contient une erreur ne produit pas de seconde erreur de type. | adoptée | S3 |

## Historique

| Date | Modification |
|---|---|
| 2 décembre 2026 | Création : décisions D1 à D14 prises au lancement du projet. |
