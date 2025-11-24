/**
 * apsp_cuda.cu
 * Implementação paralela em CUDA do algoritmo Floyd-Warshall para APSP
 * 
 * Uso: ./apsp_cuda <arquivo_entrada> [arquivo_saida]
 * Exemplo: ./apsp_cuda grafo.txt distancias.txt
 * 
 * Autores: Arthur Barbosa de Andrade e Luiz Felipe Xavier
 * Data: Novembro 2025
 */

#include "utils.h"
#include <cuda_runtime.h>
#include <string.h>

// Tamanho do bloco
#define BLOCK_SIZE 16

// Macro para verificar erros CUDA
#define CUDA_CHECK(call) \
    do { \
        cudaError_t err = call; \
        if (err != cudaSuccess) { \
            fprintf(stderr, "CUDA Error: %s (err_num=%d) at %s:%d\n", \
                    cudaGetErrorString(err), err, __FILE__, __LINE__); \
            exit(1); \
        } \
    } while(0)

/**
 * Kernel básico do Floyd-Warshall
 * Cada thread calcula dist[i][j] para um par (i,j)
 */
__global__ void floyd_warshall_kernel_basic(int* dist, int n, int k)
{
    int i = blockIdx.y * blockDim.y + threadIdx.y;
    int j = blockIdx.x * blockDim.x + threadIdx.x;
    
    if (i < n && j < n)
    {
        int idx_ij = i * n + j;
        int idx_ik = i * n + k;
        int idx_kj = k * n + j;
        
        int dist_ik = dist[idx_ik];
        int dist_kj = dist[idx_kj];
        
        // Verifica overflow e atualiza distância
        if (dist_ik < INF && dist_kj < INF)
        {
            int new_dist = dist_ik + dist_kj;
            if (new_dist < dist[idx_ij])
                dist[idx_ij] = new_dist;
        }
    }
}

/**
 * Kernel otimizado usando memória compartilhada
 * Carrega a linha k e coluna k em shared memory para reduzir acessos à memória global
 */
__global__ void floyd_warshall_kernel_shared(int* dist, int n, int k)
{
    // Índices globais
    int i = blockIdx.y * blockDim.y + threadIdx.y;
    int j = blockIdx.x * blockDim.x + threadIdx.x;
    
    // Índices locais no bloco
    int ti = threadIdx.y;
    int tj = threadIdx.x;
    
    // Memória compartilhada para linha k e coluna k
    __shared__ int row_k[BLOCK_SIZE];
    __shared__ int col_k[BLOCK_SIZE];
    
    // Carrega dados necessários para shared memory
    if (ti == 0 && j < n)
        row_k[tj] = dist[k * n + j];
    if (tj == 0 && i < n)
        col_k[ti] = dist[i * n + k];
    
    __syncthreads();
    
    // Calcula nova distância
    if (i < n && j < n)
    {
        int dist_ik = col_k[ti];
        int dist_kj = row_k[tj];
        
        if (dist_ik < INF && dist_kj < INF)
        {
            int idx_ij = i * n + j;
            int new_dist = dist_ik + dist_kj;
            
            if (new_dist < dist[idx_ij])
                dist[idx_ij] = new_dist;
        }
    }
}

/**
 * Executa Floyd-Warshall na GPU
 */
void floyd_warshall_gpu(int* h_dist, int n, int use_shared)
{
    int size = n * n * sizeof(int);
    int* d_dist;
    
    CUDA_CHECK(cudaMalloc(&d_dist, size));
    
    double transfer_start = get_time();
    CUDA_CHECK(cudaMemcpy(d_dist, h_dist, size, cudaMemcpyHostToDevice));
    double transfer_time = get_time() - transfer_start;
    
    fprintf(stderr, "Tempo de transferência CPU->GPU: %.6f segundos\n", transfer_time);
    
    // Configuração do grid e blocos
    dim3 blockDim(BLOCK_SIZE, BLOCK_SIZE);
    dim3 gridDim((n + BLOCK_SIZE - 1) / BLOCK_SIZE, (n + BLOCK_SIZE - 1) / BLOCK_SIZE);
    
    fprintf(stderr, "Configuração: Grid(%d, %d), Block(%d, %d)\n", 
            gridDim.x, gridDim.y, blockDim.x, blockDim.y);
    
    // Executa Floyd-Warshall
    fprintf(stderr, "Executando kernels...\n");
    double kernel_start = get_time();
    
    for (int k = 0; k < n; k++)
    {
        if (use_shared)
            floyd_warshall_kernel_shared<<<gridDim, blockDim>>>(d_dist, n, k);
        else
            floyd_warshall_kernel_basic<<<gridDim, blockDim>>>(d_dist, n, k);
        
        // Verifica erros após cada kernel
        CUDA_CHECK(cudaGetLastError());
        
        if (n > 1000 && (k + 1) % (n / 10) == 0)
        {
            CUDA_CHECK(cudaDeviceSynchronize());
            fprintf(stderr, "Progresso: %.0f%%\n", ((k + 1) * 100.0) / n);
        }
    }
    
    // Sincroniza para garantir que todos os kernels terminaram
    CUDA_CHECK(cudaDeviceSynchronize());
    double kernel_time = get_time() - kernel_start;
    
    fprintf(stderr, "Tempo de execução dos kernels: %.6f segundos\n", kernel_time);
    
    // Copia resultado de volta para CPU
    transfer_start = get_time();
    CUDA_CHECK(cudaMemcpy(h_dist, d_dist, size, cudaMemcpyDeviceToHost));
    double transfer_back = get_time() - transfer_start;
    
    fprintf(stderr, "Tempo de transferência GPU->CPU: %.6f segundos\n", transfer_back);
    fprintf(stderr, "Tempo total de transferências: %.6f segundos\n", 
            transfer_time + transfer_back);
    fprintf(stderr, "Tempo total (kernel + transfers): %.6f segundos\n", 
            kernel_time + transfer_time + transfer_back);
    
    // Libera memória da GPU
    CUDA_CHECK(cudaFree(d_dist));
}

