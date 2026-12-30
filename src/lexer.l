%{
/*
 * lexer.l - Analyse lexicale (Flex)
 *
 * Mini-compilateur INF325, Projet 1 : declarations et expressions arithmetiques.
 * Transforme le texte .algo en tokens pour l'analyseur syntaxique (parser.y).
 * Pour chaque token : code du token (parser.tab.h), valeur dans yylval,
 * ligne dans yylloc. Les erreurs lexicales sont memorisees (diag) et le
 * lexeme fautif est ignore : l'analyse continue jusqu'a la fin du fichier.
 *
 * Ce fichier ne contient que des caracteres ASCII : les lettres accentuees
 * sont ecrites avec les octets de leur codage UTF-8 en octal (e = \303\251).
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>
#include "symbol_table.h"
#include "parser.tab.h"

int mode_tokens = 0;     /* 1 avec l'option --tokens : chaque token est affiche */
int ligne_prec  = 1;     /* ligne du token renvoye avant le dernier */
int ligne_der   = 1;     /* ligne du dernier token renvoye */
int nb_tokens   = 0;     /* nombre de tokens renvoyes */
static char dernier_car = '\n';   /* dernier caractere lu, pour compter les lignes */

const char *nom_token(int code);
int nb_lignes(void);
static int  tok(int code);
static void erreur_lex(const char *fmt, ...) FORMAT_PRINTF(1, 2);
static int  utf8_valide(const char *s, int n);

/* Executee avant chaque action : position du token et dernier caractere lu */
#define YY_USER_ACTION \
    yylloc.first_line = yylloc.last_line = yylineno; \
    if (yyleng > 0) dernier_car = yytext[yyleng - 1];
%}

%option noyywrap yylineno nounput noinput 8bit

 /* Etat du tout debut du fichier : sert a ignorer une marque BOM */
%x VERIF_BOM

CHIFFRE    [0-9]
LETTRE     [a-zA-Z]
ID         {LETTRE}({LETTRE}|{CHIFFRE}|_)*
 /* Lettres accentuees en UTF-8 : A grave a y trema (sauf multiplication et division), oe */
ACCENT     \303[\200-\226\230-\266\270-\277]|\305[\222\223]
MOT_ACCENT ({LETTRE}|{CHIFFRE}|_|{ACCENT})*{ACCENT}({LETTRE}|{CHIFFRE}|_|{ACCENT})*
 /* Autre caractere non ASCII : octet de tete suivi de ses octets de suite */
CAR_UTF8   [\300-\377][\200-\277]*

%%
%{
    /* Au premier appel de yylex(), on regarde si le fichier commence par la
       marque BOM UTF-8 (octets EF BB BF) que certains editeurs Windows ajoutent */
    static int premier_appel = 1;
    if (premier_appel) {
        premier_appel = 0;
        BEGIN(VERIF_BOM);
    }
%}
<VERIF_BOM>\357\273\277   { BEGIN(INITIAL); /* marque BOM ignoree */ }
<VERIF_BOM>(.|\n)         { yyless(0); BEGIN(INITIAL); /* pas de BOM : on relit ce caractere */ }

([ \t\r]|\302\240)+       { /* blancs ignores : \r des fins de ligne Windows (CRLF),
                               espace insecable d'un texte copie depuis un PDF ou Word */ }
\n                        { /* saut de ligne : yylineno est incremente par Flex */ }
"//".*                    { /* commentaire jusqu'a la fin de la ligne */ }

 /* Mots-cles : places avant {ID} et {MOT_ACCENT}, ils l'emportent a longueur egale.
    Debut, Reel et Ecrire s'ecrivent aussi avec leur accent : Début, Réel, Écrire. */
"Algorithme"              { return tok(ALGORITHME); }
"Variables"               { return tok(VARIABLES); }
"Debut"|D\303\251but      { return tok(DEBUT); }
"Fin"                     { return tok(FIN); }
"Lire"                    { return tok(LIRE); }
"Ecrire"|\303\211crire    { return tok(ECRIRE); }
"Entier"                  { return tok(TYPE_ENTIER); }
"Reel"|R\303\251el        { return tok(TYPE_REEL); }

 /* Constantes, identifiants et chaines */
{CHIFFRE}+"."{CHIFFRE}+   { yylval.reel = strtod(yytext, NULL); return tok(REEL); }
{CHIFFRE}+                { yylval.entier = strtol(yytext, NULL, 10); return tok(ENTIER); }
{ID}                      { yylval.chaine = dupliquer(yytext); return tok(IDENTIFIANT); }
\"[^\"\r\n]*\"            { return tok(CHAINE); }

 /* Operateurs et separateurs */
