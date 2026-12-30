/*
 * parser.y - Analyse syntaxique (Bison), controles semantiques et main()
 *
 * Mini-compilateur INF325, Projet 1 : declarations et expressions arithmetiques.
 * La grammaire est stratifiee (expr / terme / facteur) : elle exprime elle-meme
 * les priorites et l'associativite a gauche, sans conflit. Les actions
 * semantiques remplissent la table des symboles et verifient les types.
 */
%require "3.6"

%code requires {
#include "symbol_table.h"    /* Type, InfoExpr et ListeId sont utilises par %union */
}

%code {
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#ifdef _WIN32                 /* compilation native sous Windows (MinGW) */
#include <io.h>
#define isatty _isatty
#define STDIN_FILENO 0
#else
#include <unistd.h>
#endif

int  yylex(void);
int  yylex_destroy(void);
void yyerror(const char *msg);
int  nb_lignes(void);
extern char *yytext;
extern int   mode_tokens, ligne_prec, ligne_der, nb_tokens;

static char    *nom_algo     = NULL;  /* nom de l'algorithme (regle S05) */
static ListeId *non_declares = NULL;  /* noms deja signales non declares (S02) */

/* Type d'une variable utilisee. Si elle n'est pas declaree : erreur S02,
   signalee une seule fois par nom, et type T_ERREUR (pas de cascade). */
static Type type_variable(const char *nom, int ligne) {
    Symbole *s = ts_chercher(nom);
    if (s != NULL)
        return s->type;
    if (!lid_contient(non_declares, nom)) {
        diag(D_SEM, ligne, "variable %s non declaree.", nom);
        non_declares = lid_ajouter(non_declares, dupliquer(nom), ligne);
    }
    return T_ERREUR;
}

/* Insere les variables d'une declaration "a, b : Type;" (regles S01 et S05).
   En cas de double declaration, la premiere declaration est conservee. */
static void declarer(const ListeId *liste, Type t) {
    for (const ListeId *p = liste; p != NULL; p = p->suivant) {
        if (nom_algo != NULL && strcmp(p->nom, nom_algo) == 0)
            diag(D_SEM, p->ligne, "%s est deja le nom de l'algorithme.", p->nom);
        Symbole *s = ts_chercher(p->nom);
        if (s != NULL)
            diag(D_SEM, p->ligne, "variable %s deja declaree (ligne %d).", p->nom, s->ligne);
        else
            ts_inserer(p->nom, t, p->ligne);
    }
}
}

%define parse.error custom   /* messages d'erreur en francais (yyreport_syntax_error) */
%define parse.lac full       /* liste exacte des tokens attendus */
%locations                   /* @n.first_line : ligne de chaque symbole */

%union {
    long     entier;
    double   reel;
    char    *chaine;
    Type     type;
    InfoExpr expr;
    ListeId *liste;
}

/* L'ordre des declarations fixe l'ordre des tokens dans les messages "attendu : ..." */
%token <chaine> IDENTIFIANT
%token <entier> ENTIER
%token <reel>   REEL
%token          CHAINE
%token ALGORITHME VARIABLES DEBUT FIN LIRE ECRIRE TYPE_ENTIER TYPE_REEL
%token AFFECTATION PLUS MOINS FOIS DIV
%token PAREN_OUVRANTE PAREN_FERMANTE DEUX_POINTS VIRGULE POINT_VIRGULE

%type <type>  type
%type <liste> liste_id
%type <expr>  expr terme facteur

/* Liberation des valeurs abandonnees quand l'analyse s'arrete sur une erreur */
%destructor { free($$); } <chaine>
%destructor { lid_liberer($$); } <liste>

%start programme

%%

programme    : entete section_var DEBUT liste_instr FIN
             ;

entete       : ALGORITHME IDENTIFIANT          { nom_algo = $2; }
             ;

section_var  : %empty
             | VARIABLES liste_decl
             ;

liste_decl   : %empty
             | liste_decl decl
             ;

decl         : liste_id DEUX_POINTS type POINT_VIRGULE
                 { declarer($1, $3); lid_liberer($1); }
             ;

