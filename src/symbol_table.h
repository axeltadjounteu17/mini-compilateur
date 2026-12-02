/*
 * symbol_table.h : déclarations C partagées par lexer.l, parser.y et symbol_table.c
 *
 * Mini-compilateur INF 325, projet 1 : déclarations et expressions arithmétiques.
 *
 * Ce fichier regroupe les deux composants transversaux d'un compilateur
 * (cours, chapitre 1.5) :
 *   - le gestionnaire de diagnostics, utilisé par toutes les phases (semaine 1) ;
 *   - la table des symboles (semaine 3).
 */
#ifndef SYMBOL_TABLE_H
#define SYMBOL_TABLE_H

/* ------------------------------------------------------------------------- */
/* Gestionnaire de diagnostics                                               */
/* ------------------------------------------------------------------------- */

/* Catégorie d'une erreur : une par phase d'analyse. */
typedef enum {
    ERR_LEXICALE = 0,
    ERR_SYNTAXIQUE,
    ERR_SEMANTIQUE
} Categorie;

/*
 * Enregistre une erreur détectée à la ligne indiquée.
 * Le message s'écrit comme avec printf, sans point final :
 *     erreur(ERR_LEXICALE, 5, "caractere interdit '%s'", yytext);
 * Il sera affiché sous la forme :
 *     Ligne 5 : erreur lexicale : caractere interdit '#'.
 */
void erreur(Categorie cat, int ligne, const char *format, ...);

/* Nombre d'erreurs déjà enregistrées dans une catégorie. */
int nb_erreurs(Categorie cat);

/* Affiche les erreurs d'une catégorie, dans l'ordre où elles ont été détectées. */
void afficher_erreurs(Categorie cat);

/*
 * Si actif vaut 1, chaque erreur est aussi affichée dès sa détection.
 * Utilisé par le mode --tokens : l'erreur apparaît à sa place dans la liste des tokens.
 */
void diagnostics_immediats(int actif);

#endif /* SYMBOL_TABLE_H */
