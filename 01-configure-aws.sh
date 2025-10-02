#!/bin/bash

# Script de Configuração Inicial da AWS
# Fase 1: Configurar a conta de nuvem e IAM

set -e

echo "=== Configuração Inicial da AWS ==="
echo "Este script configura as credenciais e políticas básicas da AWS"
echo ""

# Verificar se o AWS CLI está instalado
if ! command -v aws &> /dev/null; then
    echo "❌ AWS CLI não encontrado. Por favor, instale o AWS CLI primeiro."
    exit 1
fi

echo "✅ AWS CLI encontrado: $(aws --version)"
echo ""

# Configurar credenciais AWS (interativo)
echo "📋 Configurando credenciais AWS..."
echo "Você precisará fornecer:"
echo "  - AWS Access Key ID"
echo "  - AWS Secret Access Key"
echo "  - Região padrão (recomendado: us-east-1 ou sa-east-1 para Brasil)"
echo "  - Formato de saída (recomendado: json)"
echo ""

read -p "Deseja configurar as credenciais agora? (y/n): " configure_creds

if [[ $configure_creds == "y" || $configure_creds == "Y" ]]; then
    aws configure
else
    echo "⚠️  Configuração de credenciais pulada. Configure manualmente com 'aws configure'"
fi

echo ""
echo "🔐 Verificando configuração atual..."
aws sts get-caller-identity 2>/dev/null && echo "✅ Credenciais válidas" || echo "❌ Credenciais inválidas ou não configuradas"

echo ""
echo "📁 Criando estrutura de diretórios do projeto..."
mkdir -p ~/visualizador-3d-infrastructure/{terraform,cloudformation,scripts,policies}

echo ""
echo "✅ Configuração inicial concluída!"
echo ""
echo "Próximos passos:"
echo "1. Execute o script 02-create-iam-policies.sh para criar as políticas IAM"
echo "2. Execute o script 03-setup-vpc.sh para configurar a VPC"
echo "3. Continue com os demais scripts na ordem numérica"
