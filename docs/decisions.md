# Règles du langage et décisions de conception

Le sujet laisse plusieurs choix au groupe (exigence F04 : « productions et priorités des opérateurs définies par le groupe »). Ce document fixe les règles que le vérificateur applique. Le critère de réception parle de règles **documentées** : en cas de doute sur un verdict, c'est ce document qui fait foi. Les rapports citent ces décisions par leur numéro.

Statuts : **adoptée** (appliquée par le vérificateur) ; **à confirmer** (question à poser à l'enseignant ; la règle s'applique en attendant sa réponse).

| N° | Question | Règle adoptée | Statut |
|---|---|---|---|
| D01 | Noms des tokens | Ceux de la démonstration du sujet (`IDENTIFIANT`, `AFFECTATION`, `ENTIER`, `PLUS`…). `POINT_VIRGULE` pour `;`, que le sujet abrège en `PV`. `TYPE_ENTIER` et `TYPE_REEL` pour les mots-clés de type, car `ENTIER` et `REEL` désignent les constantes. Liste complète dans le rapport S1. | adoptée |
| D02 | Affichage du mode `--tokens` | `Ligne N : TOKEN(lexeme)`, erreurs lexicales à leur place, puis un bilan (tokens, lignes, erreurs). | adoptée |
| D03 | Verdict | Dernière ligne : `ALGORITHME VALIDE` ou `ALGORITHME INVALIDE`. | adoptée |
| D04 | Mots-clés | 8 mots réservés, sensibles à la casse (`fin` est un identifiant). `Début`, `Réel` et `Écrire` sont acceptés comme `Debut`, `Reel` et `Ecrire`. | à confirmer |
| D05 | Commentaires | `//` jusqu'à la fin de la ligne ; les accents y sont permis. | adoptée |
| D06 | Mise en forme | Format libre : plusieurs instructions par ligne, blancs ignorés. | adoptée |
| D07 | Sections | `Variables` facultative et éventuellement vide ; corps `Debut … Fin` éventuellement vide ; déclarations avant `Debut` seulement. | adoptée |
| D08 | Identifiants | Une lettre ASCII, puis lettres, chiffres ou `_`. `2x`, `_x` et `année` sont interdits. | adoptée |
| D09 | Conversion explicite | `Entier(expr)` et `Reel(expr)`. Seule `Entier(expr)` permet d'affecter un Reel à un Entier. | à confirmer |
| D10 | Type de `Entier / Entier` | `Reel` : `/` est la division réelle. `n <- 7 / 2;` est refusé si `n` est Entier. | à confirmer |
| D11 | Moins unaire | Accepté (`x <- -a;`), plus prioritaire que `*` et `/`. Les constantes n'ont pas de signe : `-5` donne `MOINS` puis `ENTIER`. | adoptée |
| D12 | Constantes | `[0-9]+` et `[0-9]+.[0-9]+`, sans exposant. `3.` et `.5` sont des réels mal formés. | adoptée |
| D13 | Sortie | Tout le rapport sur la sortie standard, en ASCII sans accents comme les exemples du sujet ; seul le message d'usage va sur la sortie d'erreur. | adoptée |
| D14 | Codes de sortie | 0 valide, 1 lexical, 2 syntaxique, 3 sémantique, 4 utilisation ou erreur interne. | adoptée |
| D15 | Nombre d'erreurs | Lexique : toutes. Syntaxe : la première, puis arrêt (accepté par le sujet). Sémantique : toutes, une fois par cause. | adoptée |
| D16 | Ordre du rapport | Phases affichées dans l'ordre, jusqu'à la première en échec ; chaque message `Ligne N : cause.` sous l'en-tête de sa phase. | adoptée |
| D17 | Table des symboles | Affichée si l'algorithme est valide, dans l'ordre de déclaration : nom, nature, type, portée, ligne. | adoptée |
| D18 | Division par zéro | Division par la constante `0` ou `0.0` (même entre parenthèses ou précédée de `-`) : erreur sémantique. | adoptée |
| D19 | Nom de l'algorithme | Une variable ne peut pas porter le nom de l'algorithme. | adoptée |
| D20 | Variables non initialisées | Non vérifiées. | adoptée |
| D21 | Forme de la grammaire | Stratifiée (`expr` / `terme` / `facteur`), sans conflit, plutôt que des déclarations `%left`. | adoptée |
| D22 | Emplacement de `main()` | Dans `parser.y`, pour garder les 4 fichiers de `src/` du sujet et sa commande de compilation. | adoptée |
| D23 | `Lire` et `Ecrire` | `Lire(a, b)` lit une ou plusieurs variables ; `Ecrire("texte", expr)` affiche des expressions et des chaînes. Les chaînes n'existent que dans `Ecrire`. | à confirmer |
| D24 | Fichiers Windows | Fins de ligne CRLF, marque BOM et espace insécable ignorés ; un fichier enregistré en ANSI reçoit un message qui demande l'UTF-8. | adoptée |

## Historique

| Date | Modification |
|---|---|
| 2 décembre 2026 | Création : décisions D1 à D14 de la première version S1. |
| 13 et 14 décembre 2026 | Révision complète avec la version S1 à S3, nouvelle numérotation D01 à D24. Changements : `POINT_VIRGULE` et `DIV` remplacent `PV` et `DIVISE` ; `Lire` et `Ecrire` acceptent plusieurs arguments et `Ecrire` des chaînes ; une section `Variables` vide est acceptée ; les messages ont la forme `Ligne N : cause.` sous l'en-tête de leur phase, comme dans les exemples du sujet. Conservés de la première version : mots-clés accentués, conversions `Entier()` et `Reel()`, division réelle, codes de sortie, espace insécable et marque BOM ignorés, message pour les fichiers non UTF-8. |
