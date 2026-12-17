# Makefile du mini-compilateur INF325 (Projet 1)
# Les lignes de commande des regles commencent par une TABULATION.
#
#   make            compile ./compilateur (fichiers generes dans build/)
#   make test       compile si besoin puis lance tous les tests
#   make demo       rejoue les demonstrations des semaines 1, 2 et 3
#   make conflits   mesure les conflits de la grammaire ambigue (rapport S2)
#   make memcheck   relance les tests avec AddressSanitizer (fuites, debordements)
#   make docs       regenere les rapports (voir docs/sources/)
#   make clean      supprime les fichiers generes

CC       = gcc
CFLAGS   = -Wall -Wextra -g
CPPFLAGS = -Isrc -Ibuild
BISON    = bison
FLEX     = flex
SANITIZE = -fsanitize=address,undefined -fno-omit-frame-pointer

SRC   = src
BUILD = build

all: compilateur

$(BUILD):
	mkdir -p $(BUILD)

# Bison produit parser.tab.c, parser.tab.h (tokens partages avec Flex) et parser.output
$(BUILD)/parser.tab.c: $(SRC)/parser.y | $(BUILD)
	$(BISON) -d -v -Wall -o $@ $<

$(BUILD)/parser.tab.h: $(BUILD)/parser.tab.c ;

$(BUILD)/lex.yy.c: $(SRC)/lexer.l $(BUILD)/parser.tab.h | $(BUILD)
	$(FLEX) -o $@ $<

compilateur: $(BUILD)/parser.tab.c $(BUILD)/lex.yy.c $(SRC)/symbol_table.c $(SRC)/symbol_table.h
	$(CC) $(CFLAGS) $(CPPFLAGS) -o $@ $(BUILD)/parser.tab.c $(BUILD)/lex.yy.c $(SRC)/symbol_table.c

test: compilateur
	bash tests/run_tests.sh

demo: compilateur
	bash demo.sh

conflits:
	bash docs/conflits/mesurer_conflits.sh

# Executable instrumente separe : ./compilateur n'est pas modifie
$(BUILD)/compilateur_asan: $(BUILD)/parser.tab.c $(BUILD)/lex.yy.c $(SRC)/symbol_table.c $(SRC)/symbol_table.h
	$(CC) $(CFLAGS) $(SANITIZE) $(CPPFLAGS) -o $@ $(BUILD)/parser.tab.c $(BUILD)/lex.yy.c $(SRC)/symbol_table.c

memcheck: $(BUILD)/compilateur_asan
	BIN=$(BUILD)/compilateur_asan bash tests/run_tests.sh -q

docs: compilateur
	python3 docs/sources/generer_docs.py

clean:
	rm -rf $(BUILD) compilateur

.PHONY: all test demo conflits memcheck docs clean
