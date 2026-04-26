%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* ═══════════════════════════════════════════════════
   Three-Address Code (TAC) infrastructure
   ═══════════════════════════════════════════════════ */
#define MAX_TAC   2048
#define MAX_NAME  128

typedef struct {
    char op[16];
    char arg1[MAX_NAME];
    char arg2[MAX_NAME];
    char result[MAX_NAME];
} TAC;

static TAC  tac_code[MAX_TAC];
static int  tac_count  = 0;
static int  temp_count = 0;
static int  lbl_count  = 0;

/* Label stack – used to pass labels between mid-rule and closing actions */
#define STACK_SZ 64
static char *lbl_stack[STACK_SZ];
static int   lbl_top = 0;
static void  push_lbl(char *l) { lbl_stack[lbl_top++] = l; }
static char *pop_lbl(void)     { return lbl_stack[--lbl_top]; }

/* Emit one TAC quad */
static void emit(const char *op,
                 const char *a1, const char *a2, const char *res) {
    if (tac_count >= MAX_TAC) { fprintf(stderr, "TAC overflow\n"); exit(1); }
    TAC *t = &tac_code[tac_count++];
    strncpy(t->op,     op  ? op  : "",  15);
    strncpy(t->arg1,   a1  ? a1  : "", MAX_NAME-1);
    strncpy(t->arg2,   a2  ? a2  : "", MAX_NAME-1);
    strncpy(t->result, res ? res : "", MAX_NAME-1);
}

static void emit_label(const char *l) { emit("LABEL", "", "", l); }

static char *new_temp(void) {
    char *b = malloc(MAX_NAME);
    snprintf(b, MAX_NAME, "t%d", temp_count++);
    return b;
}
static char *new_label(void) {
    char *b = malloc(MAX_NAME);
    snprintf(b, MAX_NAME, "L%d", lbl_count++);
    return b;
}

/* Pretty-print TAC */
static void print_tac(void) {
    printf("\n=== Three-Address Code ===\n");
    for (int i = 0; i < tac_count; i++) {
        TAC *t = &tac_code[i];
        if      (!strcmp(t->op, "LABEL"))    printf("%s:\n",                         t->result);
        else if (!strcmp(t->op, "GOTO"))     printf("\tgoto %s\n",                   t->result);
        else if (!strcmp(t->op, "IF_FALSE")) printf("\tif %s == false goto %s\n",    t->arg1, t->result);
        else if (!strcmp(t->op, "CALL"))     printf("\tcall %s\n",                   t->arg1);
        else if (!strcmp(t->op, "DISPLAY"))  printf("\tdisplay %s\n",                t->arg1);
        else if (!strcmp(t->op, "ACCEPT"))   printf("\taccept %s\n",                 t->result);
        else if (!strcmp(t->op, "ASSIGN"))   printf("\t%s = %s\n",                   t->result, t->arg1);
        else if (!strcmp(t->op, "NEG"))      printf("\t%s = -%s\n",                  t->result, t->arg1);
        else if (!strcmp(t->op, "NOT"))      printf("\t%s = NOT %s\n",               t->result, t->arg1);
        else if (!strcmp(t->op, "STOP"))     printf("\tstop\n");
        else                                 printf("\t%s = %s %s %s\n",
                                                    t->result, t->arg1, t->op, t->arg2);
    }
    printf("==========================\n");
}

extern int  yylex(void);
extern int  yylineno;
void yyerror(const char *msg) {
    fprintf(stderr, "Syntax error at line %d: %s\n", yylineno, msg);
}
%}

/* ── Value type ── */
%union { char *str; }

/* ── Tokens without semantic value ── */
%token TOK_ID_DIV TOK_PROG_ID TOK_DATA_DIV TOK_WS_SEC TOK_PROC_DIV TOK_STOP_RUN
%token TOK_PIC TOK_VALUE TOK_COMPUTE TOK_MOVE TOK_CORR TOK_TO
%token TOK_IS TOK_NOT TOK_AND TOK_OR
%token TOK_IF TOK_THEN TOK_ELSE TOK_END_IF
%token TOK_PERFORM TOK_DISPLAY TOK_ACCEPT TOK_TIMES
%token TOK_PIC9 TOK_PIC_V TOK_PIC_S TOK_PIC_X TOK_PIC_A
%token TOK_EQ TOK_PLUS TOK_MINUS TOK_MUL TOK_DIV
%token TOK_LPAREN TOK_RPAREN TOK_DOT

/* ── Tokens with semantic value ── */
%token <str> TOK_LEVEL TOK_DECIMAL TOK_NUMBER TOK_STRING_LIT
%token <str> TOK_NAME TOK_CONST_VAL TOK_REL_OP

