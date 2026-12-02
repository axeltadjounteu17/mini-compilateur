# Makefile du mini-compilateur INF 325, projet 1
#
#   make         construit l'exécutable ./compilateur
#   make test    construit, puis rejoue tous les tests de tests/
#   make clean   supprime les fichiers générés
#
# Les sources sont dans src/. Les fichiers générés par Bison et Flex vont
# dans build/, pour ne pas mélanger sources et fichiers produits.

CC      = gcc
CFLAGS  = -Wall -Wextra -std=c11 -D_POSIX_C_SOURCE=200809L -Isrc -Ibuild
BISON   = bison
FLEX    = flex
BUILD   = build
EXE     = compilateur

all: $(EXE)

# 1. Bison : parser.y -> parser.tab.c et parser.tab.h (option -d)
$(BUILD)/parser.tab.c: src/parser.y | $(BUILD)
	$(BISON) -d -Wall -o $@ $<

$(BUILD)/parser.tab.h: $(BUILD)/parser.tab.c

# 2. Flex : lexer.l -> lex.yy.c. lexer.l inclut parser.tab.h : Bison passe avant Flex.
$(BUILD)/lex.yy.c: src/lexer.l $(BUILD)/parser.tab.h | $(BUILD)
	$(FLEX) -o $@ $<

# 3. GCC : compilation des trois fichiers C et édition de liens
$(EXE): $(BUILD)/parser.tab.c $(BUILD)/lex.yy.c src/symbol_table.c src/symbol_table.h
	$(CC) $(CFLAGS) -o $@ $(BUILD)/parser.tab.c $(BUILD)/lex.yy.c src/symbol_table.c

$(BUILD):
	mkdir -p $(BUILD)

test: $(EXE)
	@bash tests/lancer_tests.sh

clean:
	rm -rf $(BUILD) $(EXE)

.PHONY: all test clean
