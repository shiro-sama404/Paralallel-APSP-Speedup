#!/usr/bin/env python3

"""
plot_results.py
Script para gerar gráficos dos resultados dos experimentos APSP

Gera:
- Tempo de execução vs Tamanho do grafo
- Speedup vs Tamanho do grafo
- Tempo vs Densidade de arestas
- Comparação detalhada

Autores: Arthur Barbosa de Andrade e Luiz Felipe Xavier
Data: Novembro 2025
"""

import pandas as pd
import matplotlib.pyplot as plt
import numpy as np
import os
import sys
from pathlib import Path

# Configurações de estilo
plt.style.use('seaborn-v0_8-darkgrid')
plt.rcParams['figure.figsize'] = (12, 8)
plt.rcParams['font.size'] = 11
plt.rcParams['axes.labelsize'] = 12
plt.rcParams['axes.titlesize'] = 14
plt.rcParams['legend.fontsize'] = 10

# Diretórios
RESULTS_DIR = 'data/results'
CSV_FILE = f'{RESULTS_DIR}/timing_results.csv'
OUTPUT_DIR = f'{RESULTS_DIR}/plots'

# Cores
COLOR_SEQ = '#e74c3c'  # Vermelho
COLOR_CUDA = '#3498db'  # Azul
COLOR_SPEEDUP = '#2ecc71'  # Verde

def load_data():
    """Carrega e processa os dados dos experimentos"""
    if not os.path.exists(CSV_FILE):
        print(f"Erro: Arquivo {CSV_FILE} não encontrado!")
        print("Execute 'make run-experiments' primeiro.")
        sys.exit(1)
    
    df = pd.read_csv(CSV_FILE)
    
    # Calcula médias para cada configuração
    df_avg = df.groupby(['vertices', 'density', 'version'])['time_seconds'].mean().reset_index()
    df_avg.rename(columns={'time_seconds': 'avg_time'}, inplace=True)
    
    # Calcula desvio padrão
    df_std = df.groupby(['vertices', 'density', 'version'])['time_seconds'].std().reset_index()
    df_std.rename(columns={'time_seconds': 'std_time'}, inplace=True)
    
    # Merge
    df_final = pd.merge(df_avg, df_std, on=['vertices', 'density', 'version'])
    
    return df_final

def plot_execution_time_vs_size(df):
    """Gráfico: Tempo de execução vs Tamanho do grafo"""
    fig, axes = plt.subplots(1, 3, figsize=(18, 6))
    
    densities = sorted(df['density'].unique())
    
    for idx, density in enumerate(densities):
        ax = axes[idx]
        df_density = df[df['density'] == density]
        
        # Dados sequencial
        df_seq = df_density[df_density['version'] == 'sequential'].sort_values('vertices')
        # Dados CUDA
        df_cuda = df_density[df_density['version'] == 'cuda'].sort_values('vertices')
        
        # Plot
        ax.plot(df_seq['vertices'], df_seq['avg_time'], 'o-', 
                color=COLOR_SEQ, linewidth=2, markersize=8, label='CPU (Sequencial)')
        ax.errorbar(df_seq['vertices'], df_seq['avg_time'], yerr=df_seq['std_time'],
                   fmt='none', ecolor=COLOR_SEQ, alpha=0.3, capsize=5)
        
        ax.plot(df_cuda['vertices'], df_cuda['avg_time'], 's-', 
                color=COLOR_CUDA, linewidth=2, markersize=8, label='GPU (CUDA)')
        ax.errorbar(df_cuda['vertices'], df_cuda['avg_time'], yerr=df_cuda['std_time'],
                   fmt='none', ecolor=COLOR_CUDA, alpha=0.3, capsize=5)
        
        ax.set_xlabel('Número de Vértices', fontweight='bold')
        ax.set_ylabel('Tempo de Execução (segundos)', fontweight='bold')
        ax.set_title(f'Densidade: {int(density)}%', fontweight='bold')
        ax.legend()
        ax.grid(True, alpha=0.3)
        ax.set_yscale('log')
    
    plt.suptitle('Tempo de Execução vs Tamanho do Grafo', 
                 fontsize=16, fontweight='bold', y=1.02)
    plt.tight_layout()
    plt.savefig(f'{OUTPUT_DIR}/execution_time_vs_size.png', dpi=300, bbox_inches='tight')
    print(f"✓ Gráfico salvo: execution_time_vs_size.png")
    plt.close()

