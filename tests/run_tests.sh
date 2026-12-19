#!/usr/bin/env bash
# run_tests.sh - Lance tous les tests du mini-compilateur et compare les resultats.
#
# Code de sortie attendu, deduit du dossier et du prefixe du fichier :
#   tests/valides/*.algo         0   analyse complete, algorithme valide
#   tests/invalides/lex_*.algo   1   erreur lexicale
#   tests/invalides/syn_*.algo   2   erreur syntaxique
#   tests/invalides/sem_*.algo   3   erreur semantique
#   tests/tokens/ok_*.algo       0   mode --tokens, aucune erreur lexicale
#   tests/tokens/lex_*.algo      1   mode --tokens, erreur lexicale
# Si un fichier .attendu accompagne le .algo, la sortie complete (stdout et
# stderr) doit lui etre identique.
#
# Options :
#   -q                 n'affiche pas les differences quand un test echoue
#   --creer-attendus   cree les .attendu manquants a partir de la sortie actuelle
#                      (a relire avant de les ajouter au depot)

cd "$(dirname "$0")/.." || exit 1
BIN=${BIN:-./compilateur}     # make memcheck fournit un autre executable
[ -x "$BIN" ] || { echo "Executable $BIN introuvable : lancez d'abord make"; exit 1; }

DETAILS=1
CREER=0
for arg in "$@"; do
    case "$arg" in
        -q) DETAILS=0 ;;
        --creer-attendus) CREER=1 ;;
        *) echo "Option inconnue : $arg (options : -q, --creer-attendus)"; exit 1 ;;
    esac
done

pass=0; fail=0
nb_val=0; nb_lex=0; nb_syn=0; nb_sem=0; nb_tok=0
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT

printf '| %-40s | %-7s | %-6s | %-10s | %-8s |\n' "Test" "Attendu" "Obtenu" "Sortie" "Resultat"
printf '|%s|%s|%s|%s|%s|\n' "------------------------------------------" "---------" "--------" "------------" "----------"

for f in tests/valides/*.algo tests/invalides/*.algo tests/tokens/*.algo; do
    [ -e "$f" ] || continue
    option=""
    case "$f" in
        tests/valides/*)         attendu=0; nb_val=$((nb_val + 1)) ;;
        tests/invalides/lex_*)   attendu=1; nb_lex=$((nb_lex + 1)) ;;
        tests/invalides/syn_*)   attendu=2; nb_syn=$((nb_syn + 1)) ;;
        tests/invalides/sem_*)   attendu=3; nb_sem=$((nb_sem + 1)) ;;
        tests/tokens/ok_*)       attendu=0; option="--tokens"; nb_tok=$((nb_tok + 1)) ;;
        tests/tokens/lex_*)      attendu=1; option="--tokens"; nb_tok=$((nb_tok + 1)) ;;
        *) echo "Prefixe inconnu (lex_, syn_, sem_, ok_) : $f"; fail=$((fail + 1)); continue ;;
    esac

    "$BIN" $option < "$f" > "$tmp" 2>&1
    obtenu=$?

    fichier_attendu="${f%.algo}.attendu"
    sortie="-"
    if [ -f "$fichier_attendu" ]; then
        # --strip-trailing-cr : un executable Windows termine ses lignes par \r\n
        if diff -q --strip-trailing-cr "$fichier_attendu" "$tmp" > /dev/null; then
            sortie="identique"
        else
            sortie="differente"
        fi
    elif [ "$CREER" -eq 1 ]; then
        cp "$tmp" "$fichier_attendu"
        sortie="creee"
        echo "--- $fichier_attendu cree (a relire) :"; cat "$fichier_attendu"
    fi

    if [ "$obtenu" -eq "$attendu" ] && [ "$sortie" != "differente" ]; then
        resultat=PASS; pass=$((pass + 1))
    else
        resultat=FAIL; fail=$((fail + 1))
    fi
    nom="${f#tests/}"
    printf '| %-40s | %-7s | %-6s | %-10s | %-8s |\n' "${nom%.algo}" "$attendu" "$obtenu" "$sortie" "$resultat"

    if [ "$resultat" = FAIL ] && [ "$DETAILS" -eq 1 ] && [ "$sortie" = "differente" ]; then
        echo "    Differences (- attendu, + obtenu) :"
        diff -u --strip-trailing-cr "$fichier_attendu" "$tmp" | tail -n +3 | sed 's/^/    /'
    fi
done

echo
echo "Repartition : $nb_val valides, $nb_lex lexicaux, $nb_syn syntaxiques, $nb_sem semantiques, $nb_tok en mode --tokens"
if [ "$nb_val" -lt 5 ] || [ "$nb_lex" -lt 3 ] || [ "$nb_syn" -lt 3 ] || [ "$nb_sem" -lt 4 ]; then
    echo "ATTENTION : le sujet exige au moins 5 valides, 3 lexicaux, 3 syntaxiques et 4 semantiques."
fi
echo "Bilan : $pass PASS, $fail FAIL"
[ "$fail" -eq 0 ]
