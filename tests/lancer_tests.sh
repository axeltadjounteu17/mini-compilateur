#!/usr/bin/env bash
#
# lancer_tests.sh : rejoue tous les tests du dossier tests/ (lancé par "make test")
#
# Code de sortie attendu (décision D13) :
#   tests/valides/*.algo           -> 0
#   tests/invalides/lex*.algo      -> 1 (erreur lexicale)
#   tests/invalides/syn*.algo      -> 2 (erreur syntaxique)
#   tests/invalides/sem*.algo      -> 3 (erreur sémantique)
# Si un fichier .attendu existe à côté du .algo, la sortie complète du
# vérificateur doit lui être identique ; sinon, les différences sont affichées.

cd "$(dirname "$0")/.." || exit 1
EXE=./compilateur
if [ ! -x "$EXE" ]; then
    echo "Executable $EXE introuvable : lancer d'abord make"
    exit 1
fi

sortie=$(mktemp)
trap 'rm -f "$sortie"' EXIT
total=0
conformes=0

for fichier in tests/valides/*.algo tests/invalides/*.algo; do
    [ -e "$fichier" ] || continue
    nom=$(basename "$fichier" .algo)
    case "$fichier" in
        tests/valides/*)       code_attendu=0 ;;
        tests/invalides/lex*)  code_attendu=1 ;;
        tests/invalides/syn*)  code_attendu=2 ;;
        tests/invalides/sem*)  code_attendu=3 ;;
        *) echo "IGNORE       $fichier (le nom doit commencer par lex, syn ou sem)"; continue ;;
    esac
    total=$((total + 1))

    "$EXE" < "$fichier" > "$sortie" 2>&1
    code=$?

    probleme=""
    reference="${fichier%.algo}.attendu"
    if [ "$code" -ne "$code_attendu" ]; then
        probleme="code de sortie $code au lieu de $code_attendu"
    elif [ -f "$reference" ] && ! cmp -s "$reference" "$sortie"; then
        probleme="sortie differente de $(basename "$reference")"
    fi

    if [ -z "$probleme" ]; then
        conformes=$((conformes + 1))
        echo "CONFORME     $fichier"
    else
        echo "NON CONFORME $fichier : $probleme"
        if [ -f "$reference" ]; then
            diff -u --label attendu --label obtenu "$reference" "$sortie" | sed 's/^/    /'
        fi
    fi
done

echo "------------------------------------------------------------"
echo "$conformes/$total tests conformes"
[ "$conformes" -eq "$total" ]
