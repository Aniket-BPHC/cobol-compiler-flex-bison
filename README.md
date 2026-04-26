# COBOL Compiler using Flex and Bison

A compiler for a subset of COBOL implemented using Flex (lexer) and Bison (parser), with integrated three-address code (TAC) generation.

---

## Overview

This project implements a complete frontend pipeline for a simplified COBOL-like language:

- Lexical analysis using Flex  
- Parsing using Bison  
- Intermediate code generation (Three-Address Code)  

The compiler validates syntax and generates TAC for supported constructs including assignments, expressions, conditionals, loops, and procedure calls.

---

## Features

- Tokenization using Flex with accurate line tracking  
- Bison-based parser for COBOL grammar  
- Support for:
  - Variable declarations  
  - MOVE, COMPUTE, DISPLAY, ACCEPT  
  - IF / ELSE / END-IF  
  - PERFORM ... TIMES loops  
  - Procedure paragraphs  
- Three-address code (TAC) generation during parsing  
- Syntax error detection with line numbers  

---

## Intermediate Representation

Each instruction is emitted as TAC:

- Arithmetic: `t1 = a + b`  
- Conditional branching: `if cond == false goto L1`  
- Loop constructs using labels and jumps  
- Temporary variables (`t0, t1, ...`)  
- Labels (`L0, L1, ...`)  

---

## File Structure

```
.
├── lexer.l
├── parser.y
├── Makefile
├── valid.cbl
├── invalid.cbl
├── README.md
```

---

## Dependencies

- flex (>= 2.6)
- bison (>= 3.0)
- gcc

Install (Ubuntu/Debian):

```
sudo apt install flex bison gcc
```

---

## Build

```
make
```

This runs:
- bison on parser.y  
- flex on lexer.l  
- gcc to compile final executable  

---

## Run

### Valid program

```
./cobol_parser < valid.cbl
```

### Invalid program (error handling)

```
./cobol_parser < invalid.cbl
```

---

## Example Output

### Valid input
- Generates TAC instructions  
- Successfully parses program  

### Invalid input
- Reports syntax error with line number  
- Parsing terminates correctly  

---

## Key Concepts Implemented

- CFG-based parsing  
- Operator precedence handling  
- Shift/reduce conflict resolution (dangling else)  
- Mid-rule actions in Bison  
- Stack-based label management  
- Intermediate code generation  

---

## Learnings

- Building a compiler frontend using industry tools  
- Translating formal grammars into working parsers  
- Designing intermediate representations  
- Handling ambiguity and syntax errors  

---

## Notes

- This project focuses on a subset of COBOL  
- TAC is generated inline during parsing  
- Designed for correctness and clarity over full language coverage  
