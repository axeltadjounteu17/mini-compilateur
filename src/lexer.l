/*
 * lexer.l : analyseur lexical (Flex) du mini-compilateur INF 325, projet 1
 *
 * Rôle : découper le texte du fichier .algo en tokens et signaler les
 * caractères ou lexèmes interdits avec leur numéro de ligne (exigences F01, F02).
 *
 * Flex réunit toutes les expressions régulières ci-dessous en un seul automate
 * déterministe. Quand plusieurs règles peuvent s'appliquer, il choisit :
 *   1. la règle qui reconnaît le plus long préfixe de l'entrée :
 *      "Finale" est un identifiant, pas le mot-clé FIN suivi de "ale" ;
 *   2. à longueur égale, la règle écrite en premier :
 *      "Fin" est le mot-clé FIN, car les mots-clés précèdent les identifiants.
 * L'ordre des règles est donc important.
 *
 * Ce fichier ne contient que des caractères ASCII en dehors des commentaires :
 * les mots-clés accentués (décision D5) sont écrits avec les octets de leur
 * encodage UTF-8, par exemple é = \xC3\xA9.
 */

%{
#include <stdio.h>
#include "symbol_table.h"
#include "parser.tab.h"   /* codes des tokens, générés par "bison -d" à partir de parser.y */

/* Enregistre une erreur lexicale à la ligne courante (voir symbol_table.h). */
#define ERREUR_LEXICALE(...) erreur(ERR_LEXICALE, yylineno, __VA_ARGS__)
%}

/* noyywrap : un seul fichier en entrée, pas besoin de yywrap() ni de -lfl.
   yylineno : Flex tient à jour le numéro de la ligne courante.
   nounput, noinput : fonctions inutilisées (évite des avertissements de GCC).
   8bit : accepte les octets 128 à 255 (caractères accentués en UTF-8). */
%option noyywrap
%option yylineno
%option nounput noinput
%option 8bit

LETTRE          [A-Za-z]
CHIFFRE         [0-9]
IDENT           {LETTRE}({LETTRE}|{CHIFFRE}|_)*
ENTIER          {CHIFFRE}+
REEL            {CHIFFRE}+"."{CHIFFRE}+

/* Lexèmes interdits : identifiant qui commence par un chiffre ou par "_" */
IDENT_INVALIDE  ({CHIFFRE}+({LETTRE}|_)|_)({LETTRE}|{CHIFFRE}|_)*

/* Lettres accentuées en UTF-8 : À à ÿ (octets C3 80 à C3 BF, sauf × et ÷), Œ et œ */
LETTRE_ACCENT   \xC3[\x80-\x96\x98-\xB6\xB8-\xBF]|\xC5[\x92\x93]
MOT_ACCENTUE    ({LETTRE}|{LETTRE_ACCENT})({LETTRE}|{LETTRE_ACCENT}|{CHIFFRE}|_)*

/* Autre caractère non ASCII : un octet de tête UTF-8 suivi de ses octets de suite */
CAR_UTF8        [\xC0-\xFF][\x80-\xBF]*

%%

 /* ---------- Blancs et commentaires : reconnus puis ignorés ---------- */

[ \t\r]+                { /* espaces et tabulations ; \r : fin de ligne Windows */ }
\xC2\xA0                { /* espace insécable (texte copié d'un PDF) : traité comme un espace */ }
\n                      { /* fin de ligne : Flex incrémente yylineno */ }
"//".*                  { /* commentaire jusqu'à la fin de la ligne (décision D4) */ }
\xEF\xBB\xBF            { /* BOM UTF-8, ajouté en tête de fichier par certains éditeurs */ }

 /* ---------- Mots-clés : écrits avant la règle des identifiants ---------- */

"Algorithme"            { return ALGORITHME; }
"Variables"             { return VARIABLES; }
"Debut"|D\xC3\xA9but    { return DEBUT; }
"Fin"                   { return FIN; }
"Entier"                { return TYPE_ENTIER; }
"Reel"|R\xC3\xA9el      { return TYPE_REEL; }
"Lire"                  { return LIRE; }
"Ecrire"|\xC3\x89crire  { return ECRIRE; }

 /* ---------- Identifiants et constantes ---------- */

{IDENT}                 { return IDENTIFIANT; }
{REEL}                  { return REEL; }
{ENTIER}                { return ENTIER; }

 /* ---------- Opérateurs et séparateurs ---------- */

