#!/bin/bash

#######################################################################
# run_experiments.sh
# Script para executar todos os experimentos do projeto APSP
#
# Executa versões sequencial e CUDA para todos os grafos
# Coleta métricas de tempo e calcula speedup
#
# Autores: Arthur Barbosa de Andrade e Luiz Felipe Xavier
# Data: Novembro 2025
#######################################################################

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# Configurações
APSP_SEQ="./apsp_seq"
APSP_CUDA="./apsp_cuda"
GRAPHS_DIR="data/graphs"
RESULTS_DIR="data/results"
REPEATS=3  # Número de repetições para cada experimento

# Verifica se os executáveis existem
if [ ! -f "$APSP_SEQ" ] || [ ! -f "$APSP_CUDA" ]; then
    echo -e "${RED}Erro: Executáveis não encontrados!${NC}"
    echo "Execute 'make' primeiro para compilar os programas."
    exit 1
fi

# Verifica se existem grafos
if [ ! -d "$GRAPHS_DIR" ] || [ -z "$(ls -A $GRAPHS_DIR/graph_*.txt 2>/dev/null)" ]; then
    echo -e "${RED}Erro: Nenhum grafo encontrado em $GRAPHS_DIR!${NC}"
    echo "Execute 'make generate-graphs' primeiro."
    exit 1
fi

# Cria diretório de resultados
mkdir -p "$RESULTS_DIR"

# Arquivos de saída
CSV_FILE="$RESULTS_DIR/timing_results.csv"
LOG_FILE="$RESULTS_DIR/experiments.log"

echo -e "${BLUE}╔════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║     Execução de Experimentos - APSP        ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════╝${NC}"
echo ""
echo -e "Repetições por experimento: ${GREEN}${REPEATS}${NC}"
echo -e "Resultados em: ${YELLOW}${RESULTS_DIR}/${NC}"
echo ""

# Inicia arquivo CSV
echo "graph_file,vertices,density,version,repeat,time_seconds" > "$CSV_FILE"

# Inicia log
echo "=== Experimentos APSP - $(date) ===" > "$LOG_FILE"
echo "" >> "$LOG_FILE"

# Contador
total_experiments=0
successful_experiments=0
start_time=$(date +%s)