liste_id     : IDENTIFIANT                     { $$ = lid_ajouter(NULL, $1, @1.first_line); }
             | liste_id VIRGULE IDENTIFIANT    { $$ = lid_ajouter($1, $3, @3.first_line); }
             ;

type         : TYPE_ENTIER                     { $$ = T_ENTIER; }
             | TYPE_REEL                       { $$ = T_REEL; }
             ;

liste_instr  : %empty
             | liste_instr instr
             ;

instr        : affectation
             | lecture
             | ecriture
             ;

/* L'action en milieu de regle verifie la variable cible avant l'expression :
   les messages restent dans l'ordre du texte source. */
affectation  : IDENTIFIANT <type>{ $$ = type_variable($1, @1.first_line); }
               AFFECTATION expr POINT_VIRGULE
                 {
                     if (!affectation_valide($2, $4.type))
                         diag(D_SEM, @1.first_line,
                              "affectation incompatible : %s vers %s (variable %s).",
                              nom_type($4.type), nom_type($2), $1);
                     free($1);
                 }
             ;

lecture      : LIRE PAREN_OUVRANTE liste_id PAREN_FERMANTE POINT_VIRGULE
                 {
                     for (const ListeId *p = $3; p != NULL; p = p->suivant)
                         type_variable(p->nom, p->ligne);
                     lid_liberer($3);
                 }
             ;

ecriture     : ECRIRE PAREN_OUVRANTE liste_sortie PAREN_FERMANTE POINT_VIRGULE
             ;

liste_sortie : sortie
             | liste_sortie VIRGULE sortie
             ;

sortie       : expr                            { /* expression deja verifiee */ }
             | CHAINE
             ;

expr         : expr PLUS terme                 { $$.type = type_arith($1.type, $3.type); $$.est_zero = 0; }
             | expr MOINS terme                { $$.type = type_arith($1.type, $3.type); $$.est_zero = 0; }
             | terme                           { $$ = $1; }
             ;

terme        : terme FOIS facteur              { $$.type = type_arith($1.type, $3.type); $$.est_zero = 0; }
             | terme DIV facteur
                 {
                     if ($3.est_zero)
                         diag(D_SEM, @2.first_line, "division par zero.");
                     $$.type = type_division($1.type, $3.type);
                     $$.est_zero = 0;
                 }
             | facteur                         { $$ = $1; }
             ;

facteur      : MOINS facteur                   { $$ = $2; }
             | PAREN_OUVRANTE expr PAREN_FERMANTE
                                               { $$ = $2; }
             | IDENTIFIANT                     { $$.type = type_variable($1, @1.first_line); $$.est_zero = 0; free($1); }
             | ENTIER                          { $$.type = T_ENTIER; $$.est_zero = ($1 == 0); }
             | REEL                            { $$.type = T_REEL;   $$.est_zero = ($1 == 0.0); }
             | TYPE_ENTIER PAREN_OUVRANTE expr PAREN_FERMANTE
                 {   /* conversion explicite vers Entier (decision D09) */
                     $$.type = ($3.type == T_ERREUR) ? T_ERREUR : T_ENTIER;
                     $$.est_zero = $3.est_zero;
                 }
             | TYPE_REEL PAREN_OUVRANTE expr PAREN_FERMANTE
                 {   /* conversion explicite vers Reel */
                     $$.type = ($3.type == T_ERREUR) ? T_ERREUR : T_REEL;
                     $$.est_zero = $3.est_zero;
                 }
             ;

%%

/* ===================== Messages d'erreur de syntaxe ===================== */

