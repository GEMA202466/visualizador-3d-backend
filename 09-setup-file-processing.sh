#!/bin/bash

# Script de Configuração de Workers de Processamento
# Fase 10: Implementar fila de mensagens e workers para processamento assíncrono de arquivos 3D

set -e

PROJECT_NAME="visualizador-3d"
ENVIRONMENT="production"
STACK_NAME="${PROJECT_NAME}-processing-workers-${ENVIRONMENT}"
TEMPLATE_FILE="cloudformation/processing-workers-template.yaml"

echo "=== Configuração Workers de Processamento para Visualizador 3D ==="
echo ""

# Verificar se as credenciais AWS estão configuradas
echo "🔐 Verificando credenciais AWS..."
if ! aws sts get-caller-identity &>/dev/null; then
    echo "❌ Credenciais AWS não configuradas. Execute 01-configure-aws.sh primeiro."
    exit 1
fi

echo "✅ Credenciais AWS válidas"
echo ""

# Carregar configurações da VPC
if [ -f "vpc-config.env" ]; then
    source vpc-config.env
    echo "✅ Configurações da VPC carregadas"
else
    echo "❌ Arquivo vpc-config.env não encontrado."
    echo "Execute 03-setup-vpc.sh primeiro."
    exit 1
fi

# Carregar configurações do upload service
if [ -f "upload-service-config.env" ]; then
    source upload-service-config.env
    echo "✅ Configurações do serviço de upload carregadas"
else
    echo "❌ Arquivo upload-service-config.env não encontrado."
    echo "Execute 08-setup-upload-service.sh primeiro."
    exit 1
fi

echo ""
echo "📋 Configurações carregadas:"
echo "  - VPC ID: $VPC_ID"
echo "  - Fila de Processamento: $PROCESSING_QUEUE_URL"
echo ""

# Obter ARN da fila de processamento
PROCESSING_QUEUE_ARN=$(aws cloudformation describe-stacks \
    --stack-name "${PROJECT_NAME}-upload-service-${ENVIRONMENT}" \
    --query 'Stacks[0].Outputs[?OutputKey==`ProcessingQueueArn`].OutputValue' \
    --output text)

if [ -z "$PROCESSING_QUEUE_ARN" ]; then
    echo "❌ ARN da fila de processamento não encontrado."
    exit 1
fi

echo "✅ ARN da fila: $PROCESSING_QUEUE_ARN"

# Obter Security Group ID do Lambda
LAMBDA_SG_ID=$(aws cloudformation describe-stacks \
    --stack-name "${PROJECT_NAME}-vpc-${ENVIRONMENT}" \
    --query 'Stacks[0].Outputs[?OutputKey==`LambdaSecurityGroupId`].OutputValue' \
    --output text)

echo ""
echo "📦 Preparando layer para processamento 3D..."
mkdir -p /tmp/processing-layer/python
cd /tmp/processing-layer/python

# Criar requirements.txt para as dependências
cat > requirements.txt << 'EOF'
supabase==1.2.0
Pillow==10.0.0
numpy==1.24.3
trimesh==3.23.5
pygltflib==1.16.1
EOF

# Instalar dependências
echo "📥 Instalando dependências Python..."
pip install -r requirements.txt -t .

# Criar zip do layer
cd /tmp/processing-layer
zip -r processing-layer.zip python/

# Criar bucket temporário para o layer se não existir
LAYER_BUCKET="${PROJECT_NAME}-processing-layers-${ENVIRONMENT}-$(aws sts get-caller-identity --query Account --output text)"

if ! aws s3 ls "s3://$LAYER_BUCKET" 2>/dev/null; then
    echo "🪣 Criando bucket temporário para layer..."
    aws s3 mb "s3://$LAYER_BUCKET"
fi

# Upload do layer
echo "📤 Fazendo upload do layer..."
aws s3 cp processing-layer.zip "s3://$LAYER_BUCKET/"

cd /home/ubuntu/aws-setup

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
                ParameterKey=VPCId,ParameterValue=$VPC_ID \
                ParameterKey=PrivateSubnet1Id,ParameterValue=$PRIVATE_SUBNET_1 \
                ParameterKey=PrivateSubnet2Id,ParameterValue=$PRIVATE_SUBNET_2 \
                ParameterKey=LambdaSecurityGroupId,ParameterValue=$LAMBDA_SG_ID \
                ParameterKey=ProcessingQueueArn,ParameterValue=$PROCESSING_QUEUE_ARN \
            --capabilities CAPABILITY_NAMED_IAM
        
        echo "⏳ Aguardando conclusão da atualização..."
        aws cloudformation wait stack-update-complete --stack-name "$STACK_NAME"
        echo "✅ Stack atualizada com sucesso!"
    else
        echo "⏭️  Pulando atualização da stack."
    fi
