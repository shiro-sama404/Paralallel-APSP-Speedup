# Projeto APSP-CUDA

## Cálculo de Todos os Pares de Caminhos Mínimos em GPU com CUDA

**Disciplina:** Programação Paralela  
**Autores:** Arthur Barbosa de Andrade e Luiz Felipe Xavier  
**Data:** 22 de Novembro de 2025

---

## 📋 Descrição

Este projeto implementa o algoritmo de Floyd-Warshall para calcular todos os pares de caminhos mínimos (APSP - All Pairs Shortest Path) em grafos ponderados, utilizando paralelização em GPU através da arquitetura CUDA.

O objetivo é demonstrar a aceleração obtida através do uso de GPU em comparação com a implementação sequencial em CPU, explorando técnicas de otimização como uso de memória compartilhada e acesso coalescente à memória.

---

## 🎯 Objetivos

- ✅ Implementar algoritmo Floyd-Warshall sequencial em C
- ✅ Implementar versão paralela em CUDA
- ✅ Comparar desempenho CPU vs GPU
- ✅ Analisar speedup e eficiência
- ✅ Avaliar escalabilidade com diferentes tamanhos de grafo
- ✅ Estudar impacto da densidade de arestas

---

## 📁 Estrutura do Projeto

```
APSP-CUDA/
├── src/
│   ├── utils.h              # Funções auxiliares comuns
│   ├── graph_generator.c    # Gerador de grafos de teste
│   ├── apsp_sequential.c    # Implementação sequencial (CPU)
│   └── apsp_cuda.cu         # Implementação paralela (CUDA)
├── scripts/
│   ├── generate_graphs.sh   # Gera todos os grafos de teste
│   ├── run_experiments.sh   # Executa experimentos automaticamente
│   └── plot_results.py      # Gera gráficos dos resultados
├── data/
│   ├── graphs/              # Grafos gerados
│   └── results/             # Resultados e gráficos
│       └── plots/           # Gráficos gerados
├── docs/
│   └── relatorio.pdf        # Relatório técnico
├── Makefile                 # Automação de compilação e testes
├── setup.sh                 # Script de configuração inicial
└── README.md                # Este arquivo
```

---

## 🔧 Requisitos

### Hardware
- GPU NVIDIA com suporte a CUDA (compute capability >= 6.0)
- Mínimo 6 GB de memória GPU (recomendado)
- Sistema operacional: Windows 11 com WSL2 ou Linux

### Software
- **GCC** >= 7.0
- **CUDA Toolkit** >= 11.0
- **Python** >= 3.8
- **Bibliotecas Python:**
  - pandas
  - matplotlib
  - numpy
- **Utilitários:**
  - make
  - bc (calculadora de linha de comando)

---

## 🚀 Instalação e Configuração

### 1. Configurar WSL2 no Windows 11

```bash
# No PowerShell como Administrador
wsl --install Ubuntu
wsl --update
```

### 2. Instalar CUDA Toolkit no WSL2

```bash
# Atualizar e instalar CUDA
sudo apt update
sudo apt install nvidia-cuda-toolkit
```

### 3. Instalar Dependências Python

```bash
pip3 install pandas matplotlib numpy
```

### 4. Configurar Projeto

```bash
# Clone ou descompacte o projeto
cd APSP-CUDA

# Execute o script de setup
chmod +x setup.sh
./setup.sh
```

O script `setup.sh` irá:
- Verificar todas as dependências
- Criar estrutura de diretórios
- Compilar o projeto
- Executar testes básicos (opcional)

---

## 💻 Compilação

### Usando Makefile

```bash
# Compilar tudo
make

# Compilar apenas um componente
make graph_gen
make apsp_seq
make apsp_cuda

# Limpar arquivos compilados
make clean
```

### Compilação Manual

```bash
# Gerador de grafos
gcc -O3 -o graph_gen src/graph_generator.c

# Versão sequencial
gcc -O3 -o apsp_seq src/apsp_sequential.c -lm

# Versão CUDA
nvcc -O3 -arch=sm_60 -o apsp_cuda src/apsp_cuda.cu
```

---

## 🎮 Uso

### Gerador de Grafos

```bash
# Gerar grafo com 1024 vértices e densidade 50%
./graph_gen 1024 0.5 > grafo.txt

# Gerar grafo conectado
./graph_gen 1024 0.5 42 --connected > grafo.txt

# Sintaxe completa
./graph_gen <vertices> <densidade> [seed] [--connected]
```

