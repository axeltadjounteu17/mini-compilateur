/*
 * symbol_table.c - Table des symboles, typage et diagnostics
 *
 * Mini-compilateur INF325, Projet 1 : declarations et expressions arithmetiques.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>
#include "symbol_table.h"

/* Arret propre si la memoire manque (code de sortie 4 = erreur interne) */
static void *allouer(size_t taille) {
    void *p = malloc(taille);
    if (p == NULL) {
        fprintf(stderr, "Erreur interne : memoire insuffisante.\n");
        exit(4);
    }
    return p;
}

/* Equivalent de strdup (fonction POSIX absente du C standard) */
char *dupliquer(const char *s) {
    size_t n = strlen(s) + 1;
    char *c = allouer(n);
    memcpy(c, s, n);
    return c;
}

/* ===================== Table des symboles ===================== */

/* Liste chainee dans l'ordre de declaration : l'affichage est deterministe. */
static Symbole *ts_tete = NULL, *ts_queue = NULL;
static int ts_nb = 0;

Symbole *ts_chercher(const char *nom) {
    for (Symbole *s = ts_tete; s != NULL; s = s->suivant)
        if (strcmp(s->nom, nom) == 0)
            return s;
    return NULL;
}

int ts_inserer(const char *nom, Type type, int ligne) {
    if (ts_chercher(nom) != NULL)
        return -1;
    Symbole *s = allouer(sizeof *s);
    s->nom = dupliquer(nom);
    s->nature = "variable";
    s->type = type;
    s->ligne = ligne;
    s->suivant = NULL;
    if (ts_queue != NULL) ts_queue->suivant = s; else ts_tete = s;
    ts_queue = s;
    ts_nb++;
    return 0;
}

int ts_taille(void) {
    return ts_nb;
}

void ts_afficher(void) {
    /* Largeur de la colonne Nom adaptee au plus long identifiant */
    int largeur = (int) strlen("Nom");
    for (Symbole *s = ts_tete; s != NULL; s = s->suivant)
        if ((int) strlen(s->nom) > largeur)
            largeur = (int) strlen(s->nom);

    printf("Table des symboles :\n");
    if (ts_tete == NULL) {
        printf("  (aucune variable declaree)\n");
        return;
    }
    printf("  %-*s  %-8s  %-6s  %-7s  %s\n", largeur, "Nom", "Nature", "Type", "Portee", "Ligne");
    for (Symbole *s = ts_tete; s != NULL; s = s->suivant)
        printf("  %-*s  %-8s  %-6s  %-7s  %d\n",
               largeur, s->nom, s->nature, nom_type(s->type), "globale", s->ligne);
}

void ts_liberer(void) {
    Symbole *s = ts_tete;
    while (s != NULL) {
        Symbole *suivant = s->suivant;
        free(s->nom);
        free(s);
        s = suivant;
    }
    ts_tete = ts_queue = NULL;
    ts_nb = 0;
}

/* ========================== Typage ========================== */

const char *nom_type(Type t) {
    switch (t) {
        case T_ENTIER: return "Entier";
        case T_REEL:   return "Reel";
        default:       return "Erreur";
    }
}

/* + - * : Entier si les deux operandes sont Entier, Reel des qu'un operande est Reel */
Type type_arith(Type a, Type b) {
    if (a == T_ERREUR || b == T_ERREUR) return T_ERREUR;
    if (a == T_REEL || b == T_REEL)     return T_REEL;
    return T_ENTIER;
}

/* / : toujours Reel (decision D10), meme entre deux Entier */
Type type_division(Type a, Type b) {
    if (a == T_ERREUR || b == T_ERREUR) return T_ERREUR;
    return T_REEL;
}

/* Entier <- Entier, Reel <- Reel et Reel <- Entier sont acceptes ;
   Entier <- Reel est refuse (pas de conversion implicite Reel -> Entier). */
int affectation_valide(Type cible, Type source) {
    if (cible == T_ERREUR || source == T_ERREUR) return 1;  /* erreur deja signalee */
    if (cible == source) return 1;
    if (cible == T_REEL && source == T_ENTIER) return 1;
    return 0;
}

/* ===================== Liste d'identifiants ===================== */

ListeId *lid_ajouter(ListeId *tete, char *nom, int ligne) {
    ListeId *n = allouer(sizeof *n);
    n->nom = nom;
    n->ligne = ligne;
    n->suivant = NULL;
    if (tete == NULL)
        return n;
    ListeId *p = tete;
    while (p->suivant != NULL)
        p = p->suivant;
    p->suivant = n;
    return tete;
}

int lid_contient(const ListeId *tete, const char *nom) {
    for (const ListeId *p = tete; p != NULL; p = p->suivant)
        if (strcmp(p->nom, nom) == 0)
            return 1;
    return 0;
}

void lid_liberer(ListeId *tete) {
    while (tete != NULL) {
        ListeId *suivant = tete->suivant;
        free(tete->nom);
        free(tete);
        tete = suivant;
    }
}

/* ========================= Diagnostics ========================= */

typedef struct Diag {
    Phase phase;
    int   ligne;
    char *message;
    struct Diag *suivant;
} Diag;

static Diag *d_tete = NULL, *d_queue = NULL;
static int d_total[3]    = {0, 0, 0};   /* messages emis par phase */
static int d_memorises[3] = {0, 0, 0};  /* messages conserves par phase */

void diag(Phase p, int ligne, const char *fmt, ...) {
    d_total[p]++;
    if (d_memorises[p] >= DIAG_MAX_AFFICHES)
        return;                          /* compte, mais non conserve */
    char tampon[512];
    va_list args;
    va_start(args, fmt);
    vsnprintf(tampon, sizeof tampon, fmt, args);
    va_end(args);

    Diag *d = allouer(sizeof *d);
    d->phase = p;
    d->ligne = ligne;
    d->message = dupliquer(tampon);
    d->suivant = NULL;
    if (d_queue != NULL) d_queue->suivant = d; else d_tete = d;
    d_queue = d;
    d_memorises[p]++;
}

int diag_nombre(Phase p) {
    return d_total[p];
}

void diag_afficher(Phase p) {
    for (Diag *d = d_tete; d != NULL; d = d->suivant)
        if (d->phase == p)
            printf("Ligne %d : %s\n", d->ligne, d->message);
    int restants = d_total[p] - d_memorises[p];
    if (restants > 0)
        printf("... et %d autre(s) erreur(s) non affichee(s).\n", restants);
}

void diag_liberer(void) {
    Diag *d = d_tete;
    while (d != NULL) {
        Diag *suivant = d->suivant;
        free(d->message);
        free(d);
        d = suivant;
    }
    d_tete = d_queue = NULL;
    for (int i = 0; i < 3; i++)
        d_total[i] = d_memorises[i] = 0;
}
