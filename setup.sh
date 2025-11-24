#!/bin/bash

#######################################################################
# setup.sh
# Script para configurar o ambiente de desenvolvimento do projeto APSP
# 
# Verifica dependências, cria estrutura de diretórios e compila
#
# Autores: Arthur Barbosa de Andrade e Luiz Felipe Xavier
# Data: Novembro 2025
#######################################################################

# Cores pro output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

echo -e "${BLUE}╔════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║   Setup do Projeto APSP-CUDA               ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════╝${NC}"
echo ""

# Verificar se um comando existe
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Verificação da versão do GCC
check_gcc() {
    if command_exists gcc; then
        version=$(gcc --version | head -n1)
        echo -e "${GREEN}✓${NC} GCC encontrado: $version"
        return 0
    else
        echo -e "${RED}✗${NC} GCC não encontrado"
        return 1
    fi
}

# Verificar do CUDA
check_cuda() {
    if command_exists nvcc; then
        version=$(nvcc --version | grep "release" | awk '{print $5}' | tr -d ',')
        echo -e "${GREEN}✓${NC} NVCC encontrado: versão $version"
        
        if command_exists nvidia-smi; then
            echo -e "${GREEN}✓${NC} nvidia-smi disponível"
            echo ""
            echo -e "${CYAN}Informações da GPU:${NC}"
            nvidia-smi --query-gpu=name,memory.total,driver_version --format=csv,noheader | \
                awk -F', ' '{printf "  GPU: %s\n  Memória: %s\n  Driver: %s\n", $1, $2, $3}'
            echo ""
        else
            echo -e "${YELLOW}⚠${NC} nvidia-smi não encontrado (pode não ser necessário no WSL2)"
        fi
        return 0
    else
        echo -e "${RED}✗${NC} NVCC não encontrado"
        return 1
    fi
}

# Verificação do Python
check_python() {
    if command_exists python3; then
        version=$(python3 --version)
        echo -e "${GREEN}✓${NC} Python encontrado: $version"
        
        # Verifica pacotes Python necessários
        echo -n "  Verificando pacotes Python... "
        if python3 -c "import pandas, matplotlib, numpy" 2>/dev/null; then
            echo -e "${GREEN}✓${NC}"
        else
            echo -e "${YELLOW}⚠${NC}"
            echo -e "${YELLOW}  Alguns pacotes Python estão faltando.${NC}"
            echo -e "  Instale com: ${CYAN}pip3 install pandas matplotlib numpy${NC}"
        fi
        return 0
    else
        echo -e "${RED}✗${NC} Python3 não encontrado"
        return 1
    fi
}

# Verificação da bc (a calculadora de linha de comando)
check_bc() {
    if command_exists bc; then
        echo -e "${GREEN}✓${NC} bc encontrado"
        return 0
    else
        echo -e "${YELLOW}⚠${NC} bc não encontrado (necessário para scripts)"
        echo -e "  Instale com: ${CYAN}sudo apt install bc${NC}"
        return 1
    fi
}

# Criação da estrutura de diretórios
create_directories() {
    echo ""
    echo -e "${CYAN}Criando estrutura de diretórios...${NC}"
    
    directories=("data" "data/graphs" "data/results" "data/results/plots" "scripts" "docs")
    
    for dir in "${directories[@]}"; do
        if [ ! -d "$dir" ]; then
            mkdir -p "$dir"
            echo -e "  ${GREEN}✓${NC} Criado: $dir/"
        else
            echo -e "  ${BLUE}→${NC} Já existe: $dir/"
        fi
    done
}

# Torna os scripts executáveis
make_scripts_executable() {
    echo ""
    echo -e "${CYAN}Configurando permissões dos scripts...${NC}"
    
    scripts=("scripts/generate_graphs.sh" "scripts/run_experiments.sh" "scripts/plot_results.py" "setup.sh")
    
    for script in "${scripts[@]}"; do
        if [ -f "$script" ]; then
            chmod +x "$script"
            echo -e "  ${GREEN}✓${NC} $script agora é executável"
        fi
    done
}

# Verificação de dependências
verify_dependencies() {
    echo -e "${CYAN}Verificando dependências...${NC}"
    echo ""
    
    all_ok=true
    
    check_gcc || all_ok=false
    check_cuda || all_ok=false
    check_python || all_ok=false
    check_bc || all_ok=false
    
    echo ""
    
    if [ "$all_ok" = true ]; then
        echo -e "${GREEN}✓ Todas as dependências estão instaladas!${NC}"
        return 0
    else
        echo -e "${YELLOW}⚠ Algumas dependências estão faltando.${NC}"
        return 1
    fi
}