/* ── Non-terminal types ── */
%type <str> arith_expr mul_expr unary_expr primary_expr
%type <str> logical_expr and_expr not_expr relational_expr
%type <str> source variable_name constant any_number
%type <str> if_condition

/* ── Arithmetic operator precedence ── */
%left  TOK_PLUS TOK_MINUS
%left  TOK_MUL  TOK_DIV

%%

/* ══════════════════════════════════════════════════
   Program
   ══════════════════════════════════════════════════ */
program
    : id_division data_division proc_division
        { print_tac(); }
    ;

/* ── Identification Division ── */
id_division
    : TOK_ID_DIV TOK_DOT TOK_PROG_ID TOK_NAME TOK_DOT
        { free($4); }
    | TOK_ID_DIV TOK_DOT TOK_PROG_ID TOK_DOT TOK_NAME TOK_DOT
        { free($5); }
    ;

/* ── Data Division ── */
data_division
    : TOK_DATA_DIV TOK_DOT TOK_WS_SEC TOK_DOT var_decl_list
    | TOK_DATA_DIV TOK_DOT TOK_WS_SEC TOK_DOT
    ;

var_decl_list
    : var_declaration
    | var_decl_list var_declaration
    ;

/* A group item (01 PERSON.) followed by elementary 05 fields */
var_declaration
    : TOK_LEVEL TOK_NAME TOK_DOT var_field_list
        { free($1); free($2); }
    | low_level_decl
    ;

var_field_list
    : low_level_decl
    | var_field_list low_level_decl
    ;

low_level_decl
    : TOK_LEVEL TOK_NAME pic_clause TOK_DOT
        { free($1); free($2); }
    | TOK_LEVEL TOK_NAME pic_clause TOK_VALUE constant TOK_DOT
        { free($1); free($2); free($5); }
    | TOK_LEVEL TOK_NAME pic_clause TOK_VALUE TOK_STRING_LIT TOK_DOT
        { free($1); free($2); free($5); }
    ;

pic_clause : TOK_PIC pic_type ;

pic_type
    : TOK_PIC_S TOK_PIC9 TOK_LPAREN any_number TOK_RPAREN
      TOK_PIC_V TOK_PIC9 TOK_LPAREN any_number TOK_RPAREN
        { free($4); free($9); }
    | TOK_PIC9 TOK_LPAREN any_number TOK_RPAREN
      TOK_PIC_V TOK_PIC9 TOK_LPAREN any_number TOK_RPAREN
        { free($3); free($8); }
    | TOK_PIC_S TOK_PIC9 TOK_LPAREN any_number TOK_RPAREN
        { free($4); }
    | TOK_PIC9 TOK_LPAREN any_number TOK_RPAREN
        { free($3); }
    | TOK_PIC_X TOK_LPAREN any_number TOK_RPAREN
        { free($3); }
    | TOK_PIC_A TOK_LPAREN any_number TOK_RPAREN
        { free($3); }
    | TOK_PIC9 pic9_list
    ;

pic9_list
    : TOK_PIC9
    | pic9_list TOK_PIC9
    ;

/* ── Procedure Division ── */
proc_division
    : TOK_PROC_DIV TOK_DOT stmt_list TOK_STOP_RUN TOK_DOT proc_list
        { emit("STOP", "", "", ""); }
    | TOK_PROC_DIV TOK_DOT stmt_list TOK_STOP_RUN TOK_DOT
        { emit("STOP", "", "", ""); }
    | TOK_PROC_DIV TOK_DOT TOK_STOP_RUN TOK_DOT
        { emit("STOP", "", "", ""); }
    ;

proc_list
    : procedure
    | proc_list procedure
    ;

/*  A procedure paragraph:  LABEL. <stmts>
    Note: label is emitted BEFORE the body so jumps land correctly.   */
procedure
    : TOK_NAME TOK_DOT
        { emit_label($1); free($1); }
      stmt_list
    ;

stmt_list
    : stmt
    | stmt_list stmt
    ;

stmt
    : move_stmt
    | compute_stmt
    | display_stmt
    | accept_stmt
    | conditional_stmt
    | loop_stmt
    | perform_call_stmt
    ;

/* ── MOVE [CORRESPONDING] src TO dst. ── */
move_stmt
    : TOK_MOVE source TOK_TO variable_name TOK_DOT
        { emit("ASSIGN", $2, "", $4); free($2); free($4); }
    | TOK_MOVE TOK_CORR source TOK_TO variable_name TOK_DOT
        { emit("ASSIGN", $3, "", $5); free($3); free($5); }
    ;

/* ── COMPUTE var = expr. ── */
compute_stmt
    : TOK_COMPUTE variable_name TOK_EQ arith_expr TOK_DOT
        { emit("ASSIGN", $4, "", $2); free($2); free($4); }
    ;

