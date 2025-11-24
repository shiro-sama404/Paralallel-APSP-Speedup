# Makefile para o projeto APSP-CUDA
# Autores: Arthur Barbosa de Andrade e Luiz Felipe Xavier
# Data: Novembro 2025

# Compiladores
CC = gcc
NVCC = nvcc

# Flags de compilação
CFLAGS = -O3 -Wall -Wextra
NVCCFLAGS = -O3 -arch=native #-arch=sm_60
LDFLAGS = -lm

# Diretórios
SRC_DIR = src
DATA_DIR = data
GRAPHS_DIR = $(DATA_DIR)/graphs
RESULTS_DIR = $(DATA_DIR)/results
SCRIPTS_DIR = scripts

# Arquivos executáveis
GRAPH_GEN = graph_gen
APSP_SEQ = apsp_seq
APSP_CUDA = apsp_cuda

# Targets principais
.PHONY: all clean dirs test help

all: dirs $(GRAPH_GEN) $(APSP_SEQ) $(APSP_CUDA)

# Compilação do gerador de grafos
$(GRAPH_GEN): $(SRC_DIR)/graph_generator.c
	@echo "Compilando gerador de grafos..."
	$(CC) $(CFLAGS) -o $@ $^
	@echo "✓ Gerador de grafos compilado com sucesso!"

# Compilação da versão sequencial
$(APSP_SEQ): $(SRC_DIR)/apsp_sequential.c $(SRC_DIR)/utils.h
	@echo "Compilando versão sequencial..."
	$(CC) $(CFLAGS) -o $@ $(SRC_DIR)/apsp_sequential.c $(LDFLAGS)
	@echo "✓ Versão sequencial compilada com sucesso!"

# Compilação da versão CUDA
$(APSP_CUDA): $(SRC_DIR)/apsp_cuda.cu $(SRC_DIR)/utils.h
	@echo "Compilando versão CUDA..."
	$(NVCC) $(NVCCFLAGS) -o $@ $(SRC_DIR)/apsp_cuda.cu
	@echo "✓ Versão CUDA compilada com sucesso!"

# Criação dos diretórios necessários
dirs:
	@mkdir -p $(DATA_DIR)
	@mkdir -p $(GRAPHS_DIR)
	@mkdir -p $(RESULTS_DIR)
	@mkdir -p $(SCRIPTS_DIR)

# Testes básicos
test: all
	@echo ""
	@echo "=== Executando testes básicos ==="
	@echo ""
	@echo "1. Gerando grafo de teste (8 vértices)..."
	./$(GRAPH_GEN) 8 0.5 42 > test_graph.txt
	@echo ""
	@echo "2. Executando versão sequencial..."
	./$(APSP_SEQ) test_graph.txt test_seq.txt --debug
	@echo ""
	@echo "3. Executando versão CUDA..."
	./$(APSP_CUDA) test_graph.txt test_cuda.txt --debug
	@echo ""
	@echo "4. Comparando resultados..."
	@if diff -q test_seq.txt test_cuda.txt > /dev/null; then \
		echo "✓ Resultados idênticos! Implementação correta."; \
	else \
		echo "✗ AVISO: Resultados diferentes! Verifique a implementação."; \
	fi
	@echo ""
	@echo "=== Testes concluídos ==="

# Teste rápido com grafo pequeno
quick-test: all
	@echo "Teste rápido com grafo 16x16..."
	./$(GRAPH_GEN) 16 0.5 123 > quick_test.txt
	./$(APSP_SEQ) quick_test.txt quick_seq.txt
	./$(APSP_CUDA) quick_test.txt quick_cuda.txt
	@diff -q quick_seq.txt quick_cuda.txt && echo "✓ Teste OK!" || echo "✗ Erro!"
	@rm -f quick_test.txt quick_seq.txt quick_cuda.txt

# Gera todos os grafos de teste
generate-graphs: $(GRAPH_GEN) dirs
	@echo "Gerando grafos de teste..."
	@chmod +x $(SCRIPTS_DIR)/generate_graphs.sh
	@$(SCRIPTS_DIR)/generate_graphs.sh

# Executa todos os experimentos
run-experiments: all dirs
	@echo "Executando experimentos..."
	@chmod +x $(SCRIPTS_DIR)/run_experiments.sh
	@$(SCRIPTS_DIR)/run_experiments.sh

