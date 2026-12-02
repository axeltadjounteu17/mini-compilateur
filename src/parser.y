/*
 * parser.y : analyseur syntaxique (Bison) du mini-compilateur INF 325, projet 1
 *
 * Semaine 1 : ce fichier déclare la liste des tokens. "bison -d" en tire
 * parser.tab.h, que lexer.l inclut : Flex et Bison partagent ainsi les mêmes
 * codes de tokens. Le fichier contient aussi main().
 * La grammaire du langage sera écrite en semaine 2.
 */

%{
#include <stdio.h>
#include <string.h>
#include "symbol_table.h"

int  yylex(void);
void yyerror(const char *message);
int  lister_tokens(void);          /* défini dans lexer.l (mode --tokens) */

extern int yylineno;               /* numéro de la ligne courante, tenu par Flex */
%}

/* Mots-clés */
%token ALGORITHME VARIABLES DEBUT FIN
%token TYPE_ENTIER TYPE_REEL LIRE ECRIRE

/* Identifiants et constantes */
%token IDENTIFIANT ENTIER REEL

/* Opérateurs */
%token AFFECTATION PLUS MOINS FOIS DIVISE

/* Séparateurs */
%token PV VIRGULE DEUX_POINTS PAREN_OUVRANTE PAREN_FERMANTE

%%

/* Semaine 1 : règle provisoire. La grammaire complète arrive en semaine 2. */
programme
    : %empty
    ;

%%

void yyerror(const char *message) {
    erreur(ERR_SYNTAXIQUE, yylineno, "%s", message);
}

static void usage(const char *nom) {
    fprintf(stderr,
            "Usage : %s [--tokens] < fichier.algo\n"
            "  sans option : verifie l'algorithme lu sur l'entree standard\n"
            "  --tokens    : affiche les tokens reconnus (demonstration de la semaine 1)\n",
            nom);
}

int main(int argc, char *argv[]) {
    int mode_tokens = 0;

    if (argc == 2 && strcmp(argv[1], "--tokens") == 0) {
        mode_tokens = 1;
    } else if (argc == 2 && (strcmp(argv[1], "--aide") == 0 || strcmp(argv[1], "-h") == 0)) {
        usage(argv[0]);
        return 0;
    } else if (argc != 1) {
        usage(argv[0]);
        return 4;                              /* décision D13 : mauvaise utilisation */
    }

    if (mode_tokens) {
        diagnostics_immediats(1);              /* chaque erreur s'affiche à sa place */
        int nb_tokens = lister_tokens();
        int nb = nb_erreurs(ERR_LEXICALE);
        if (nb > 0) {
            printf("Analyse lexicale    : ECHEC (%d erreur%s)\n", nb, nb > 1 ? "s" : "");
            return 1;
        }
        printf("Analyse lexicale    : OK (%d token%s)\n", nb_tokens, nb_tokens > 1 ? "s" : "");
        return 0;
    }

    /* Semaine 1 : seule l'analyse lexicale existe. On lit tous les tokens du fichier. */
    while (yylex() != 0) {
    }

    if (nb_erreurs(ERR_LEXICALE) > 0) {
        printf("Analyse lexicale    : ECHEC\n");
        afficher_erreurs(ERR_LEXICALE);
        printf("ALGORITHME INVALIDE\n");
        return 1;
    }
    printf("Analyse lexicale    : OK\n");
    return 0;
}