/* ── DISPLAY src. ── */
display_stmt
    : TOK_DISPLAY source TOK_DOT
        { emit("DISPLAY", $2, "", ""); free($2); }
    ;

/* ── ACCEPT dst. ── */
accept_stmt
    : TOK_ACCEPT variable_name TOK_DOT
        { emit("ACCEPT", "", "", $2); free($2); }
    ;

/* ── PERFORM proc. (simple call) ── */
perform_call_stmt
    : TOK_PERFORM TOK_NAME TOK_DOT
        { emit("CALL", $2, "", ""); free($2); }
    ;

/* ══════════════════════════════════════════════════
   Conditional Statement

   Strategy: use a dedicated non-terminal `if_condition`
   as a mid-rule marker.  It evaluates the logical expr,
   emits IF_FALSE to a new label, pushes that label onto
   the stack, and returns the condition temp so the parent
   rule still has access to it (not actually needed after
   the emit, but keeps things tidy).

   IF cond THEN body .
   IF cond THEN body ELSE body END-IF .
   ══════════════════════════════════════════════════ */

if_condition
    : logical_expr TOK_THEN
        {
            char *else_lbl = new_label();
            emit("IF_FALSE", $1, "", else_lbl);
            push_lbl(else_lbl);         /* consumed in closing action */
            free($1);
            $$ = strdup(else_lbl);      /* not really used downstream */
        }
    ;

conditional_stmt
    /* IF cond THEN stmts .  (no ELSE) */
    : TOK_IF if_condition stmt_list TOK_DOT
        {
            char *lbl = pop_lbl();
            emit_label(lbl);
            free(lbl); free($2);
        }

    /* IF cond THEN stmts ELSE stmts END-IF . */
    | TOK_IF if_condition stmt_list TOK_ELSE
        {
            /* jump over ELSE branch, then plant the ELSE label */
            char *done_lbl = new_label();
            emit("GOTO", "", "", done_lbl);
            char *else_lbl = pop_lbl();
            emit_label(else_lbl);
            free(else_lbl);
            push_lbl(done_lbl);         /* consumed after ELSE body */
        }
      stmt_list TOK_END_IF TOK_DOT
        {
            char *done_lbl = pop_lbl();
            emit_label(done_lbl);
            free(done_lbl); free($2);
        }
    ;

/* ══════════════════════════════════════════════════
   Loop Statement   PERFORM proc N TIMES .

   TAC layout:
       ctr = N
   L_start:
       t  = (ctr <= 0)
       if t == false goto L_start_body   <- enter body when ctr > 0
       goto L_end
   L_start_body:
       call proc
       ctr = ctr - 1
       goto L_start
   L_end:

   Simpler equivalent (what we emit):
       ctr = N
   L_start:
       if ctr <= 0  → goto L_end
       call proc
       ctr = ctr - 1
       goto L_start
   L_end:
   ══════════════════════════════════════════════════ */
loop_stmt
    : TOK_PERFORM TOK_NAME any_number TOK_TIMES TOK_DOT
        {
            char *ctr       = new_temp();
            char *cond_tmp  = new_temp();
            char *start_lbl = new_label();
            char *end_lbl   = new_label();

            emit("ASSIGN", $3, "", ctr);          /* ctr = N          */
            emit_label(start_lbl);                 /* L_start:         */
            emit("<=", ctr, "0", cond_tmp);        /* cond = ctr <= 0  */
            emit("IF_FALSE", cond_tmp, "", end_lbl);
            /* NOTE: we want "if cond TRUE goto end"; swap to IF_TRUE:  */
            /* Rewrite last instruction's op to IF_TRUE so print logic
               reads naturally – OR just change condition sense:
               We emit  cond = (ctr <= 0)  then  if cond==false goto end
               means "if ctr > 0, skip end → enter body". That is WRONG.
               We need: if ctr <= 0, exit. So: if cond==true goto end.  */
            /* Fix: replace the last IF_FALSE with a direct GT check.   */
            tac_count--;                           /* undo IF_FALSE     */
            free(cond_tmp);
            cond_tmp = new_temp();
            emit(">", ctr, "0", cond_tmp);         /* cond = ctr > 0   */
            emit("IF_FALSE", cond_tmp, "", end_lbl);/* if NOT(ctr>0) exit */

            emit("CALL", $2, "", "");              /* call proc        */
            emit("-", ctr, "1", ctr);              /* ctr = ctr - 1    */
            emit("GOTO", "", "", start_lbl);       /* goto L_start     */
            emit_label(end_lbl);                   /* L_end:           */

            free($2); free($3);
            free(ctr); free(cond_tmp);
            free(start_lbl); free(end_lbl);
        }
    ;