/* Libelle lisible d'un token dans les messages */
static const char *libelle(yysymbol_kind_t k) {
    switch (k) {
        case YYSYMBOL_YYEOF:          return "fin de fichier";
        case YYSYMBOL_IDENTIFIANT:    return "identifiant";
        case YYSYMBOL_ENTIER:         return "constante entiere";
        case YYSYMBOL_REEL:           return "constante reelle";
        case YYSYMBOL_CHAINE:         return "chaine";
        case YYSYMBOL_ALGORITHME:     return "'Algorithme'";
        case YYSYMBOL_VARIABLES:      return "'Variables'";
        case YYSYMBOL_DEBUT:          return "'Debut'";
        case YYSYMBOL_FIN:            return "'Fin'";
        case YYSYMBOL_LIRE:           return "'Lire'";
        case YYSYMBOL_ECRIRE:         return "'Ecrire'";
        case YYSYMBOL_TYPE_ENTIER:    return "'Entier'";
        case YYSYMBOL_TYPE_REEL:      return "'Reel'";
        case YYSYMBOL_AFFECTATION:    return "'<-'";
        case YYSYMBOL_PLUS:           return "'+'";
        case YYSYMBOL_MOINS:          return "'-'";
        case YYSYMBOL_FOIS:           return "'*'";
        case YYSYMBOL_DIV:            return "'/'";
        case YYSYMBOL_PAREN_OUVRANTE: return "'('";
        case YYSYMBOL_PAREN_FERMANTE: return "')'";
        case YYSYMBOL_DEUX_POINTS:    return "':'";
        case YYSYMBOL_VIRGULE:        return "','";
        case YYSYMBOL_POINT_VIRGULE:  return "';'";
        default:                      return yysymbol_name(k);
    }
}

/* Ajoute texte a la fin de tampon, sans jamais deborder */
static void ajouter(char *tampon, size_t taille, size_t *pos, const char *texte) {
    if (*pos + 1 >= taille)
        return;
    int n = snprintf(tampon + *pos, taille - *pos, "%s", texte);
    if (n > 0)
        *pos += (size_t) n;
    if (*pos >= taille)
        *pos = taille - 1;
}

/* Appelee par Bison a la premiere erreur de syntaxe (l'analyse s'arrete ensuite) */
static int yyreport_syntax_error(const yypcontext_t *ctx) {
    yysymbol_kind_t attendus[YYNTOKENS];
    int n = yypcontext_expected_tokens(ctx, attendus, YYNTOKENS);
    if (n < 0)
        n = 0;
    yysymbol_kind_t trouve = yypcontext_token(ctx);
    int ligne = yypcontext_location(ctx)->first_line;

    int pv_attendu = 0;
    for (int i = 0; i < n; i++)
        if (attendus[i] == YYSYMBOL_POINT_VIRGULE)
            pv_attendu = 1;

    /* ';' oublie en fin de ligne : Bison ne voit l'erreur que sur le token
       suivant, souvent a la ligne d'apres. On signale donc la ligne du dernier
       token correct, c'est-a-dire celle de l'instruction incomplete. */
    if (pv_attendu && (trouve == YYSYMBOL_YYEOF || ligne > ligne_prec)) {
        diag(D_SYN, ligne_prec, "point-virgule attendu.");
        return 0;
    }

    char message[600], morceau[300];
    size_t pos = 0;
    switch (trouve) {
        case YYSYMBOL_YYEOF:
            snprintf(morceau, sizeof morceau, "fin de fichier inattendue");
            ligne = ligne_prec;
            break;
        case YYSYMBOL_IDENTIFIANT:
            snprintf(morceau, sizeof morceau, "identifiant '%s' inattendu", yytext);
            break;
        case YYSYMBOL_ENTIER:
        case YYSYMBOL_REEL:
            snprintf(morceau, sizeof morceau, "%s '%s' inattendue", libelle(trouve), yytext);
            break;
        case YYSYMBOL_CHAINE:
            snprintf(morceau, sizeof morceau, "chaine %s inattendue", yytext);
            break;
        default:
            snprintf(morceau, sizeof morceau, "symbole %s inattendu", libelle(trouve));
            break;
    }
    ajouter(message, sizeof message, &pos, morceau);
    for (int i = 0; i < n; i++) {
        ajouter(message, sizeof message, &pos,
                i == 0 ? ", attendu : " : (i == n - 1 ? " ou " : ", "));
        ajouter(message, sizeof message, &pos, libelle(attendus[i]));
    }
    ajouter(message, sizeof message, &pos, ".");
    diag(D_SYN, ligne, "%s", message);
    return 0;
}