/**
 * Imprime informações sobre a GPU
 */
void print_gpu_info()
{
    int deviceCount;
    CUDA_CHECK(cudaGetDeviceCount(&deviceCount));
    
    fprintf(stderr, "\n=== Informações da GPU ===\n");
    fprintf(stderr, "Número de GPUs disponíveis: %d\n", deviceCount);
    
    if (deviceCount > 0)
    {
        cudaDeviceProp prop;
        CUDA_CHECK(cudaGetDeviceProperties(&prop, 0));
        
        fprintf(stderr, "GPU 0: %s\n", prop.name);
        fprintf(stderr, "Memória Global: %.2f GB\n", prop.totalGlobalMem / 1e9);
        fprintf(stderr, "Memória Compartilhada por Bloco: %zu KB\n", 
                prop.sharedMemPerBlock / 1024);
        fprintf(stderr, "Número máximo de threads por bloco: %d\n", 
                prop.maxThreadsPerBlock);
        fprintf(stderr, "Compute Capability: %d.%d\n", prop.major, prop.minor);
    }
    fprintf(stderr, "===========================\n\n");
}

int main(int argc, char* argv[])
{
    if (argc < 2)
    {
        fprintf(stderr, "Uso: %s <arquivo_entrada> [arquivo_saida] [--basic] [--debug]\n", argv[0]);
        fprintf(stderr, "Exemplo: %s grafo.txt distancias.txt\n", argv[0]);
        fprintf(stderr, "\nOpções:\n");
        fprintf(stderr, "  --basic: usa kernel básico (sem shared memory)\n");
        fprintf(stderr, "  --debug: imprime informações de debug\n");
        return 1;
    }
    
    const char* input_file = argv[1];
    const char* output_file = (argc >= 3 && argv[2][0] != '-') ? argv[2] : NULL;
    int use_shared = 1;
    int debug = 0;
    
    // Processa flags
    for (int i = 2; i < argc; i++)
    {
        if (strcmp(argv[i], "--basic") == 0)
            use_shared = 0;
        if (strcmp(argv[i], "--debug") == 0)
            debug = 1;
    }
    
    fprintf(stderr, "=== Floyd-Warshall CUDA ===\n");
    fprintf(stderr, "Arquivo de entrada: %s\n", input_file);
    fprintf(stderr, "Usando %s\n", use_shared ? "memória compartilhada" : "kernel básico");
    
    // Imprime informações da GPU
    print_gpu_info();
    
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
    
    // Debug: imprime matriz inicial
    if (debug && n <= 16)
        print_matrix(dist, n, "Matriz de Adjacência Inicial");
    
    // Executa Floyd-Warshall na GPU
    double total_start = get_time();
    floyd_warshall_gpu(dist, n, use_shared);
    double total_time = get_time() - total_start;
    
    fprintf(stderr, "\n=== Resultado Final ===\n");
    fprintf(stderr, "Tempo total de execução: %.6f segundos\n", total_time);
    
    // Debug: imprime resultado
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
    fprintf(stderr, "Throughput: %.3f GOPS\n", (n * n * n * 2.0) / (total_time * 1e9));
    
    // Imprime tempo no formato CSV para coleta de dados pelos scripts de experimentação
    printf("%d,%.6f\n", n, total_time);
    fflush(stdout);
    
    free(dist);
    
    return 0;
}