/*
 * symbol_table.h - Declarations partagees par lexer.l, parser.y et symbol_table.c
 *
 * Mini-compilateur INF325, Projet 1 : declarations et expressions arithmetiques.
 * Ce module regroupe :
 *   - la table des symboles (portee globale unique) ;
 *   - les regles de typage des expressions et des affectations ;
 *   - la liste d'identifiants utilisee par les declarations et par Lire ;
 *   - la memorisation des diagnostics, affiches phase par phase a la fin.
 */
#ifndef SYMBOL_TABLE_H
#define SYMBOL_TABLE_H

/* Permet a GCC de verifier les formats de type printf */
#if defined(__GNUC__)
#define FORMAT_PRINTF(i, j) __attribute__((format(printf, i, j)))
#else
#define FORMAT_PRINTF(i, j)
#endif

/* Types du langage. T_ERREUR est un type interne : une expression qui contient
   une variable non declaree a ce type, ce qui evite les erreurs en cascade. */
typedef enum { T_ERREUR, T_ENTIER, T_REEL } Type;

/* Valeur semantique d'une expression */
typedef struct {
    Type type;
    int  est_zero;   /* 1 si l'expression est la constante 0 ou 0.0 (regle S04) */
} InfoExpr;

/* Liste d'identifiants avec leur ligne : "a, b, c : Reel;" ou "Lire(a, b);" */
typedef struct ListeId {
    char *nom;
    int   ligne;
    struct ListeId *suivant;
} ListeId;

/* Entree de la table des symboles */
typedef struct Symbole {
    char       *nom;
    const char *nature;   /* "variable" : seule nature du Projet 1 */
    Type        type;
    int         ligne;    /* ligne de declaration, citee dans les messages */
    struct Symbole *suivant;
} Symbole;

/* ---- Utilitaire ---- */
char *dupliquer(const char *s);   /* copie allouee d'une chaine (arret si memoire epuisee) */

/* ---- Table des symboles ---- */
int      ts_inserer(const char *nom, Type type, int ligne); /* 0 = insere, -1 = deja present */
Symbole *ts_chercher(const char *nom);                      /* NULL si absent */
int      ts_taille(void);
void     ts_afficher(void);
void     ts_liberer(void);

/* ---- Typage ---- */
const char *nom_type(Type t);
Type type_arith(Type a, Type b);                  /* resultat de + - * */
Type type_division(Type a, Type b);               /* resultat de / : toujours Reel */
int  affectation_valide(Type cible, Type source); /* 1 = acceptee */

/* ---- Liste d'identifiants ---- */
ListeId *lid_ajouter(ListeId *tete, char *nom, int ligne); /* prend possession de nom */
int      lid_contient(const ListeId *tete, const char *nom);
void     lid_liberer(ListeId *tete);

/* ---- Diagnostics ----
   Chaque phase memorise ses messages ; main() les affiche a la fin, dans
   l'ordre des phases. Au-dela de DIAG_MAX_AFFICHES messages pour une phase,
   les suivants sont seulement comptes (fichier binaire ou tres errone). */
#define DIAG_MAX_AFFICHES 20
typedef enum { D_LEX, D_SYN, D_SEM } Phase;
void diag(Phase p, int ligne, const char *fmt, ...) FORMAT_PRINTF(3, 4);
int  diag_nombre(Phase p);
void diag_afficher(Phase p);
void diag_liberer(void);

#endif
