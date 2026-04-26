%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "parser.tab.h"
%}

%option yylineno

REL_OP    <>|>=|<=|>|<
DIGIT     [0-9]
ALPHA     [A-Z]
ALNUM     {ALPHA}|{DIGIT}
DECIMAL   {DIGIT}+\.{DIGIT}+
NUMBER    {DIGIT}+
LEVEL     (0[1-9]|[1-4][0-9])
STRING    {ALPHA}{ALNUM}*(-{ALNUM}+)*
WS        [ \t\r\n]+

%%

"IDENTIFICATION DIVISION"  { return TOK_ID_DIV;   }
"PROGRAM-ID"               { return TOK_PROG_ID;  }
"DATA DIVISION"            { return TOK_DATA_DIV; }
"WORKING-STORAGE SECTION"  { return TOK_WS_SEC;   }
"PROCEDURE DIVISION"       { return TOK_PROC_DIV; }
"STOP RUN"                 { return TOK_STOP_RUN; }

"PIC"                      { return TOK_PIC;     }
"VALUE"                    { return TOK_VALUE;   }
"COMPUTE"                  { return TOK_COMPUTE; }
"MOVE"                     { return TOK_MOVE;    }
"CORRESPONDING"            { return TOK_CORR;    }
"TO"                       { return TOK_TO;      }
"IS"                       { return TOK_IS;      }
"NOT"                      { return TOK_NOT;     }
"AND"                      { return TOK_AND;     }
"OR"                       { return TOK_OR;      }

"IF"                       { return TOK_IF;      }
"THEN"                     { return TOK_THEN;    }
"ELSE"                     { return TOK_ELSE;    }
"END-IF"                   { return TOK_END_IF;  }

"PERFORM"                  { return TOK_PERFORM; }
"DISPLAY"                  { return TOK_DISPLAY; }
"ACCEPT"                   { return TOK_ACCEPT;  }
"TIMES"                    { return TOK_TIMES;   }

"SPACE"|"SPACES"           { yylval.str = strdup("SPACE");  return TOK_CONST_VAL; }
"ZERO"|"ZEROS"|"ZEROES"    { yylval.str = strdup("ZERO");   return TOK_CONST_VAL; }
"QUOTES"                   { yylval.str = strdup("QUOTES"); return TOK_CONST_VAL; }
"HIGH-VALUE"|"HIGH-VALUES" { yylval.str = strdup("HIGH");   return TOK_CONST_VAL; }
"LOW-VALUE"|"LOW-VALUES"   { yylval.str = strdup("LOW");    return TOK_CONST_VAL; }

"S"/"9"   { return TOK_PIC_S; }
"S"/"("   { return TOK_PIC_S; }
"V"/"9"   { return TOK_PIC_V; }
"V"/"("   { return TOK_PIC_V; }
"X"/"("   { return TOK_PIC_X; }
"A"/"("   { return TOK_PIC_A; }
"9"       { return TOK_PIC9;  }

{LEVEL}   { yylval.str = strdup(yytext); return TOK_LEVEL;   }
{DECIMAL} { yylval.str = strdup(yytext); return TOK_DECIMAL; }
{NUMBER}  { yylval.str = strdup(yytext); return TOK_NUMBER;  }

"'"[^']*"'"  { yylval.str = strndup(yytext+1, yyleng-2); return TOK_STRING_LIT; }

{STRING}  { yylval.str = strdup(yytext); return TOK_NAME; }

{REL_OP}  { yylval.str = strdup(yytext); return TOK_REL_OP; }
"="       { return TOK_EQ;     }
"+"       { return TOK_PLUS;   }
"-"       { return TOK_MINUS;  }
"*"       { return TOK_MUL;    }
"/"       { return TOK_DIV;    }
"("       { return TOK_LPAREN; }
")"       { return TOK_RPAREN; }
"."       { return TOK_DOT;    }

{WS}      { /* skip */ }
.         { fprintf(stderr, "Lexical error at line %d: unknown character '%s'\n",
                    yylineno, yytext); }

%%

int yywrap(void) { return 1; }