# Processa cada grafo
for graph_file in "$GRAPHS_DIR"/graph_*.txt; do
    if [ ! -f "$graph_file" ]; then
        continue
    fi
    
    # Extrai informações do nome do arquivo
    basename=$(basename "$graph_file" .txt)
    vertices=$(echo "$basename" | cut -d'_' -f2)
    density=$(echo "$basename" | cut -d'_' -f3)
    
    echo -e "${CYAN}╔════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}  Grafo: ${basename}${NC}"
    echo -e "${CYAN}  Vértices: ${vertices} | Densidade: ${density}%${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════╝${NC}"
    
    # Executa versão sequencial
    echo -e "${YELLOW}→${NC} Executando versão ${GREEN}SEQUENCIAL${NC}..."
    seq_times=()
    
    for ((i=1; i<=REPEATS; i++)); do
        echo -n "  Repetição $i/$REPEATS... "
        
        output_file="$RESULTS_DIR/${basename}_seq_r${i}.txt"
        
        # Executa e captura saída completa
        output=$($APSP_SEQ "$graph_file" "$output_file" 2>> "$LOG_FILE")
        exit_code=$?
        
        # Pega a última linha (deve ser o CSV)
        result=$(echo "$output" | tail -1)
        
        # Debug: mostra o que foi capturado se falhar
        if [ $exit_code -ne 0 ] || [ -z "$result" ]; then
            echo -e "${RED}✗ Erro (exit code: $exit_code)${NC}"
            echo "  Debug - Saída capturada: '$result'" >> "$LOG_FILE"
            echo "  Debug - Saída completa: '$output'" >> "$LOG_FILE"
        elif echo "$result" | grep -q "^[0-9]*,[0-9.]*$"; then
            # Verifica se está no formato CSV correto
            time_value=$(echo "$result" | cut -d',' -f2)
            seq_times+=($time_value)
            echo -e "${GREEN}✓${NC} ${time_value}s"
            echo "$basename,$vertices,$density,sequential,$i,$time_value" >> "$CSV_FILE"
            ((successful_experiments++))
        else
            echo -e "${RED}✗ Formato inválido${NC}"
            echo "  Debug - Esperado: 'numero,tempo' Recebido: '$result'" >> "$LOG_FILE"
        fi
        
        ((total_experiments++))
    done
    
    # Calcula média sequencial
    if [ ${#seq_times[@]} -gt 0 ]; then
        seq_avg=$(echo "${seq_times[@]}" | tr ' ' '+' | bc -l)
        seq_avg=$(echo "scale=6; $seq_avg / ${#seq_times[@]}" | bc -l)
        echo -e "  Média: ${GREEN}${seq_avg}s${NC}"
    fi
    
    echo ""
    
    # Executa versão CUDA
    echo -e "${YELLOW}→${NC} Executando versão ${GREEN}CUDA${NC}..."
    cuda_times=()
    
    for ((i=1; i<=REPEATS; i++)); do
        echo -n "  Repetição $i/$REPEATS... "
        
        output_file="$RESULTS_DIR/${basename}_cuda_r${i}.txt"
        
        # Executa e captura saída completa
        output=$($APSP_CUDA "$graph_file" "$output_file" 2>> "$LOG_FILE")
        exit_code=$?
        
        # Pega a última linha (deve ser o CSV)
        result=$(echo "$output" | tail -1)
        
        # Debug: mostra o que foi capturado se falhar
        if [ $exit_code -ne 0 ] || [ -z "$result" ]; then
            echo -e "${RED}✗ Erro (exit code: $exit_code)${NC}"
            echo "  Debug - Saída capturada: '$result'" >> "$LOG_FILE"
            echo "  Debug - Saída completa: '$output'" >> "$LOG_FILE"
        elif echo "$result" | grep -q "^[0-9]*,[0-9.]*$"; then
            # Verifica se está no formato CSV correto
            time_value=$(echo "$result" | cut -d',' -f2)
            cuda_times+=($time_value)
            echo -e "${GREEN}✓${NC} ${time_value}s"
            echo "$basename,$vertices,$density,cuda,$i,$time_value" >> "$CSV_FILE"
            ((successful_experiments++))
        else
            echo -e "${RED}✗ Formato inválido${NC}"
            echo "  Debug - Esperado: 'numero,tempo' Recebido: '$result'" >> "$LOG_FILE"
        fi
        
        ((total_experiments++))
    done
    
    # Calcula média CUDA
    if [ ${#cuda_times[@]} -gt 0 ]; then
        cuda_avg=$(echo "${cuda_times[@]}" | tr ' ' '+' | bc -l)
        cuda_avg=$(echo "scale=6; $cuda_avg / ${#cuda_times[@]}" | bc -l)
        echo -e "  Média: ${GREEN}${cuda_avg}s${NC}"
    fi
    
    echo ""
    
    # Calcula e mostra speedup
    if [ ${#seq_times[@]} -gt 0 ] && [ ${#cuda_times[@]} -gt 0 ]; then
        speedup=$(echo "scale=2; $seq_avg / $cuda_avg" | bc -l)
        echo -e "${BLUE}Speedup:${NC} ${GREEN}${speedup}x${NC}"
        
        if (( $(echo "$speedup > 1" | bc -l) )); then
            echo -e "${GREEN}✓ GPU mais rápida!${NC}"
        else
            echo -e "${YELLOW}⚠ CPU mais rápida (verificar implementação)${NC}"
        fi
    fi
    
    echo ""
    echo ""
done

end_time=$(date +%s)
elapsed=$((end_time - start_time))
minutes=$((elapsed / 60))
seconds=$((elapsed % 60))

echo -e "${BLUE}╔════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║            Resumo dos Experimentos         ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════╝${NC}"
echo -e "Total de experimentos: ${GREEN}${total_experiments}${NC}"
echo -e "Experimentos bem-sucedidos: ${GREEN}${successful_experiments}${NC}"
echo -e "Tempo total: ${GREEN}${minutes}m ${seconds}s${NC}"
echo -e "Resultados salvos em: ${YELLOW}${CSV_FILE}${NC}"
echo -e "Log completo em: ${YELLOW}${LOG_FILE}${NC}"
echo ""

# Gera resumo estatístico
echo -e "${CYAN}Gerando resumo estatístico...${NC}"

SUMMARY_FILE="$RESULTS_DIR/summary.txt"

echo "=== Resumo Estatístico dos Experimentos ===" > "$SUMMARY_FILE"
echo "Data: $(date)" >> "$SUMMARY_FILE"
echo "" >> "$SUMMARY_FILE"

# Processa dados do CSV para gerar resumo
echo "Vértices | Densidade | Seq (avg) | CUDA (avg) | Speedup" >> "$SUMMARY_FILE"
echo "---------|-----------|-----------|------------|--------" >> "$SUMMARY_FILE"

for graph_file in "$GRAPHS_DIR"/graph_*.txt; do
    if [ ! -f "$graph_file" ]; then
        continue
    fi
    
    basename=$(basename "$graph_file" .txt)
    vertices=$(echo "$basename" | cut -d'_' -f2)
    density=$(echo "$basename" | cut -d'_' -f3)
    
    # Calcula médias do CSV
    seq_avg=$(grep "$basename.*sequential" "$CSV_FILE" | cut -d',' -f6 | awk '{sum+=$1} END {if (NR>0) print sum/NR; else print 0}')
    cuda_avg=$(grep "$basename.*cuda" "$CSV_FILE" | cut -d',' -f6 | awk '{sum+=$1} END {if (NR>0) print sum/NR; else print 0}')
    
    if [ -n "$seq_avg" ] && [ -n "$cuda_avg" ] && (( $(echo "$cuda_avg > 0" | bc -l) )); then
        speedup=$(echo "scale=2; $seq_avg / $cuda_avg" | bc -l)
        printf "%8s | %9s | %9.4f | %10.4f | %7.2fx\n" "$vertices" "$density%" "$seq_avg" "$cuda_avg" "$speedup" >> "$SUMMARY_FILE"
    fi
done

echo "" >> "$SUMMARY_FILE"
cat "$SUMMARY_FILE"

echo ""
echo -e "${GREEN}✓ Experimentos concluídos com sucesso!${NC}"
echo -e "Execute ${YELLOW}'make plot-results'${NC} para gerar os gráficos."