/* ══════════════════════════════════════════════════
   Arithmetic Expressions  (left-assoc, * / > + -)
   ══════════════════════════════════════════════════ */
arith_expr
    : mul_expr
        { $$ = $1; }
    | arith_expr TOK_PLUS mul_expr
        { char *t = new_temp(); emit("+", $1, $3, t); free($1); free($3); $$ = t; }
    | arith_expr TOK_MINUS mul_expr
        { char *t = new_temp(); emit("-", $1, $3, t); free($1); free($3); $$ = t; }
    ;

mul_expr
    : unary_expr
        { $$ = $1; }
    | mul_expr TOK_MUL unary_expr
        { char *t = new_temp(); emit("*", $1, $3, t); free($1); free($3); $$ = t; }
    | mul_expr TOK_DIV unary_expr
        { char *t = new_temp(); emit("/", $1, $3, t); free($1); free($3); $$ = t; }
    ;

unary_expr
    : primary_expr
        { $$ = $1; }
    | TOK_MINUS primary_expr
        { char *t = new_temp(); emit("NEG", $2, "", t); free($2); $$ = t; }
    ;

primary_expr
    : variable_name                              { $$ = $1; }
    | constant                                   { $$ = $1; }
    | TOK_LPAREN arith_expr TOK_RPAREN           { $$ = $2; }
    ;

/* ══════════════════════════════════════════════════
   Relational Expressions
   Handles:  var IS <op> var
             var IS NOT <op> var
             var IS = var
             var IS NOT = var
   ══════════════════════════════════════════════════ */
relational_expr
    : variable_name TOK_IS TOK_REL_OP variable_name
        {
            char *t = new_temp();
            emit($3, $1, $4, t);
            free($1); free($3); free($4);
            $$ = t;
        }
    | variable_name TOK_IS TOK_NOT TOK_REL_OP variable_name
        {
            char *tmp = new_temp(); char *t = new_temp();
            emit($4, $1, $5, tmp);
            emit("NOT", tmp, "", t);
            free($1); free($4); free($5); free(tmp);
            $$ = t;
        }
    | variable_name TOK_IS TOK_EQ variable_name
        {
            char *t = new_temp();
            emit("==", $1, $4, t);
            free($1); free($4);
            $$ = t;
        }
    | variable_name TOK_IS TOK_NOT TOK_EQ variable_name
        {
            char *tmp = new_temp(); char *t = new_temp();
            emit("==", $1, $5, tmp);
            emit("NOT", tmp, "", t);
            free($1); free($5); free(tmp);
            $$ = t;
        }
    ;

/* ══════════════════════════════════════════════════
   Logical Expressions   (OR < AND < NOT < atom)
   ══════════════════════════════════════════════════ */
logical_expr
    : and_expr
        { $$ = $1; }
    | logical_expr TOK_OR and_expr
        { char *t = new_temp(); emit("OR", $1, $3, t); free($1); free($3); $$ = t; }
    ;

and_expr
    : not_expr
        { $$ = $1; }
    | and_expr TOK_AND not_expr
        { char *t = new_temp(); emit("AND", $1, $3, t); free($1); free($3); $$ = t; }
    ;

not_expr
    : relational_expr
        { $$ = $1; }
    | TOK_NOT relational_expr
        { char *t = new_temp(); emit("NOT", $2, "", t); free($2); $$ = t; }
    | TOK_NOT TOK_LPAREN logical_expr TOK_RPAREN
        { char *t = new_temp(); emit("NOT", $3, "", t); free($3); $$ = t; }
    | TOK_LPAREN logical_expr TOK_RPAREN
        { $$ = $2; }
    ;

/* ══════════════════════════════════════════════════
   Terminal helpers
   ══════════════════════════════════════════════════ */
source
    : TOK_STRING_LIT   { $$ = $1; }
    | constant         { $$ = $1; }
    | variable_name    { $$ = $1; }
    ;

variable_name
    : TOK_NAME         { $$ = $1; }
    ;

/* TOK_LEVEL matches things like 01, 05, 10 that are also valid numbers */
constant
    : TOK_NUMBER       { $$ = $1; }
    | TOK_LEVEL        { $$ = $1; }
    | TOK_DECIMAL      { $$ = $1; }
    | TOK_CONST_VAL    { $$ = $1; }
    ;

any_number
    : TOK_NUMBER       { $$ = $1; }
    | TOK_LEVEL        { $$ = $1; }
    ;

%%

int main(void) {
    printf("=== COBOL Subset Parser + TAC Generator (Phase 2) ===\n");
    int r = yyparse();
    if (r == 0) printf("\nParsing successful.\n");
    else        printf("\nParsing failed.\n");
    return r;
}