def plot_speedup_vs_size(df):
    """Gráfico: Speedup vs Tamanho do grafo"""
    fig, ax = plt.subplots(figsize=(12, 8))
    
    densities = sorted(df['density'].unique())
    markers = ['o', 's', '^']
    
    for idx, density in enumerate(densities):
        df_density = df[df['density'] == density]
        
        # Pivot para calcular speedup
        df_pivot = df_density.pivot(index='vertices', columns='version', values='avg_time')
        speedup = df_pivot['sequential'] / df_pivot['cuda']
        
        vertices = speedup.index
        
        ax.plot(vertices, speedup, marker=markers[idx], linewidth=2, 
                markersize=10, label=f'Densidade {int(density)}%')
    
    # Linha de referência (speedup = 1)
    ax.axhline(y=1, color='red', linestyle='--', linewidth=1, alpha=0.5, label='Sem aceleração')
    
    ax.set_xlabel('Número de Vértices', fontweight='bold', fontsize=12)
    ax.set_ylabel('Speedup (Tempo CPU / Tempo GPU)', fontweight='bold', fontsize=12)
    ax.set_title('Speedup da GPU vs CPU', fontsize=16, fontweight='bold')
    ax.legend(fontsize=11)
    ax.grid(True, alpha=0.3)
    
    # Anotações
    for density in densities:
        df_density = df[df['density'] == density]
        df_pivot = df_density.pivot(index='vertices', columns='version', values='avg_time')
        speedup = df_pivot['sequential'] / df_pivot['cuda']
        
        max_speedup = speedup.max()
        max_vertices = speedup.idxmax()
        
        ax.annotate(f'{max_speedup:.2f}x', 
                   xy=(max_vertices, max_speedup),
                   xytext=(10, 10), textcoords='offset points',
                   fontsize=9, ha='left',
                   bbox=dict(boxstyle='round,pad=0.5', fc='yellow', alpha=0.5),
                   arrowprops=dict(arrowstyle='->', connectionstyle='arc3,rad=0'))
    
    plt.tight_layout()
    plt.savefig(f'{OUTPUT_DIR}/speedup_vs_size.png', dpi=300, bbox_inches='tight')
    print(f"✓ Gráfico salvo: speedup_vs_size.png")
    plt.close()

def plot_time_vs_density(df):
    """Gráfico: Tempo vs Densidade de arestas"""
    fig, axes = plt.subplots(2, 2, figsize=(14, 12))
    axes = axes.flatten()
    
    vertices_list = sorted(df['vertices'].unique())
    
    for idx, vertices in enumerate(vertices_list):
        if idx >= 4:
            break
            
        ax = axes[idx]
        df_vertices = df[df['vertices'] == vertices]
        
        # Dados sequencial
        df_seq = df_vertices[df_vertices['version'] == 'sequential'].sort_values('density')
        # Dados CUDA
        df_cuda = df_vertices[df_vertices['version'] == 'cuda'].sort_values('density')
        
        x = np.arange(len(df_seq))
        width = 0.35
        
        bars1 = ax.bar(x - width/2, df_seq['avg_time'], width, 
                       label='CPU (Sequencial)', color=COLOR_SEQ, alpha=0.8)
        bars2 = ax.bar(x + width/2, df_cuda['avg_time'], width,
                       label='GPU (CUDA)', color=COLOR_CUDA, alpha=0.8)
        
        # Barras de erro
        ax.errorbar(x - width/2, df_seq['avg_time'], yerr=df_seq['std_time'],
                   fmt='none', ecolor='black', alpha=0.3, capsize=3)
        ax.errorbar(x + width/2, df_cuda['avg_time'], yerr=df_cuda['std_time'],
                   fmt='none', ecolor='black', alpha=0.3, capsize=3)
        
        ax.set_xlabel('Densidade de Arestas', fontweight='bold')
        ax.set_ylabel('Tempo de Execução (segundos)', fontweight='bold')
        ax.set_title(f'{vertices} Vértices', fontweight='bold')
        ax.set_xticks(x)
        ax.set_xticklabels([f'{int(d)}%' for d in df_seq['density']])
        ax.legend()
        ax.grid(True, alpha=0.3, axis='y')
    
    plt.suptitle('Tempo de Execução vs Densidade de Arestas', 
                 fontsize=16, fontweight='bold', y=0.995)
    plt.tight_layout()
    plt.savefig(f'{OUTPUT_DIR}/time_vs_density.png', dpi=300, bbox_inches='tight')
    print(f"✓ Gráfico salvo: time_vs_density.png")
    plt.close()

