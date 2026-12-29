# Lot 5 : Analyse syntaxique (analyseur) (branche `syntaxe-analyseur`)

Pour : **SOULEYMANOU Mohamadou (@futurdaischi)**

Tu livres l'analyseur syntaxique `src/parser.y` et 6 tests. Le fichier `futurdaischi_syntaxe-analyseur.zip` contient tes fichiers, rangés comme dans le dépôt : tu le décompresses à la racine du dépôt.

## Tes fichiers

| État | Fichier |
|---|---|
| modifié | `src/parser.y` |
| nouveau | `tests/invalides/syn_01_parenthese_manquante.algo` |
| nouveau | `tests/invalides/syn_01_parenthese_manquante.attendu` |
| nouveau | `tests/invalides/syn_02_point_virgule.algo` |
| nouveau | `tests/invalides/syn_02_point_virgule.attendu` |
| nouveau | `tests/invalides/syn_03_fin_absente.algo` |
| nouveau | `tests/invalides/syn_03_fin_absente.attendu` |
| nouveau | `tests/invalides/syn_04_debut_absent.algo` |
| nouveau | `tests/invalides/syn_04_debut_absent.attendu` |
| nouveau | `tests/invalides/syn_05_motcle_variable.algo` |
| nouveau | `tests/invalides/syn_05_motcle_variable.attendu` |
| nouveau | `tests/invalides/syn_06_declaration_sans_type.algo` |
| nouveau | `tests/invalides/syn_06_declaration_sans_type.attendu` |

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
git switch -c syntaxe-analyseur origin/main
```

**3. Copier tes fichiers.** Copie le zip dans ton dossier Linux, puis décompresse-le à la racine du dépôt. Remplace `TonNomWindows` par ton nom d'utilisateur Windows (sous Linux, indique simplement le chemin du zip).

```bash
cp /mnt/c/Users/TonNomWindows/Downloads/futurdaischi_syntaxe-analyseur.zip ~/
unzip -o ~/futurdaischi_syntaxe-analyseur.zip
```

**4. Vérifier.** La dernière commande doit afficher exactement **13** lignes, une par fichier du tableau (A = nouveau, M = modifié, D = supprimé). S'il y en a d'autres, le zip n'a pas été décompressé au bon endroit : recommence l'étape 2 dans un nouveau dossier.

```bash
git add -A
git status --short --no-renames
git status --short --no-renames | wc -l
```

**5. Enregistrer, envoyer et ouvrir la pull request.**

```bash
git commit -m "Syntaxe : analyseur syntaxique (parser.y) et tests syntaxiques"
git push -u origin syntaxe-analyseur
gh pr create --base main --head syntaxe-analyseur --title "Syntaxe : analyseur syntaxique (parser.y) et tests syntaxiques" --body "Lot du membre 5. Rang de fusion : 4."
```

Sans `gh`, ouvre le lien « Create a pull request » affiché par `git push`.

**6. Prévenir Axel**, qui fusionne. Ne fusionne pas toi-même : les 10 branches sont fusionnées dans un ordre précis (la tienne est la n° 4).

## Bon à savoir

- N'ajoute aucun autre fichier au dépôt : ni document personnel, ni présentation, ni liste de noms. Seuls les fichiers du zip sont publiés.
- Ta branche seule ne compile pas : `make` ne fonctionne qu'une fois les branches `integration`, `semantique-table`, `lexique-analyseur` et `syntaxe-analyseur` fusionnées. C'est normal.
- Quand tout est fusionné : `git switch main && git pull && make && make test`. Les 49 tests doivent réussir.
- Si `git push` refuse ton adresse e-mail (erreur GH007), utilise l'adresse « noreply » indiquée dans GitHub, Settings, Emails : `git config --global user.email ...`, puis `git commit --amend --reset-author --no-edit` et de nouveau `git push -u origin syntaxe-analyseur`.
- Sous Windows sans WSL, les mêmes commandes fonctionnent dans Git Bash. Si `unzip` manque, décompresse le zip avec l'Explorateur (Extraire tout) dans le dossier du dépôt, en remplaçant les fichiers.
- N'ouvre pas les fichiers `.algo` ou `.attendu` avec le Bloc-notes pour les réenregistrer : leurs octets exacts sont vérifiés par les tests.

## À savoir expliquer en soutenance

La soutenance vaut 2 points de maîtrise individuelle. Lis tes fichiers et prépare ces points (les numéros renvoient aux questions du §15.3 du cahier des charges) :

- `%union`, `%token`, `%type` et `%destructor` : les valeurs qui circulent entre le lexer et le parser.
- L'action en milieu de règle de `affectation` et l'ordre des messages.
- `yyreport_syntax_error()` : la liste exacte des tokens attendus (`parse.lac`) et la ligne d'un point-virgule oublié (question 12).
- `main()` : analyse, lecture de la fin du fichier après une erreur de syntaxe, rapport par phase, codes de sortie.
- Ce que vérifient tes tests syn_01 à syn_06.
