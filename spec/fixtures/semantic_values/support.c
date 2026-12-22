#include <stdio.h>
#include <stdlib.h>
#include <ctype.h>
#include <string.h>
typedef struct SVNode {
  int n, count, shifts, reductions;
  char label[32];
  struct SVNode *children[2];
} SVNode;
typedef struct { int n; } SVBox;
static SVNode *number(int n) {
  SVNode *node = calloc(1, sizeof(SVNode));
  node->n = n; snprintf(node->label, sizeof(node->label), "%d", n); return node;
}
static SVNode *add(SVNode *left, SVNode *right) {
  SVNode *node = number(0); strcpy(node->label, "add");
  node->count=2; node->children[0]=left; node->children[1]=right; return node;
}
static void dump(SVNode *node) {
  if (!node->count) { printf("%s",node->label); return; }
  printf("(%s ",node->label); dump(node->children[0]); printf(" "); dump(node->children[1]); printf(")");
}
static void sv_shift(SVNode *seed, int bias) { seed->shifts++; }
static void sv_reduce(int length, SVNode *seed, int bias) { seed->reductions++; }
static const char *input;
static int position, errors;
