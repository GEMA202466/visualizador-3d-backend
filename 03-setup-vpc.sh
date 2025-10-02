#!/bin/bash

# Script de Configuração VPC
# Fase 2: Configurar VPC e rede

set -e

PROJECT_NAME="visualizador-3d"
ENVIRONMENT="production"
STACK_NAME="${PROJECT_NAME}-vpc-${ENVIRONMENT}"
TEMPLATE_FILE="cloudformation/vpc-template.yaml"

echo "=== Configuração VPC para Visualizador 3D ==="
echo ""

# Verificar se as credenciais AWS estão configuradas
echo "🔐 Verificando credenciais AWS..."
if ! aws sts get-caller-identity &>/dev/null; then
    echo "❌ Credenciais AWS não configuradas. Execute 01-configure-aws.sh primeiro."
    exit 1
fi

echo "✅ Credenciais AWS válidas"
echo ""

# Verificar se o template existe
if [ ! -f "$TEMPLATE_FILE" ]; then
    echo "❌ Template CloudFormation não encontrado: $TEMPLATE_FILE"
    exit 1
fi

echo "📋 Template encontrado: $TEMPLATE_FILE"
echo ""

# Validar template CloudFormation
echo "🔍 Validando template CloudFormation..."
aws cloudformation validate-template --template-body file://$TEMPLATE_FILE > /dev/null
echo "✅ Template válido"
echo ""

# Verificar se a stack já existe
echo "🔍 Verificando se a stack já existe..."
if aws cloudformation describe-stacks --stack-name "$STACK_NAME" &>/dev/null; then
    echo "⚠️  Stack $STACK_NAME já existe."
    read -p "Deseja atualizar a stack existente? (y/n): " update_stack
    
    if [[ $update_stack == "y" || $update_stack == "Y" ]]; then
        echo "🔄 Atualizando stack existente..."
        aws cloudformation update-stack \
            --stack-name "$STACK_NAME" \
            --template-body file://$TEMPLATE_FILE \
            --parameters \
                ParameterKey=ProjectName,ParameterValue=$PROJECT_NAME \
                ParameterKey=Environment,ParameterValue=$ENVIRONMENT \
            --capabilities CAPABILITY_IAM
        
        echo "⏳ Aguardando conclusão da atualização..."
        aws cloudformation wait stack-update-complete --stack-name "$STACK_NAME"
        echo "✅ Stack atualizada com sucesso!"
    else
        echo "⏭️  Pulando atualização da stack."
    fi
else
    echo "🚀 Criando nova stack VPC..."
    aws cloudformation create-stack \
        --stack-name "$STACK_NAME" \
        --template-body file://$TEMPLATE_FILE \
        --parameters \
            ParameterKey=ProjectName,ParameterValue=$PROJECT_NAME \
            ParameterKey=Environment,ParameterValue=$ENVIRONMENT \
        --capabilities CAPABILITY_IAM \
        --tags \
            Key=Project,Value=$PROJECT_NAME \
            Key=Environment,Value=$ENVIRONMENT \
            Key=ManagedBy,Value=CloudFormation
    
    echo "⏳ Aguardando conclusão da criação da stack..."
    echo "   Isso pode levar alguns minutos..."
    aws cloudformation wait stack-create-complete --stack-name "$STACK_NAME"
    echo "✅ Stack criada com sucesso!"
fi

echo ""
echo "📊 Obtendo informações da stack..."

# Obter outputs da stack
VPC_ID=$(aws cloudformation describe-stacks \
    --stack-name "$STACK_NAME" \
    --query 'Stacks[0].Outputs[?OutputKey==`VPCId`].OutputValue' \
    --output text)

PUBLIC_SUBNET_1=$(aws cloudformation describe-stacks \
    --stack-name "$STACK_NAME" \
    --query 'Stacks[0].Outputs[?OutputKey==`PublicSubnet1Id`].OutputValue' \
    --output text)

PUBLIC_SUBNET_2=$(aws cloudformation describe-stacks \
    --stack-name "$STACK_NAME" \
    --query 'Stacks[0].Outputs[?OutputKey==`PublicSubnet2Id`].OutputValue' \
    --output text)

PRIVATE_SUBNET_1=$(aws cloudformation describe-stacks \
    --stack-name "$STACK_NAME" \
    --query 'Stacks[0].Outputs[?OutputKey==`PrivateSubnet1Id`].OutputValue' \
    --output text)

PRIVATE_SUBNET_2=$(aws cloudformation describe-stacks \
    --stack-name "$STACK_NAME" \
    --query 'Stacks[0].Outputs[?OutputKey==`PrivateSubnet2Id`].OutputValue' \
    --output text)

# Salvar configurações em arquivo para uso posterior
cat > vpc-config.env << EOF
# Configurações da VPC - Gerado automaticamente
export VPC_ID="$VPC_ID"
export PUBLIC_SUBNET_1="$PUBLIC_SUBNET_1"
export PUBLIC_SUBNET_2="$PUBLIC_SUBNET_2"
export PRIVATE_SUBNET_1="$PRIVATE_SUBNET_1"
export PRIVATE_SUBNET_2="$PRIVATE_SUBNET_2"
export PROJECT_NAME="$PROJECT_NAME"
export ENVIRONMENT="$ENVIRONMENT"
EOF

echo ""
echo "✅ Configuração VPC concluída!"
echo ""
echo "📋 Recursos criados:"
echo "  - VPC ID: $VPC_ID"
echo "  - Subnet Pública 1: $PUBLIC_SUBNET_1"
echo "  - Subnet Pública 2: $PUBLIC_SUBNET_2"
echo "  - Subnet Privada 1: $PRIVATE_SUBNET_1"
echo "  - Subnet Privada 2: $PRIVATE_SUBNET_2"
echo ""
echo "💾 Configurações salvas em: vpc-config.env"
echo ""
echo "🔧 Recursos de rede configurados:"
echo "  ✅ VPC com DNS habilitado"
echo "  ✅ 2 Subnets públicas (multi-AZ)"
echo "  ✅ 2 Subnets privadas (multi-AZ)"
echo "  ✅ Internet Gateway"
echo "  ✅ 2 NAT Gateways (alta disponibilidade)"
echo "  ✅ Route Tables configuradas"
echo "  ✅ Security Groups para ALB, Lambda e RDS"
echo "  ✅ VPC Endpoint para S3 (otimização de custos)"
echo ""
echo "Próximo passo: Execute 04-setup-domain-ssl.sh para configurar domínio e SSL"
