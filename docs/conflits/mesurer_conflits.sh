#!/usr/bin/env bash
# mesurer_conflits.sh - Compte les conflits de trois grammaires (rapport S2) :
#   expr_ambigue.y    expr ambigue, sans priorites    -> conflits
#   expr_priorites.y  expr ambigue, avec %left ...    -> conflits resolus
#   src/parser.y      grammaire stratifiee du projet  -> aucun conflit
# Puis affiche l'etat atteint apres "expr PLUS expr" dans les deux premieres,
# tel que Bison le decrit dans son rapport (.output).
cd "$(dirname "$0")" || exit 1
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export LC_ALL=C    # messages de Bison identiques sur toutes les machines

# Affiche le bloc "State N" qui contient l'item "expr PLUS expr ."
etat_apres_plus() {
    awk '
        /^State [0-9]+$/        { if (trouve) exit; bloc = $0 "\n"; next }
        /expr PLUS expr \.$/    { trouve = 1 }
        { bloc = bloc $0 "\n" }
        END { if (trouve) printf "%s", bloc }
    ' "$1" | sed '/^$/d'
}

echo "Nombre de conflits signales par Bison :"
for g in expr_ambigue.y expr_priorites.y ../../src/parser.y; do
    nom=$(basename "$g" .y)
    bison -Wall --report=state,solved -o "$tmp/$nom.tab.c" "$g" 2> "$tmp/$nom.err"
    conflits=$(grep -oE "[0-9]+ (shift/reduce|reduce/reduce) conflicts?" "$tmp/$nom.err" | paste -sd, -)
    printf '  %-18s %s\n' "$nom.y" "${conflits:-aucun conflit}"
done

echo
echo "expr_ambigue.y, etat apres 'expr PLUS expr' (entre crochets : actions ecartees) :"
etat_apres_plus "$tmp/expr_ambigue.output"

echo
echo "expr_priorites.y, meme etat, conflits resolus par les priorites :"
etat_apres_plus "$tmp/expr_priorites.output"