"<-"                    { return AFFECTATION; }
"+"                     { return PLUS; }
"-"                     { return MOINS; }
"*"                     { return FOIS; }
"/"                     { return DIVISE; }
";"                     { return PV; }
","                     { return VIRGULE; }
":"                     { return DEUX_POINTS; }
"("                     { return PAREN_OUVRANTE; }
")"                     { return PAREN_FERMANTE; }

 /* ---------- Lexèmes interdits (F02) : signalés, puis ignorés ----------
    On continue l'analyse après une erreur pour signaler toutes les erreurs
    lexicales du fichier en une seule exécution. */

{IDENT_INVALIDE}        { ERREUR_LEXICALE("identifiant invalide '%s' (un identifiant commence par une lettre)", yytext); }
{MOT_ACCENTUE}          { ERREUR_LEXICALE("identifiant invalide '%s' (lettres accentuees interdites)", yytext); }
{CHIFFRE}+"."           { ERREUR_LEXICALE("nombre reel mal forme '%s' (chiffre attendu apres le point)", yytext); }
"."{CHIFFRE}+           { ERREUR_LEXICALE("nombre reel mal forme '%s' (chiffre attendu avant le point)", yytext); }
\"[^\"\n]*\"            { ERREUR_LEXICALE("chaine de caracteres non autorisee %s", yytext); }
"="                     { ERREUR_LEXICALE("caractere interdit '=' (l'affectation s'ecrit <-)"); }
"<"                     { ERREUR_LEXICALE("caractere interdit '<' (l'affectation s'ecrit <-)"); }

{CAR_UTF8}              {
                            if (yyleng == 1)   /* octet isolé : fichier en Latin-1 ou Windows-1252 */
                                ERREUR_LEXICALE("octet 0x%02X invalide (le fichier doit etre enregistre en UTF-8)",
                                                (unsigned char) yytext[0]);
                            else
                                ERREUR_LEXICALE("caractere interdit '%s'", yytext);
                        }

.                       {
                            /* Dernière règle : tout caractère qui n'appartient pas à l'alphabet. */
                            unsigned char c = (unsigned char) yytext[0];
                            if (c >= 0x80)
                                ERREUR_LEXICALE("octet 0x%02X invalide (le fichier doit etre enregistre en UTF-8)", c);
                            else if (c < 32 || c == 127)
                                ERREUR_LEXICALE("caractere de controle interdit (code %d)", c);
                            else
                                ERREUR_LEXICALE("caractere interdit '%s'", yytext);
                        }

%%

/* Nom de chaque token pour le mode --tokens (démonstration de la semaine 1). */
static const char *nom_token(int token) {
    switch (token) {
        case ALGORITHME:     return "ALGORITHME";
        case VARIABLES:      return "VARIABLES";
        case DEBUT:          return "DEBUT";
        case FIN:            return "FIN";
        case TYPE_ENTIER:    return "TYPE_ENTIER";
        case TYPE_REEL:      return "TYPE_REEL";
        case LIRE:           return "LIRE";
        case ECRIRE:         return "ECRIRE";
        case IDENTIFIANT:    return "IDENTIFIANT";
        case ENTIER:         return "ENTIER";
        case REEL:           return "REEL";
        case AFFECTATION:    return "AFFECTATION";
        case PLUS:           return "PLUS";
        case MOINS:          return "MOINS";
        case FOIS:           return "FOIS";
        case DIVISE:         return "DIVISE";
        case PV:             return "PV";
        case VIRGULE:        return "VIRGULE";
        case DEUX_POINTS:    return "DEUX_POINTS";
        case PAREN_OUVRANTE: return "PAREN_OUVRANTE";
        case PAREN_FERMANTE: return "PAREN_FERMANTE";
        default:             return "INCONNU";
    }
}

/*
 * Mode --tokens : affiche chaque token au format "Ligne 1 : IDENTIFIANT(x)".
 * yytext contient le lexème reconnu par le dernier appel à yylex().
 * Retourne le nombre de tokens reconnus.
 */
int lister_tokens(void) {
    int token, nb = 0;
    while ((token = yylex()) != 0) {
        printf("Ligne %d : %s(%s)\n", yylineno, nom_token(token), yytext);
        nb++;
    }
    return nb;
}
