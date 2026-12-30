/*
 * expr_priorites.y - Meme grammaire ambigue que expr_ambigue.y, mais avec des
 * declarations de priorite et d'associativite : Bison resout alors chaque
 * conflit et n'en signale plus aucun.
 *     bison -v expr_priorites.y    (ou : make conflits)
 * Les declarations placees plus bas ont la priorite la plus forte.
 */
%token IDENTIFIANT ENTIER REEL CHAINE
%token ALGORITHME VARIABLES DEBUT FIN LIRE ECRIRE TYPE_ENTIER TYPE_REEL
%token AFFECTATION PLUS MOINS FOIS DIV
%token PAREN_OUVRANTE PAREN_FERMANTE DEUX_POINTS VIRGULE POINT_VIRGULE

%left       PLUS MOINS      /* priorite la plus faible, associativite a gauche */
%left       FOIS DIV
%precedence UMOINS          /* moins unaire : priorite la plus forte */

%%

programme    : ALGORITHME IDENTIFIANT section_var DEBUT liste_instr FIN ;
section_var  : %empty | VARIABLES liste_decl ;
liste_decl   : %empty | liste_decl decl ;
decl         : liste_id DEUX_POINTS type POINT_VIRGULE ;
liste_id     : IDENTIFIANT | liste_id VIRGULE IDENTIFIANT ;
type         : TYPE_ENTIER | TYPE_REEL ;
liste_instr  : %empty | liste_instr instr ;
instr        : IDENTIFIANT AFFECTATION expr POINT_VIRGULE
             | LIRE PAREN_OUVRANTE liste_id PAREN_FERMANTE POINT_VIRGULE
             | ECRIRE PAREN_OUVRANTE liste_sortie PAREN_FERMANTE POINT_VIRGULE ;
liste_sortie : sortie | liste_sortie VIRGULE sortie ;
sortie       : expr | CHAINE ;

expr         : expr PLUS expr
             | expr MOINS expr
             | expr FOIS expr
             | expr DIV expr
             | MOINS expr %prec UMOINS
             | PAREN_OUVRANTE expr PAREN_FERMANTE
             | TYPE_ENTIER PAREN_OUVRANTE expr PAREN_FERMANTE
             | TYPE_REEL PAREN_OUVRANTE expr PAREN_FERMANTE
             | IDENTIFIANT
             | ENTIER
             | REEL
             ;
%%