else
    echo "🚀 Criando nova stack de workers de processamento..."
    aws cloudformation create-stack \
        --stack-name "$STACK_NAME" \
        --template-body file://$TEMPLATE_FILE \
        --parameters \
            ParameterKey=ProjectName,ParameterValue=$PROJECT_NAME \
            ParameterKey=Environment,ParameterValue=$ENVIRONMENT \
            ParameterKey=VPCId,ParameterValue=$VPC_ID \
            ParameterKey=PrivateSubnet1Id,ParameterValue=$PRIVATE_SUBNET_1 \
            ParameterKey=PrivateSubnet2Id,ParameterValue=$PRIVATE_SUBNET_2 \
            ParameterKey=LambdaSecurityGroupId,ParameterValue=$LAMBDA_SG_ID \
            ParameterKey=ProcessingQueueArn,ParameterValue=$PROCESSING_QUEUE_ARN \
        --capabilities CAPABILITY_NAMED_IAM \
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
MAIN_WORKER_ARN=$(aws cloudformation describe-stacks \
    --stack-name "$STACK_NAME" \
    --query 'Stacks[0].Outputs[?OutputKey==`MainProcessingWorkerArn`].OutputValue' \
    --output text)

CONVERSION_WORKER_ARN=$(aws cloudformation describe-stacks \
    --stack-name "$STACK_NAME" \
    --query 'Stacks[0].Outputs[?OutputKey==`ConversionWorkerArn`].OutputValue' \
    --output text)

THUMBNAIL_WORKER_ARN=$(aws cloudformation describe-stacks \
    --stack-name "$STACK_NAME" \
    --query 'Stacks[0].Outputs[?OutputKey==`ThumbnailWorkerArn`].OutputValue' \
    --output text)

PROCESSING_LAYER_ARN=$(aws cloudformation describe-stacks \
    --stack-name "$STACK_NAME" \
    --query 'Stacks[0].Outputs[?OutputKey==`ProcessingLayerArn`].OutputValue' \
    --output text)

# Limpar arquivos temporários
rm -rf /tmp/processing-layer

# Salvar configurações
cat > processing-workers-config.env << EOF
# Configurações Workers de Processamento - Gerado automaticamente
export MAIN_WORKER_ARN="$MAIN_WORKER_ARN"
export CONVERSION_WORKER_ARN="$CONVERSION_WORKER_ARN"
export THUMBNAIL_WORKER_ARN="$THUMBNAIL_WORKER_ARN"
export PROCESSING_LAYER_ARN="$PROCESSING_LAYER_ARN"
export PROJECT_NAME="$PROJECT_NAME"
export ENVIRONMENT="$ENVIRONMENT"
EOF

echo ""
echo "✅ Configuração Workers de Processamento concluída!"
echo ""
echo "📋 Recursos criados:"
echo "  - Worker Principal: $MAIN_WORKER_ARN"
echo "  - Worker de Conversão: $CONVERSION_WORKER_ARN"
echo "  - Worker de Thumbnails: $THUMBNAIL_WORKER_ARN"
echo "  - Layer de Processamento: $PROCESSING_LAYER_ARN"
echo ""
echo "💾 Configurações salvas em: processing-workers-config.env"
echo ""
echo "🔧 Recursos configurados:"
echo "  ✅ Workers Lambda especializados para processamento 3D"
echo "  ✅ Event Source Mapping SQS → Lambda automático"
echo "  ✅ Processamento assíncrono com retry automático"
echo "  ✅ Dead Letter Queue para falhas persistentes"
echo "  ✅ Bibliotecas 3D (trimesh, pygltflib) instaladas"
echo "  ✅ Geração automática de thumbnails"
echo "  ✅ Conversão de formatos (OBJ/FBX → GLTF)"
echo "  ✅ Extração de metadados de modelos 3D"
echo "  ✅ Monitoramento com CloudWatch Alarms"
echo "  ✅ Logs centralizados para debugging"
echo ""
echo "⚡ Capacidade de processamento:"
echo "  - Até 1000 execuções simultâneas por worker"
echo "  - Timeout de 15 minutos para arquivos grandes"
echo "  - Memória otimizada (3GB) para processamento intensivo"
echo "  - Retry automático em caso de falhas temporárias"
echo ""
echo "Próximo passo: Execute 10-integrate-3d-viewer.sh para integrar o visualizador 3D"
