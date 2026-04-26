CC      = gcc
CFLAGS  = -Wall -Wno-unused-function

all: cobol_parser

cobol_parser: parser.tab.c parser.tab.h lex.yy.c
	$(CC) $(CFLAGS) -o cobol_parser parser.tab.c lex.yy.c -lfl

parser.tab.c parser.tab.h: parser.y
	bison -d parser.y

lex.yy.c: lexer.l parser.tab.h
	flex lexer.l

clean:
	rm -f cobol_parser parser.tab.c parser.tab.h lex.yy.c

test_valid:
	./cobol_parser < valid.cbl

test_invalid:
	./cobol_parser < invalid.cbl

.PHONY: all clean test_valid test_invalid