### Versão Sequencial

```bash
# Executar e salvar resultado
./apsp_seq grafo.txt distancias.txt

# Modo debug (grafos pequenos)
./apsp_seq grafo.txt distancias.txt --debug
```

### Versão CUDA

```bash
# Executar com memória compartilhada (otimizado)
./apsp_cuda grafo.txt distancias.txt

# Executar com kernel básico
./apsp_cuda grafo.txt --basic

# Modo debug
./apsp_cuda grafo.txt --debug
```

---

## 🧪 Executando Experimentos

### Pipeline Completo

```bash
# Executa: geração de grafos + experimentos + gráficos
make analyze
```

### Passo a Passo

```bash
# 1. Gerar grafos de teste
make generate-graphs

# 2. Executar experimentos
make run-experiments

# 3. Gerar gráficos
make plot-results
```

### Testes Rápidos

```bash
# Teste básico de validação
make test

# Teste rápido com grafos pequenos
make quick-test

# Benchmark rápido
make benchmark
```

---

## 📊 Experimentos Realizados

### Configurações Testadas

| Vértices | Densidades | Repetições |
|----------|-----------|------------|
| 1024     | 25%, 50%, 75% | 3x |
| 2048     | 25%, 50%, 75% | 3x |
| 3072     | 25%, 50%, 75% | 3x |
| 4096     | 25%, 50%, 75% | 3x |

**Total:** 12 configurações × 2 versões × 3 repetições = 72 experimentos

### Métricas Coletadas

- ⏱️ Tempo de execução total
- 🔄 Tempo de kernel CUDA
- 📤 Tempo de transferências (CPU↔GPU)
- 🚀 Speedup (Tempo CPU / Tempo GPU)
- 📈 GOPS (Giga Operations Per Second) 

---

## 📈 Resultados Esperados

Os gráficos gerados incluem:

1. **Tempo de Execução vs Tamanho do Grafo**
   - Comparação CPU vs GPU para cada densidade

2. **Speedup vs Tamanho do Grafo**
   - Mostra a aceleração obtida pela GPU

3. **Tempo vs Densidade de Arestas**
   - Impacto da densidade no desempenho

4. **Comparação Detalhada**
   - Visão geral de todas as configurações

Todos os gráficos são salvos em: `data/results/plots/`

---

## 🔍 Algoritmo Floyd-Warshall

### Versão Sequencial

```c
for (k = 0; k < n; k++) {
    for (i = 0; i < n; i++) {
        for (j = 0; j < n; j++) {
            dist[i][j] = min(dist[i][j], 
                           dist[i][k] + dist[k][j]);
        }
    }
}
```

**Complexidade:** O(n³)

### Versão Paralela (CUDA)

- Cada thread calcula `dist[i][j]` para um par (i,j)
- Grid 2D de blocos cobre toda a matriz
- Sincronização após cada iteração k

**Otimizações implementadas:**
- ✅ Memória compartilhada para linha/coluna k
- ✅ Acesso coalescente à memória global
- ✅ Configuração otimizada de blocos (16×16)
- ✅ Verificação de overflow

---

## ⚡ Otimizações

### CPU
1. Minimização de acessos à memória
2. Localidade de cache melhorada
3. Compilação com flag -O3

### GPU
1. **Memória Compartilhada:** Reduz acessos à memória global
2. **Acesso Coalescente:** Padrão de acesso otimizado
3. **Grid/Block Tuning:** Blocos 16×16 para melhor ocupação
4. **Minimização de Transferências:** Apenas dados necessários

---

## 📝 Comandos de Utilidade

```bash
# Verificar GPU
nvidia-smi
nvcc --version

# Ver informações detalhadas
make check-cuda

# Profiling CUDA
nvprof ./apsp_cuda grafo.txt

# Limpar tudo
make clean-all

# Ver todos os comandos
make help
```

---

## 📦 Compactação

```bash
# Cria arquivo .tgz do projeto
make package

# Será solicitado um nome (file_name) para o arquivo
# Gerará: file_name.tgz
```

---

## 📄 Licença

Este projeto foi desenvolvido para fins acadêmicos como parte da disciplina de Programação Paralela e está sob licença MIT.

---

**Última atualização:** 23 de Novembro 2025