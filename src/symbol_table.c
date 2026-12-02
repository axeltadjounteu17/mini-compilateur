/*
 * symbol_table.c : composants transversaux du mini-compilateur
 *
 * Semaine 1 : gestionnaire de diagnostics.
 * Semaine 3 : table des symboles et contrôles sémantiques (à venir).
 *
 * Les erreurs ne sont pas affichées au moment où on les détecte : elles sont
 * mémorisées, puis affichées phase par phase par main(). Cela permet d'écrire
 * l'en-tête "Analyse lexicale : ECHEC" avant la liste des erreurs lexicales.
 */
#include <stdio.h>
#include <stdlib.h>
#include <stdarg.h>
#include "symbol_table.h"

#define TAILLE_MESSAGE 256

typedef struct {
    Categorie cat;
    int       ligne;
    char      texte[TAILLE_MESSAGE];
} Diagnostic;

/* Tableau dynamique des diagnostics, agrandi au besoin (doublement de capacité). */
static Diagnostic *diagnostics = NULL;
static int nb_diagnostics = 0;
static int capacite = 0;
static int affichage_immediat = 0;

static const char *NOM_CATEGORIE[] = {
    "erreur lexicale",
    "erreur syntaxique",
    "erreur semantique"
};

static void afficher(const Diagnostic *d) {
    printf("Ligne %d : %s : %s.\n", d->ligne, NOM_CATEGORIE[d->cat], d->texte);
}

void erreur(Categorie cat, int ligne, const char *format, ...) {
    if (nb_diagnostics == capacite) {
        int nouvelle_capacite = capacite ? 2 * capacite : 16;
        Diagnostic *t = realloc(diagnostics, nouvelle_capacite * sizeof *t);
        if (t == NULL) {
            perror("realloc");
            exit(EXIT_FAILURE);
        }
        diagnostics = t;
        capacite = nouvelle_capacite;
    }

    Diagnostic *d = &diagnostics[nb_diagnostics++];
    d->cat = cat;
    d->ligne = ligne;

    va_list arguments;
    va_start(arguments, format);
    vsnprintf(d->texte, sizeof d->texte, format, arguments);
    va_end(arguments);

    if (affichage_immediat)
        afficher(d);
}

int nb_erreurs(Categorie cat) {
    int n = 0;
    for (int i = 0; i < nb_diagnostics; i++)
        if (diagnostics[i].cat == cat)
            n++;
    return n;
}

void afficher_erreurs(Categorie cat) {
    for (int i = 0; i < nb_diagnostics; i++)
        if (diagnostics[i].cat == cat)
            afficher(&diagnostics[i]);
}

void diagnostics_immediats(int actif) {
    affichage_immediat = actif;
}
