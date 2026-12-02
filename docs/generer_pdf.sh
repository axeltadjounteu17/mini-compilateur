#!/usr/bin/env bash
#
# generer_pdf.sh : régénère les figures et les rapports PDF du dossier docs/
# Outils nécessaires : python3, pandoc et weasyprint.
#
# Usage : bash docs/generer_pdf.sh              (tous les rapports)
#         bash docs/generer_pdf.sh rapport_S1_lexique.md

set -e
cd "$(dirname "$0")"

python3 figures/automates.py

if [ "$#" -eq 0 ]; then
    set -- rapport_S*.md
fi

for source in "$@"; do
    html=$(mktemp --suffix=.html)
    pandoc "$source" -f markdown -t html5 -s --number-sections \
           --css style.css --embed-resources -o "$html"
    weasyprint "$html" "${source%.md}.pdf"
    rm -f "$html"
    echo "écrit : docs/${source%.md}.pdf"
done
