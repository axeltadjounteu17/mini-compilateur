# Travailler sur le projet sous Windows

Le projet utilise des outils Linux : Flex, Bison, GCC, Make et Bash. Sous Windows, la méthode recommandée par le sujet, et la seule vérifiée pour ce projet, est **WSL2 avec Ubuntu**. Les autres méthodes (MSYS2, Cygwin) n'ont pas été testées.

## 1. Installer WSL2 et Ubuntu (une seule fois)

1. Ouvrir **PowerShell en administrateur** (clic droit sur le menu Démarrer).
2. Taper :

   ```powershell
   wsl --install -d Ubuntu-24.04
   ```

3. Redémarrer si Windows le demande.
4. Lancer **Ubuntu** depuis le menu Démarrer et choisir un nom d'utilisateur et un mot de passe Linux.
5. Vérifier dans PowerShell que la colonne VERSION indique 2 : `wsl -l -v`.

## 2. Installer les outils dans Ubuntu

Dans le terminal Ubuntu :

```bash
sudo apt update
sudo apt install flex bison gcc make git
```

## 3. Configurer Git (une seule fois)

Utilisez le nom et l'adresse de votre compte GitHub : c'est ainsi que vos commits vous sont attribués.

```bash
git config --global user.name "Prenom Nom"
git config --global user.email "adresse-du-compte@exemple.com"
```

Pour vous connecter à GitHub, le plus simple est l'outil `gh` :

```bash
sudo apt install gh
gh auth login        # choisir GitHub.com, HTTPS, puis la connexion par navigateur
```

## 4. Cloner le dépôt dans le système de fichiers Linux

```bash
cd ~
git clone https://github.com/axeltadjounteu17/mini-compilateur.git
cd mini-compilateur
make
make test
```

Travaillez dans votre dossier Linux (`~/...`) et **pas** dans `/mnt/c/...` (le disque Windows) : la compilation y est beaucoup plus lente et les droits des fichiers y posent problème.

## 5. Éditer avec VS Code

1. Installer VS Code sous Windows, puis l'extension **WSL** (éditeur Microsoft).
2. Dans le terminal Ubuntu, depuis le dossier du projet : `code .`

VS Code ouvre alors les fichiers Linux directement, et son terminal intégré est celui d'Ubuntu. Pour voir les fichiers dans l'Explorateur Windows : `explorer.exe .` depuis le dossier du projet.

## 6. Fins de ligne et encodage

- Le fichier `.gitattributes` impose des fins de ligne Linux (LF) dans le dépôt, même si Git for Windows convertit en CRLF par défaut. Il n'y a rien à régler.
- Le vérificateur accepte les `.algo` écrits sous Windows : fins de ligne CRLF, marque BOM du Bloc-notes, espaces insécables d'un texte copié depuis un PDF.
- Enregistrez les `.algo` en **UTF-8**, ce que font par défaut VS Code et le Bloc-notes de Windows 10 et 11. Un fichier enregistré en « ANSI » produit le message `octet 0xE9 invalide : le fichier doit etre enregistre en UTF-8.` : il faut l'enregistrer de nouveau en UTF-8.
- Ne modifiez pas le `Makefile` ni les scripts `.sh` avec le Bloc-notes : utilisez VS Code.

## 7. Problèmes fréquents

| Symptôme | Cause | Solution |
|---|---|---|
| `make: command not found` | outils non installés | `sudo apt install flex bison gcc make` |
| `$'\r': command not found` en lançant un script | script converti en CRLF | `git checkout -- nom_du_script.sh` |
| compilation très lente | projet sous `/mnt/c/` | cloner le dépôt dans `~` |
| erreur `require bison 3.6` | Ubuntu 20.04 trop ancien | installer Ubuntu 22.04 ou 24.04 |
| le programme attend sans rien afficher | aucun fichier donné | `./compilateur < fichier.algo` |

## 8. Régénérer les rapports (facultatif)

Les rapports Word (`docs/*.docx`) se modifient directement avec Word. Pour régénérer les PDF à partir des sources (`make docs`), il faut installer environ 1 Go de paquets :

```bash
sudo apt install pandoc texlive-xetex texlive-latex-extra texlive-pictures \
                 texlive-lang-french fonts-texgyre fonts-dejavu-core poppler-utils
```