"<-"                      { return tok(AFFECTATION); }
"+"                       { return tok(PLUS); }
"-"                       { return tok(MOINS); }
"*"                       { return tok(FOIS); }
"/"                       { return tok(DIV); }
"("                       { return tok(PAREN_OUVRANTE); }
")"                       { return tok(PAREN_FERMANTE); }
":"                       { return tok(DEUX_POINTS); }
","                       { return tok(VIRGULE); }
";"                       { return tok(POINT_VIRGULE); }

 /* Lexemes interdits (la plus longue correspondance les prefere aux regles valides) */
{CHIFFRE}+"."             { erreur_lex("reel mal forme '%s' : chiffre attendu apres le point.", yytext); }
"."{CHIFFRE}+             { erreur_lex("reel mal forme '%s' : chiffre attendu avant le point.", yytext); }
{CHIFFRE}+{ID}            { erreur_lex("identifiant invalide '%s' : un identifiant commence par une lettre.", yytext); }
{MOT_ACCENT}              { erreur_lex("identifiant invalide '%s' : lettres accentuees interdites "
                                       "hors commentaires et chaines.", yytext); }
\"[^\"\r\n]*              { erreur_lex("chaine non fermee '%s' : guillemet fermant attendu sur la meme ligne.", yytext); }
{CAR_UTF8}                { if (utf8_valide(yytext, yyleng))
                                erreur_lex("caractere interdit '%s'.", yytext);
                            else   /* fichier enregistre en ANSI (Latin-1) sous Windows */
                                erreur_lex("octet 0x%02X invalide : le fichier doit etre enregistre en UTF-8.",
                                           (unsigned char) yytext[0]); }
.                         { unsigned char c = (unsigned char) yytext[0];
                            if (c >= 0x80)
                                erreur_lex("octet 0x%02X invalide : le fichier doit etre enregistre en UTF-8.", c);
                            else if (c < 32 || c == 127)
                                erreur_lex("caractere de controle interdit (code %d).", c);
                            else
                                erreur_lex("caractere interdit '%s'.", yytext); }

<<EOF>>                   { ligne_prec = ligne_der; ligne_der = yylineno; yyterminate(); }
%%

/* Renvoie le token au parser ; en mode --tokens, l'affiche aussi */
static int tok(int code) {
    ligne_prec = ligne_der;
    ligne_der  = yylineno;
    nb_tokens++;
    if (mode_tokens)
        printf("Ligne %d : %s(%s)\n", yylineno, nom_token(code), yytext);
    return code;
}

/* Memorise une erreur lexicale a la ligne courante (et l'affiche en mode --tokens) */
static void erreur_lex(const char *fmt, ...) {
    char message[400];
    va_list args;
    va_start(args, fmt);
    vsnprintf(message, sizeof message, fmt, args);
    va_end(args);
    if (mode_tokens)
        printf("Ligne %d : ERREUR LEXICALE : %s\n", yylineno, message);
    diag(D_LEX, yylineno, "%s", message);
}

/* 1 si les n octets forment un seul caractere UTF-8 bien construit */
static int utf8_valide(const char *s, int n) {
    unsigned char c = (unsigned char) s[0];
    int attendu = (c >= 0xF0 && c <= 0xF4) ? 4 : (c >= 0xE0) ? 3 : (c >= 0xC2) ? 2 : 0;
    return attendu == n && c <= 0xF4;
}

/* Nombre de lignes du fichier, derniere ligne comprise meme sans '\n' final */
int nb_lignes(void) {
    return yylineno - 1 + (dernier_car != '\n' ? 1 : 0);
}

/* Nom affiche par le mode --tokens (table des tokens du cahier des charges) */
const char *nom_token(int code) {
    switch (code) {
        case IDENTIFIANT:    return "IDENTIFIANT";
        case ENTIER:         return "ENTIER";
        case REEL:           return "REEL";
        case CHAINE:         return "CHAINE";
        case ALGORITHME:     return "ALGORITHME";
        case VARIABLES:      return "VARIABLES";
        case DEBUT:          return "DEBUT";
        case FIN:            return "FIN";
        case LIRE:           return "LIRE";
        case ECRIRE:         return "ECRIRE";
        case TYPE_ENTIER:    return "TYPE_ENTIER";
        case TYPE_REEL:      return "TYPE_REEL";
        case AFFECTATION:    return "AFFECTATION";
        case PLUS:           return "PLUS";
        case MOINS:          return "MOINS";
        case FOIS:           return "FOIS";
        case DIV:            return "DIV";
        case PAREN_OUVRANTE: return "PAREN_OUVRANTE";
        case PAREN_FERMANTE: return "PAREN_FERMANTE";
        case DEUX_POINTS:    return "DEUX_POINTS";
        case VIRGULE:        return "VIRGULE";
        case POINT_VIRGULE:  return "POINT_VIRGULE";
        default:             return "INCONNU";
    }
}