def plot_detailed_comparison(df):
    """Gráfico detalhado de comparação"""
    fig, ax = plt.subplots(figsize=(14, 8))
    
    # Prepara dados
    configurations = []
    seq_times = []
    cuda_times = []
    speedups = []
    
    for vertices in sorted(df['vertices'].unique()):
        for density in sorted(df['density'].unique()):
            df_config = df[(df['vertices'] == vertices) & (df['density'] == density)]
            
            seq_time = df_config[df_config['version'] == 'sequential']['avg_time'].values
            cuda_time = df_config[df_config['version'] == 'cuda']['avg_time'].values
            
            if len(seq_time) > 0 and len(cuda_time) > 0:
                configurations.append(f"{vertices}v\n{int(density)}%")
                seq_times.append(seq_time[0])
                cuda_times.append(cuda_time[0])
                speedups.append(seq_time[0] / cuda_time[0])
    
    x = np.arange(len(configurations))
    width = 0.35
    
    # Gráfico de barras
    bars1 = ax.bar(x - width/2, seq_times, width, label='CPU (Sequencial)', 
                   color=COLOR_SEQ, alpha=0.8)
    bars2 = ax.bar(x + width/2, cuda_times, width, label='GPU (CUDA)',
                   color=COLOR_CUDA, alpha=0.8)
    
    # Adiciona valores de speedup acima das barras CUDA
    for i, (bar, speedup) in enumerate(zip(bars2, speedups)):
        height = bar.get_height()
        ax.text(bar.get_x() + bar.get_width()/2., height,
                f'{speedup:.1f}x',
                ha='center', va='bottom', fontsize=8, fontweight='bold',
                color=COLOR_SPEEDUP)
    
    ax.set_xlabel('Configuração (Vértices / Densidade)', fontweight='bold', fontsize=12)
    ax.set_ylabel('Tempo de Execução (segundos)', fontweight='bold', fontsize=12)
    ax.set_title('Comparação Detalhada: CPU vs GPU (com Speedup)', 
                 fontsize=16, fontweight='bold')
    ax.set_xticks(x)
    ax.set_xticklabels(configurations, fontsize=9)
    ax.legend(fontsize=12)
    ax.grid(True, alpha=0.3, axis='y')
    ax.set_yscale('log')
    
    plt.tight_layout()
    plt.savefig(f'{OUTPUT_DIR}/detailed_comparison.png', dpi=300, bbox_inches='tight')
    print(f"✓ Gráfico salvo: detailed_comparison.png")
    plt.close()

def generate_statistics_table(df):
    """Gera tabela de estatísticas em formato texto"""
    output_file = f'{RESULTS_DIR}/statistics_table.txt'
    
    with open(output_file, 'w') as f:
        f.write("=" * 90 + "\n")
        f.write("TABELA DE RESULTADOS - PROJETO APSP\n")
        f.write("=" * 90 + "\n\n")
        
        f.write(f"{'Vértices':<10} {'Densidade':<10} {'CPU (s)':<12} {'GPU (s)':<12} {'Speedup':<10} {'Eficiência':<12}\n")
        f.write("-" * 90 + "\n")
        
        for vertices in sorted(df['vertices'].unique()):
            for density in sorted(df['density'].unique()):
                df_config = df[(df['vertices'] == vertices) & (df['density'] == density)]
                
                seq_time = df_config[df_config['version'] == 'sequential']['avg_time'].values
                cuda_time = df_config[df_config['version'] == 'cuda']['avg_time'].values
                
                if len(seq_time) > 0 and len(cuda_time) > 0:
                    speedup = seq_time[0] / cuda_time[0]
                    efficiency = speedup * 100  # Porcentagem
                    
                    f.write(f"{vertices:<10} {int(density):>3}%{'':<6} {seq_time[0]:<12.4f} "
                           f"{cuda_time[0]:<12.4f} {speedup:<10.2f} {efficiency:<12.2f}%\n")
        
        f.write("=" * 90 + "\n")
    
    print(f"✓ Tabela salva: statistics_table.txt")

def main():
    print("\n" + "="*60)
    print("  Gerador de Gráficos - Projeto APSP")
    print("="*60 + "\n")
    
    # Cria diretório de saída
    Path(OUTPUT_DIR).mkdir(parents=True, exist_ok=True)
    
    # Carrega dados
    print("Carregando dados...")
    df = load_data()
    print(f"✓ Dados carregados: {len(df)} configurações\n")
    
    # Gera gráficos
    print("Gerando gráficos...")
    plot_execution_time_vs_size(df)
    plot_speedup_vs_size(df)
    plot_time_vs_density(df)
    plot_detailed_comparison(df)
    
    # Gera tabela
    print("\nGerando tabela de estatísticas...")
    generate_statistics_table(df)
    
    print("\n" + "="*60)
    print("✓ Todos os gráficos foram gerados com sucesso!")
    print(f"  Diretório: {OUTPUT_DIR}/")
    print("="*60 + "\n")

if __name__ == "__main__":
    main()