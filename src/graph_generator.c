/**
 * graph_generator.c
 * Gerador de grafos ponderados para testes do projeto APSP
 * 
 * Uso: ./graph_gen <num_vertices> <densidade> [seed]
 * Exemplo: ./graph_gen 1024 0.5 42
 * 
 * Autores: Arthur Barbosa de Andrade e Luiz Felipe Xavier
 * Data: Novembro 2025
 */

#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <limits.h>
#include <string.h>

#define INF (INT_MAX / 2)
#define MAX_WEIGHT 100

/**
 * Gera um grafo ponderado aleatório
 * n: número de vértices
 * density: densidade de arestas (0.0 a 1.0)
 * seed: semente para geração aleatória
 */
void generate_graph(int n, double density, unsigned int seed)
{
    srand(seed);
    
    // Imprime o número de vértices
    printf("%d\n", n);
    
    // Gera a matriz de adjacência
    for (int i = 0; i < n; i++)
    {
        for (int j = 0; j < n; j++)
        {
            int value;
            
            if (i == j)
                value = 0; // Diagonal: distância zero
            else
            {
                // Decide se haverá aresta baseado na densidade
                double rand_val = (double)rand() / RAND_MAX;
                
                if (rand_val < density)
                    // Gera peso aleatório entre 1 e MAX_WEIGHT
                    value = (rand() % MAX_WEIGHT) + 1;
                else
                    
                    value = INF; // Sem aresta
            }
            
            // Imprime valor
            if (value >= INF)
                printf("INF");
            else
                printf("%d", value);
            
            if (j < n - 1)
                printf(" ");
        }
        printf("\n");
    }
}

/**
 * Gera um grafo garantidamente conectado
 * Primeiro cria um caminho conectando todos os vértices,
 * depois adiciona arestas aleatórias conforme a densidade
 */
void generate_connected_graph(int n, double density, unsigned int seed)
{
    srand(seed);
    
    // Aloca matriz
    int* graph = (int*)malloc(n * n * sizeof(int));
    if (!graph) {
        fprintf(stderr, "Erro ao alocar memória\n");
        exit(1);
    }
    
    // Inicializa com INF
    for (int i = 0; i < n * n; i++)
        graph[i] = INF;
    
    // Diagonal zero
    for (int i = 0; i < n; i++)
        graph[i * n + i] = 0;
    
    // Cria um caminho conectando todos os vértices (garante conectividade)
    for (int i = 0; i < n - 1; i++)
    {
        int weight = (rand() % MAX_WEIGHT) + 1;
        graph[i * n + (i + 1)] = weight;
    
        weight = (rand() % MAX_WEIGHT) + 1;
        graph[(i + 1) * n + i] = weight;
    }
    
    // Fecha o ciclo
    int weight = (rand() % MAX_WEIGHT) + 1;
    graph[(n - 1) * n + 0] = weight;
    weight = (rand() % MAX_WEIGHT) + 1;
    graph[0 * n + (n - 1)] = weight;
    
    // Calcula quantas arestas adicionais são necessárias
    int edges_so_far = 2 * n;
    int max_edges = n * (n - 1);
    int target_edges = (int)(max_edges * density);
    int additional_edges = target_edges - edges_so_far;
    
    // Adiciona arestas aleatórias até atingir a densidade
    for (int e = 0; e < additional_edges && e < max_edges; e++)
    {
        int i, j;
        do
        {
            i = rand() % n;
            j = rand() % n;
        }
        while (i == j || graph[i * n + j] != INF);
        
        weight = (rand() % MAX_WEIGHT) + 1;
        graph[i * n + j] = weight;
    }
    
    // Imprime o grafo
    printf("%d\n", n);
    for (int i = 0; i < n; i++)
    {
        for (int j = 0; j < n; j++)
        {
            int value = graph[i * n + j];
            if (value >= INF)
                printf("INF");
            else
                printf("%d", value);

            if (j < n - 1)
                printf(" ");
        }
        printf("\n");
    }
    
    free(graph);
}

int main(int argc, char* argv[])
{
    if (argc < 3)
    {
        fprintf(stderr, "Uso: %s <num_vertices> <densidade> [seed] [--connected]\n", argv[0]);
        fprintf(stderr, "Exemplo: %s 1024 0.5 42 --connected\n", argv[0]);
        fprintf(stderr, "\nParâmetros:\n");
        fprintf(stderr, "  num_vertices: número de vértices (ex: 1024, 2048, 3072, 4096)\n");
        fprintf(stderr, "  densidade: densidade de arestas 0.0 a 1.0 (ex: 0.25, 0.5, 0.75)\n");
        fprintf(stderr, "  seed: semente para geração aleatória (opcional, padrão: time(NULL))\n");
        fprintf(stderr, "  --connected: gera grafo garantidamente conectado (opcional)\n");
        return 1;
    }
    
    int n = atoi(argv[1]);
    double density = atof(argv[2]);
    unsigned int seed = (argc >= 4 && argv[3][0] != '-') ? atoi(argv[3]) : time(NULL);
    int connected = 0;
    
    // Verifica se foi solicitado grafo conectado
    for (int i = 3; i < argc; i++)
        if (strcmp(argv[i], "--connected") == 0)
        {
            connected = 1;
            break;
        }
    
    // Validação de entrada
    if (n < 2)
    {
        fprintf(stderr, "Erro: número de vértices deve ser >= 2\n");
        return 1;
    }
    
    if (density < 0.0 || density > 1.0)
    {
        fprintf(stderr, "Erro: densidade deve estar entre 0.0 e 1.0\n");
        return 1;
    }
    
    fprintf(stderr, "Gerando grafo com %d vértices e densidade %.2f (seed: %u)%s\n", 
            n, density, seed, connected ? " [CONECTADO]" : "");
    
    // Gera o grafo
    if (connected)
        generate_connected_graph(n, density, seed);
    else
        generate_graph(n, density, seed);
    
    fprintf(stderr, "Grafo gerado com sucesso!\n");
    
    return 0;
}