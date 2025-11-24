#!/bin/bash

#######################################################################
# generate_graphs.sh
# Script para gerar todos os grafos de teste do projeto APSP
#
# Gera grafos com tamanhos: 1024, 2048, 3072, 4096
# Densidades: 25%, 50%, 75%
#
# Autores: Arthur Barbosa de Andrade e Luiz Felipe Xavier
# Data: Novembro 2025
#######################################################################

# Cores pra output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Configurações
GRAPH_GEN="./graph_gen"
GRAPHS_DIR="data/graphs"
SIZES=(1024 2048 3072 4096)
DENSITIES=(0.25 0.50 0.75)
SEED=42

# Verifica se o gerador existe
if [ ! -f "$GRAPH_GEN" ]; then
    echo -e "${RED}Erro: $GRAPH_GEN não encontrado!${NC}"
    echo "Execute 'make' primeiro para compilar os programas."
    exit 1
fi

# Cria diretório (se já não existir)
mkdir -p "$GRAPHS_DIR"

echo -e "${BLUE}╔════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║   Gerador de Grafos de Teste - APSP        ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════╝${NC}"
echo ""

# Contador de grafos gerados
total_graphs=0
start_time=$(date +%s)

# Loop para gerar todos os grafos
for size in "${SIZES[@]}"; do
    for density in "${DENSITIES[@]}"; do
        # Nome do arquivo
        density_percent=$(echo "$density * 100" | bc | cut -d'.' -f1)
        filename="${GRAPHS_DIR}/graph_${size}_${density_percent}.txt"
        
        echo -e "${YELLOW}→${NC} Gerando grafo: ${GREEN}${size}${NC} vértices, densidade ${GREEN}${density_percent}%${NC}"
        
        # Gera o grafo
        $GRAPH_GEN $size $density $SEED --connected > "$filename"
        
        if [ $? -eq 0 ]; then
            # Calcula tamanho do arquivo
            filesize=$(du -h "$filename" | cut -f1)
            echo -e "  ${GREEN}✓${NC} Gerado: $filename (${filesize})"
            ((total_graphs++))
            ((SEED++))  # Incrementa seed para cada grafo
        else
            echo -e "  ${RED}✗${NC} Erro ao gerar: $filename"
        fi
        
        echo ""
    done
done

end_time=$(date +%s)
elapsed=$((end_time - start_time))

echo -e "${BLUE}╔════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║            Resumo da Geração               ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════╝${NC}"
echo -e "Grafos gerados: ${GREEN}${total_graphs}${NC}"
echo -e "Tempo total: ${GREEN}${elapsed}s${NC}"
echo -e "Diretório: ${YELLOW}${GRAPHS_DIR}/${NC}"
echo ""

# Lista todos os grafos gerados
echo -e "${BLUE}Grafos disponíveis:${NC}"
ls -lh "$GRAPHS_DIR"/graph_*.txt | awk '{printf "  %s  %s\n", $9, $5}'

echo ""
echo -e "${GREEN}✓ Geração concluída com sucesso!${NC}"