# Compilação do projeto
compile_project() {
    echo ""
    echo -e "${CYAN}Compilando projeto...${NC}"
    
    if [ -f "Makefile" ]; then
        make all
        
        if [ $? -eq 0 ]; then
            echo ""
            echo -e "${GREEN}✓ Compilação bem-sucedida!${NC}"
            return 0
        else
            echo ""
            echo -e "${RED}✗ Erro na compilação!${NC}"
            return 1
        fi
    else
        echo -e "${RED}✗ Makefile não encontrado!${NC}"
        return 1
    fi
}

# Print das instruções de instalação do CUDA
show_cuda_instructions() {
    echo ""
    echo -e "${YELLOW}╔════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${YELLOW}║  CUDA não está instalado. Instruções de instalação:        ║${NC}"
    echo -e "${YELLOW}╚════════════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo "1. Verifique se você tem uma GPU NVIDIA:"
    echo -e "   ${CYAN}lspci | grep -i nvidia${NC}"
    echo ""
    echo "2. Instale os drivers NVIDIA no Windows (se ainda não tiver)"
    echo ""
    echo "3. No WSL2, instale o CUDA Toolkit:"
    echo -e "   ${CYAN}wget https://developer.download.nvidia.com/compute/cuda/repos/wsl-ubuntu/x86_64/cuda-keyring_1.1-1_all.deb${NC}"
    echo -e "   ${CYAN}sudo dpkg -i cuda-keyring_1.1-1_all.deb${NC}"
    echo -e "   ${CYAN}sudo apt update${NC}"
    echo -e "   ${CYAN}sudo apt install cuda-toolkit-12-6${NC}"
    echo ""
    echo "4. Adicione o CUDA ao PATH no ~/.bashrc:"
    echo -e "   ${CYAN}echo 'export PATH=/usr/local/cuda/bin:\$PATH' >> ~/.bashrc${NC}"
    echo -e "   ${CYAN}echo 'export LD_LIBRARY_PATH=/usr/local/cuda/lib64:\$LD_LIBRARY_PATH' >> ~/.bashrc${NC}"
    echo -e "   ${CYAN}source ~/.bashrc${NC}"
    echo ""
    echo "5. Verifique a instalação:"
    echo -e "   ${CYAN}nvcc --version${NC}"
    echo -e "   ${CYAN}nvidia-smi${NC}"
    echo ""
}

# Execução de teste rápido
run_quick_test() {
    echo ""
    echo -e "${CYAN}Deseja executar um teste rápido? (s/n)${NC}"
    read -r response
    
    if [[ "$response" =~ ^[Ss]$ ]]; then
        echo ""
        echo -e "${BLUE}Executando teste rápido...${NC}"
        make quick-test
    fi
}

main() {
    # Verifica dependências
    verify_dependencies
    deps_ok=$?
    
    # Printa instruções se CUDA não estiver instalado
    if ! command_exists nvcc; then
        show_cuda_instructions
        echo -e "${YELLOW}Execute este script novamente após instalar o CUDA.${NC}"
        exit 1
    fi
    
    # Cria estrutura de diretórios
    create_directories
    
    # Configura permissões
    make_scripts_executable
    
    # Compila o projeto
    compile_project
    compile_ok=$?
    
    echo ""
    echo -e "${BLUE}╔════════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║            Setup Concluído                 ║${NC}"
    echo -e "${BLUE}╚════════════════════════════════════════════╝${NC}"
    
    if [ $compile_ok -eq 0 ]; then
        echo ""
        echo -e "${GREEN}✓ Projeto pronto para uso!${NC}"
        echo ""
        echo -e "${CYAN}Próximos passos:${NC}"
        echo -e "  1. Execute: ${YELLOW}make test${NC} - para validar a implementação"
        echo -e "  2. Execute: ${YELLOW}make generate-graphs${NC} - para gerar grafos de teste"
        echo -e "  3. Execute: ${YELLOW}make run-experiments${NC} - para executar experimentos"
        echo -e "  4. Execute: ${YELLOW}make plot-results${NC} - para gerar gráficos"
        echo ""
        echo -e "  Ou execute: ${YELLOW}make analyze${NC} - para o pipeline completo"
        echo ""
        echo -e "  Para ajuda: ${YELLOW}make help${NC}"
        
        run_quick_test
    else
        echo ""
        echo -e "${RED}✗ Houve problemas na compilação.${NC}"
        echo "  Verifique os erros acima e tente novamente."
    fi
    
    echo ""
}

main