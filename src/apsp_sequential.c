/**
 * apsp_sequential.c
 * Implementação sequencial do algoritmo Floyd-Warshall para APSP
 * 
 * Uso: ./apsp_seq <arquivo_entrada> [arquivo_saida]
 * Exemplo: ./apsp_seq grafo.txt distancias.txt
 * 
 * Autores: Arthur Barbosa de Andrade e Luiz Felipe Xavier
 * Data: Novembro 2025
 */

#include "utils.h"
#include <string.h>

/**
 * Algoritmo Floyd-Warshall sequencial
 * Calcula todos os pares de caminhos mínimos
 * 
 * Complexidade: O(n³)
 */
void floyd_warshall_sequential(int* dist, int n)
{
    for (int k = 0; k < n; k++)
    {
        for (int i = 0; i < n; i++)
            for (int j = 0; j < n; j++)
            {
                int idx_ij = IDX(i, j, n);
                int idx_ik = IDX(i, k, n);
                int idx_kj = IDX(k, j, n);
                
                // Verificando se caminhos existem (overflow)
                if (dist[idx_ik] < INF && dist[idx_kj] < INF)
                {
                    int new_dist = dist[idx_ik] + dist[idx_kj];
                    if (new_dist < dist[idx_ij])
                        dist[idx_ij] = new_dist;
                }
            }
        
        // Progresso (pensando em usar só em grafos grandes)
        if (n > 1000 && (k + 1) % (n / 10) == 0)
            fprintf(stderr, "Progresso: %.0f%%\n", ((k + 1) * 100.0) / n);
    }
}

/**
 * Versão otimizada com melhor localidade de cache
 */
void floyd_warshall_optimized(int* dist, int n)
{
    for (int k = 0; k < n; k++)
    {
        for (int i = 0; i < n; i++)
        {
            int dist_ik = dist[IDX(i, k, n)];
            
            if (dist_ik >= INF) continue;
            
            for (int j = 0; j < n; j++)
            {
                int dist_kj = dist[IDX(k, j, n)];
                
                if (dist_kj < INF)
                {
                    int idx_ij = IDX(i, j, n);
                    int new_dist = dist_ik + dist_kj;
                    
                    if (new_dist < dist[idx_ij])
                        dist[idx_ij] = new_dist;
                }
            }
        }
        
        // Progresso
        if (n > 1000 && (k + 1) % (n / 10) == 0)
            fprintf(stderr, "Progresso: %.0f%%\n", ((k + 1) * 100.0) / n);
    }
}

int main(int argc, char* argv[])
{
    if (argc < 2)
    {
        fprintf(stderr, "Uso: %s <arquivo_entrada> [arquivo_saida] [--debug]\n", argv[0]);
        fprintf(stderr, "Exemplo: %s grafo.txt distancias.txt\n", argv[0]);
        return 1;
    }
    
    const char* input_file = argv[1];
    const char* output_file = (argc >= 3 && argv[2][0] != '-') ? argv[2] : NULL;
    int debug = 0;
    
    // Verifica flag de debug
    for (int i = 2; i < argc; i++)
        if (strcmp(argv[i], "--debug") == 0)
            debug = 1;
    
    fprintf(stderr, "=== Floyd-Warshall Sequencial ===\n");
    fprintf(stderr, "Arquivo de entrada: %s\n", input_file);
    
    // Lê o grafo
    int n;
    int* graph = read_graph(input_file, &n);
    if (!graph)
        return 1;
    
    fprintf(stderr, "Grafo carregado: %d vértices (%d elementos)\n", n, n * n);
    
    // Aloca matriz de distâncias
    int size = n * n;
    int* dist = (int*)malloc(size * sizeof(int));
    if (!dist)
    {
        fprintf(stderr, "Erro ao alocar memória para matriz de distâncias\n");
        free(graph);
        return 1;
    }
    
    // Copia grafo para matriz de distâncias
    memcpy(dist, graph, size * sizeof(int));
    free(graph);
    
    // Debug: imprime matriz inicial (apenas para grafos pequenos)
    if (debug && n <= 16)
        print_matrix(dist, n, "Matriz de Adjacência Inicial");
    
    // Executa Floyd-Warshall e mede o tempo
    fprintf(stderr, "Executando Floyd-Warshall...\n");
    double start_time = get_time();
    
    // Usa versão otimizada
    floyd_warshall_optimized(dist, n);
    
    double end_time = get_time();
    double elapsed = end_time - start_time;
    
    fprintf(stderr, "Tempo de execução: %.6f segundos\n", elapsed);
    
    // Debug: imprime resultado (só pra grafos pequenos)
    if (debug && n <= 16)
        print_matrix(dist, n, "Matriz de Distâncias Mínimas");
    
    // Salva resultado
    if (output_file)
    {
        write_distances(output_file, dist, n);
        fprintf(stderr, "Resultado salvo em: %s\n", output_file);
    }
    
    // Imprime estatísticas
    fprintf(stderr, "\n=== Estatísticas ===\n");
    fprintf(stderr, "Número de vértices: %d\n", n);
    fprintf(stderr, "Operações realizadas: ~%lld\n", (long long)n * n * n);
    fprintf(stderr, "Tempo total: %.6f segundos\n", elapsed);
    fprintf(stderr, "Throughput: %.3f GOPS\n", (n * n * n * 2.0) / (elapsed * 1e9));
    
    // Imprime tempo no formato CSV para coleta de dados pelos scripts de experimentação
    printf("%d,%.6f\n", n, elapsed);
    fflush(stdout); 
    
    free(dist);
    
    return 0;
}