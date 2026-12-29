# Lot 7 : Analyse sémantique (table des symboles) (branche `semantique-table`)

Pour : **@simflore20-ux**

Tu livres la table des symboles `src/symbol_table.h` et `src/symbol_table.c`, et 3 tests. Le fichier `simflore20-ux_semantique-table.zip` contient tes fichiers, rangés comme dans le dépôt : tu le décompresses à la racine du dépôt.

## Tes fichiers

| État | Fichier |
|---|---|
| modifié | `src/symbol_table.c` |
| modifié | `src/symbol_table.h` |
| nouveau | `tests/invalides/sem_01_non_declaree.algo` |
| nouveau | `tests/invalides/sem_01_non_declaree.attendu` |
| nouveau | `tests/invalides/sem_02_double_declaration.algo` |
| nouveau | `tests/invalides/sem_02_double_declaration.attendu` |
| nouveau | `tests/invalides/sem_06_nom_algorithme.algo` |
| nouveau | `tests/invalides/sem_06_nom_algorithme.attendu` |

## Étapes

Dans le terminal Ubuntu (WSL sous Windows, voir `docs/guide_windows.md` après la fusion) ou sous Linux.

**1. Une seule fois : installer et configurer.** L'adresse e-mail doit être celle de ton compte GitHub : c'est elle qui t'attribue tes commits.

```bash
sudo apt update && sudo apt install git unzip gh
git config --global user.name "Prénom Nom"
git config --global user.email "adresse-de-ton-compte@exemple.com"
gh auth login        # GitHub.com, HTTPS, puis connexion par le navigateur
```

**2. Récupérer le dépôt et créer ta branche à partir de `main`.**

```bash
cd ~
git clone https://github.com/axeltadjounteu17/mini-compilateur.git    # seulement la première fois
cd ~/mini-compilateur
git fetch origin
git switch -c semantique-table origin/main
```

**3. Copier tes fichiers.** Copie le zip dans ton dossier Linux, puis décompresse-le à la racine du dépôt. Remplace `TonNomWindows` par ton nom d'utilisateur Windows (sous Linux, indique simplement le chemin du zip).

```bash
cp /mnt/c/Users/TonNomWindows/Downloads/simflore20-ux_semantique-table.zip ~/
unzip -o ~/simflore20-ux_semantique-table.zip
```

**4. Vérifier.** La dernière commande doit afficher exactement **8** lignes, une par fichier du tableau (A = nouveau, M = modifié, D = supprimé). S'il y en a d'autres, le zip n'a pas été décompressé au bon endroit : recommence l'étape 2 dans un nouveau dossier.

```bash
git add -A
git status --short --no-renames
git status --short --no-renames | wc -l
```

**5. Enregistrer, envoyer et ouvrir la pull request.**

```bash
git commit -m "Sémantique : table des symboles, typage et diagnostics"
git push -u origin semantique-table
gh pr create --base main --head semantique-table --title "Sémantique : table des symboles, typage et diagnostics" --body "Lot du membre 7. Rang de fusion : 2."
```

Sans `gh`, ouvre le lien « Create a pull request » affiché par `git push`.

**6. Prévenir Axel**, qui fusionne. Ne fusionne pas toi-même : les 10 branches sont fusionnées dans un ordre précis (la tienne est la n° 2).

## Bon à savoir

- N'ajoute aucun autre fichier au dépôt : ni document personnel, ni présentation, ni liste de noms. Seuls les fichiers du zip sont publiés.
- Ta branche seule ne compile pas : `make` ne fonctionne qu'une fois les branches `integration`, `semantique-table`, `lexique-analyseur` et `syntaxe-analyseur` fusionnées. C'est normal.
- Quand tout est fusionné : `git switch main && git pull && make && make test`. Les 49 tests doivent réussir.
- Si `git push` refuse ton adresse e-mail (erreur GH007), utilise l'adresse « noreply » indiquée dans GitHub, Settings, Emails : `git config --global user.email ...`, puis `git commit --amend --reset-author --no-edit` et de nouveau `git push -u origin semantique-table`.
- Sous Windows sans WSL, les mêmes commandes fonctionnent dans Git Bash. Si `unzip` manque, décompresse le zip avec l'Explorateur (Extraire tout) dans le dossier du dépôt, en remplaçant les fichiers.
- N'ouvre pas les fichiers `.algo` ou `.attendu` avec le Bloc-notes pour les réenregistrer : leurs octets exacts sont vérifiés par les tests.

## À savoir expliquer en soutenance

La soutenance vaut 2 points de maîtrise individuelle. Lis tes fichiers et prépare ces points (les numéros renvoient aux questions du §15.3 du cahier des charges) :

- La structure de la table (liste chaînée dans l'ordre de déclaration) et ses champs : nom, nature, type, portée, ligne.
- Quand une variable entre dans la table (réduction de `decl`), et pourquoi `liste_id` accumule les noms (question 9).
- `type_arith`, `type_division` et `affectation_valide` : les tables de typage.
- `T_ERREUR` et le signalement unique d'une variable non déclarée (question 11).
- La mémorisation des diagnostics (`diag`) et leur affichage par phase.
