/**
 * utils.h
 * Funções auxiliares comuns para o projeto APSP
 * 
 * Autores: Arthur Barbosa de Andrade e Luiz Felipe Xavier
 * Data: Novembro 2025
 */

#ifndef UTILS_H
#define UTILS_H

#include <stdio.h>
#include <stdlib.h>
#include <limits.h>
#include <time.h>

#define INF (INT_MAX / 2)

// Macro para acessar matriz como array 1D
#define IDX(i, j, n) ((i) * (n) + (j))

/**
 * Lê um grafo de um arquivo
 * Formato: primeira linha contém N (número de vértices)
 * Seguido de N linhas com N valores cada (matriz de adjacência)
 */
int* read_graph(const char* filename, int* n)
{
    FILE* file = fopen(filename, "r");
    if (!file)
    {
        fprintf(stderr, "Erro ao abrir arquivo: %s\n", filename);
        return NULL;
    }
    
    if (fscanf(file, "%d", n) != 1)
    {
        fprintf(stderr, "Erro ao ler número de vértices\n");
        fclose(file);
        return NULL;
    }
    
    int size = (*n) * (*n);
    int* graph = (int*)malloc(size * sizeof(int));
    if (!graph)
    {
        fprintf(stderr, "Erro ao alocar memória para o grafo\n");
        fclose(file);
        return NULL;
    }
    
    for (int i = 0; i < *n; i++)
        for (int j = 0; j < *n; j++)
        {
            char buffer[20];
            if (fscanf(file, "%s", buffer) != 1)
            {
                fprintf(stderr, "Erro ao ler elemento [%d][%d]\n", i, j);
                free(graph);
                fclose(file);
                return NULL;
            }
            
            // Verifica se é INF
            if (buffer[0] == 'I' || buffer[0] == 'i')
                graph[IDX(i, j, *n)] = INF;
            else
                graph[IDX(i, j, *n)] = atoi(buffer);
        }
    
    fclose(file);
    return graph;
}

/**
 * Escreve a matriz de distâncias em um arquivo
 */
void write_distances(const char* filename, const int* dist, int n)
{
    FILE* file = fopen(filename, "w");
    if (!file)
    {
        fprintf(stderr, "Erro ao criar arquivo: %s\n", filename);
        return;
    }
    
    fprintf(file, "%d\n", n);
    for (int i = 0; i < n; i++)
    {
        for (int j = 0; j < n; j++)
        {
            int val = dist[IDX(i, j, n)];
            if (val >= INF)
                fprintf(file, "INF");
            else
                fprintf(file, "%d", val);
            if (j < n - 1)
                fprintf(file, " ");
        }
        fprintf(file, "\n");
    }
    
    fclose(file);
}

/**
 * Imprime uma matriz (útil para debug com grafos pequenos)
 */
void print_matrix(const int* matrix, int n, const char* name)
{
    printf("\n%s:\n", name);
    for (int i = 0; i < n; i++)
    {
        for (int j = 0; j < n; j++)
        {
            int val = matrix[IDX(i, j, n)];
            if (val >= INF)
                printf("INF ");
            else
                printf("%3d ", val);
        }
        printf("\n");
    }
    printf("\n");
}

/**
 * Compara duas matrizes de distância (para validação)
 */
int compare_matrices(const int* mat1, const int* mat2, int n)
{
    for (int i = 0; i < n * n; i++)
        if (mat1[i] != mat2[i])
        {
            int row = i / n;
            int col = i % n;
            printf("Diferença encontrada em [%d][%d]: %d vs %d\n", 
                   row, col, mat1[i], mat2[i]);
            return 0;
        }
    return 1;
}

/**
 * Retorna o tempo atual em segundos (precisão de microssegundos)
 */
double get_time()
{
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return ts.tv_sec + ts.tv_nsec / 1e9;
}

#endif // UTILS_H