# Gera os gráficos dos resultados
plot-results:
	@echo "Gerando gráficos..."
	@chmod +x $(SCRIPTS_DIR)/plot_results.py
	@if [ -d ".venv" ]; then \
		echo "Usando ambiente virtual Python (.venv)..."; \
		. .venv/bin/activate && python3 $(SCRIPTS_DIR)/plot_results.py; \
	elif [ -d "venv" ]; then \
		echo "Detectado ambiente virtual Python (venv)..."; \
		. venv/bin/activate && python3 $(SCRIPTS_DIR)/plot_results.py; \
	else \
		python3 $(SCRIPTS_DIR)/plot_results.py; \
	fi

# Análise completa
analyze: generate-graphs run-experiments plot-results
	@echo ""
	@echo "=== Análise completa concluída ==="
	@echo "Verifique os gráficos em $(RESULTS_DIR)/"

# Verifica o CUDA
check-cuda:
	@echo "=== Verificando CUDA ==="
	@which nvcc > /dev/null && echo "✓ nvcc encontrado: $$(which nvcc)" || echo "✗ nvcc não encontrado"
	@which nvidia-smi > /dev/null && nvidia-smi --query-gpu=name,memory.total --format=csv || echo "✗ nvidia-smi não disponível"
	@echo ""

# Benchmark rápido
benchmark: all
	@echo "=== Benchmark Rápido ==="
	@echo ""
	@echo "Tamanho | Sequencial | CUDA | Speedup"
	@echo "--------|------------|------|--------"
	@for size in 256 512 1024; do \
		echo -n "$$size     | "; \
		./$(GRAPH_GEN) $$size 0.5 > bench_$$size.txt 2>/dev/null; \
		seq_time=$$(./$(APSP_SEQ) bench_$$size.txt 2>/dev/null | tail -1 | cut -d',' -f2); \
		echo -n "$$seq_time | "; \
		cuda_time=$$(./$(APSP_CUDA) bench_$$size.txt 2>/dev/null | tail -1 | cut -d',' -f2); \
		echo -n "$$cuda_time | "; \
		speedup=$$(echo "scale=2; $$seq_time / $$cuda_time" | bc); \
		echo "$$speedup"; \
		rm -f bench_$$size.txt; \
	done
	@echo ""

# Limpa arquivos compilados
clean:
	@echo "Limpando arquivos compilados..."
	rm -f $(GRAPH_GEN) $(APSP_SEQ) $(APSP_CUDA)
	rm -f test_graph.txt test_seq.txt test_cuda.txt
	rm -f quick_test.txt quick_seq.txt quick_cuda.txt
	rm -f bench_*.txt
	@echo "✓ Limpeza concluída!"

# Limpar tudo (incluindo resultados)
clean-all: clean
	@echo "Limpando todos os dados..."
	rm -rf $(DATA_DIR)
	@echo "✓ Todos os dados removidos!"

# Compactação
package:
	@echo "Compactando projeto..."
	@read -p "Digite um nome para o projeto: " projectName; \
	tar czvf $$projectName.tgz $(SRC_DIR) $(SCRIPTS_DIR) docs/*.pdf Makefile setup.sh README.md
	@echo "✓ Pacote criado com sucesso!"
	@ls -lh *.tgz

# Ajuda
help:
	@echo "=== Makefile do Projeto APSP-CUDA ==="
	@echo ""
	@echo "Alvos disponíveis:"
	@echo "  make              - Compila todos os programas"
	@echo "  make test         - Executa testes básicos de validação"
	@echo "  make quick-test   - Teste rápido com grafo pequeno"
	@echo "  make check-cuda   - Verifica instalação do CUDA"
	@echo "  make benchmark    - Executa benchmark rápido"
	@echo ""
	@echo "Experimentos:"
	@echo "  make generate-graphs  - Gera todos os grafos de teste"
	@echo "  make run-experiments  - Executa todos os experimentos"
	@echo "  make plot-results     - Gera gráficos dos resultados"
	@echo "  make analyze          - Pipeline completo de análise"
	@echo ""
	@echo "Limpeza:"
	@echo "  make clean        - Remove executáveis"
	@echo "  make clean-all    - Remove executáveis e dados"
	@echo ""
	@echo "Compactação:"
	@echo "  make package      - Cria arquivo .tgz do projeto"
	@echo ""
	@echo "Ajuda:"
	@echo "  make help         - Mostra esta mensagem"
	@echo ""