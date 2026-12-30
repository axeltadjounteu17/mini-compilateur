/*
 * expr_ambigue.y - Grammaire du Projet 1 ecrite avec une regle expr AMBIGUE,
 * SANS declaration de priorite. Ce fichier ne sert qu'a mesurer les conflits
 * pour le rapport de la semaine 2 :
 *     bison -v expr_ambigue.y      (ou : make conflits)
 * La grammaire reellement utilisee est src/parser.y (stratifiee, sans conflit).
 */
%token IDENTIFIANT ENTIER REEL CHAINE
%token ALGORITHME VARIABLES DEBUT FIN LIRE ECRIRE TYPE_ENTIER TYPE_REEL
%token AFFECTATION PLUS MOINS FOIS DIV
%token PAREN_OUVRANTE PAREN_FERMANTE DEUX_POINTS VIRGULE POINT_VIRGULE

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
             | MOINS expr
             | PAREN_OUVRANTE expr PAREN_FERMANTE
             | TYPE_ENTIER PAREN_OUVRANTE expr PAREN_FERMANTE
             | TYPE_REEL PAREN_OUVRANTE expr PAREN_FERMANTE
             | IDENTIFIANT
             | ENTIER
             | REEL
             ;
%%