/* Avec parse.error custom, Bison n'appelle yyerror que si sa pile deborde */
void yyerror(const char *msg) {
    if (strcmp(msg, "memory exhausted") == 0)
        diag(D_SYN, ligne_der, "expression trop imbriquee : pile de l'analyseur epuisee.");
    else
        diag(D_SYN, ligne_der, "%s", msg);
}

/* ============================== main ============================== */

static void afficher_usage(FILE *f, const char *prog) {
    fprintf(f,
        "Usage : %s [--tokens] < fichier.algo\n"
        "  (sans option)  analyses lexicale, syntaxique et semantique, puis verdict\n"
        "  --tokens       affiche les tokens reconnus (demonstration de la semaine 1)\n"
        "  -h, --aide     affiche cette aide\n"
        "Codes de sortie : 0 valide, 1 erreur lexicale, 2 erreur syntaxique,\n"
        "                  3 erreur semantique, 4 erreur d'utilisation ou interne.\n",
        prog);
}

/* Lit les tokens restants : utile apres une erreur de syntaxe pour trouver
   toutes les erreurs lexicales, et en mode --tokens */
static void vider_lexique(void) {
    int t;
    while ((t = yylex()) != 0)
        if (t == IDENTIFIANT)
            free(yylval.chaine);
}

static void liberer_tout(void) {
    free(nom_algo);
    lid_liberer(non_declares);
    ts_liberer();
    diag_liberer();
    yylex_destroy();
}

int main(int argc, char **argv) {
    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "--tokens") == 0) {
            mode_tokens = 1;
        } else if (strcmp(argv[i], "-h") == 0 || strcmp(argv[i], "--aide") == 0
                   || strcmp(argv[i], "--help") == 0) {
            afficher_usage(stdout, argv[0]);
            return 0;
        } else {
            if (argv[i][0] == '-')
                fprintf(stderr, "%s : option inconnue '%s'.\n", argv[0], argv[i]);
            else
                fprintf(stderr, "%s : argument inattendu '%s' : le fichier se donne sur "
                                "l'entree standard, par exemple %s < %s\n",
                        argv[0], argv[i], argv[0], argv[i]);
            afficher_usage(stderr, argv[0]);
            return 4;
        }
    }
    if (isatty(STDIN_FILENO))
        fprintf(stderr, "Lecture de l'algorithme sur l'entree standard "
                        "(terminer par Ctrl+D)...\n");

    /* Demonstration de la semaine 1 : analyse lexicale seule */
    if (mode_tokens) {
        vider_lexique();
        int nb_err = diag_nombre(D_LEX);
        printf("Bilan : %d token(s), %d ligne(s), %d erreur(s) lexicale(s)\n",
               nb_tokens, nb_lignes(), nb_err);
        liberer_tout();
        return nb_err > 0 ? 1 : 0;
    }

    /* Analyse complete : le lexer et le parser avancent ensemble, et les
       actions semantiques s'executent pendant l'analyse syntaxique */
    int resultat = yyparse();
    if (resultat != 0)
        vider_lexique();

    /* Rapport phase par phase, jusqu'a la premiere phase en echec */
    int code;
    if (diag_nombre(D_LEX) > 0) {
        printf("Analyse lexicale : ECHEC\n");
        diag_afficher(D_LEX);
        code = 1;
    } else {
        printf("Analyse lexicale : OK\n");
        if (resultat != 0) {
            printf("Analyse syntaxique : ECHEC\n");
            diag_afficher(D_SYN);
            code = 2;
        } else {
            printf("Analyse syntaxique : OK\n");
            if (diag_nombre(D_SEM) > 0) {
                printf("Analyse semantique : ECHEC\n");
                diag_afficher(D_SEM);
                code = 3;
            } else {
                printf("Analyse semantique : OK\n");
                ts_afficher();
                code = 0;
            }
        }
    }
    printf("%s\n", code == 0 ? "ALGORITHME VALIDE" : "ALGORITHME INVALIDE");

    liberer_tout();
    return code;
}
