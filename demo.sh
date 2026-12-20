#!/usr/bin/env bash
# demo.sh - Rejoue les demonstrations exigees par le sujet (semaines 1, 2 et 3).
# Usage : bash demo.sh            enchaine toutes les demonstrations
#         bash demo.sh --pause    attend la touche Entree apres chaque commande
cd "$(dirname "$0")" || exit 1
[ -x ./compilateur ] || make -s compilateur || exit 1

PAUSE=0
[ "${1:-}" = "--pause" ] && PAUSE=1

titre() {
    printf '\n==================== %s ====================\n' "$1"
}

# Affiche la commande, l'execute, puis affiche son code de sortie
lancer() {
    printf '\n$ %s\n' "$1"
    bash -c "$1"
    printf '[code de sortie : %d]\n' "$?"
    if [ "$PAUSE" -eq 1 ]; then
        read -r -p "(Entree pour continuer) " _
    fi
}

titre "Semaine 1 : analyse lexicale (mode --tokens)"
lancer "echo 'x <- 12 + 5;' | ./compilateur --tokens"
lancer "echo 'x <- 12 @ 5;' | ./compilateur --tokens"

titre "Semaine 2 : analyse syntaxique"
lancer "cat -n tests/valides/valide_01_moyenne.algo"
lancer "./compilateur < tests/valides/valide_01_moyenne.algo"
lancer "cat -n tests/invalides/syn_01_parenthese_manquante.algo"
lancer "./compilateur < tests/invalides/syn_01_parenthese_manquante.algo"

titre "Semaine 3 : analyse semantique"
lancer "cat -n tests/invalides/sem_01_non_declaree.algo"
lancer "./compilateur < tests/invalides/sem_01_non_declaree.algo"
lancer "cat -n tests/invalides/sem_02_double_declaration.algo"
lancer "./compilateur < tests/invalides/sem_02_double_declaration.algo"
lancer "cat -n tests/invalides/sem_03_reel_vers_entier.algo"
lancer "./compilateur < tests/invalides/sem_03_reel_vers_entier.algo"

titre "Tests automatiques"
lancer "bash tests/run_tests.sh -q | tail -n 3"
