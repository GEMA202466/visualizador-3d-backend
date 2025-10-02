#!/bin/bash

# Script de Configuração do Serviço de Upload
# Fase 7: Implementar microsserviço de upload com funções serverless e URLs pré-assinadas

set -e

PROJECT_NAME="visualizador-3d"
ENVIRONMENT="production"
STACK_NAME="${PROJECT_NAME}-upload-service-${ENVIRONMENT}"
TEMPLATE_FILE="cloudformation/upload-service-template.yaml"

echo "=== Configuração Serviço de Upload para Visualizador 3D ==="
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

echo ""
echo "📋 Configurações da VPC:"
echo "  - VPC ID: $VPC_ID"
echo "  - Subnet Privada 1: $PRIVATE_SUBNET_1"
echo "  - Subnet Privada 2: $PRIVATE_SUBNET_2"
echo ""

# Obter Security Group ID do Lambda
LAMBDA_SG_ID=$(aws cloudformation describe-stacks \
    --stack-name "${PROJECT_NAME}-vpc-${ENVIRONMENT}" \
    --query 'Stacks[0].Outputs[?OutputKey==`LambdaSecurityGroupId`].OutputValue' \
    --output text)

if [ -z "$LAMBDA_SG_ID" ]; then
    echo "❌ Security Group do Lambda não encontrado. Verifique se a stack VPC foi criada corretamente."
    exit 1
fi

echo "✅ Security Group do Lambda: $LAMBDA_SG_ID"
echo ""

# Criar layer para dependências do Lambda
echo "📦 Preparando layer para dependências do upload..."
mkdir -p /tmp/upload-layer/nodejs
cd /tmp/upload-layer/nodejs

# Criar package.json para as dependências
cat > package.json << 'EOF'
{
  "name": "upload-layer",
  "version": "1.0.0",
  "dependencies": {
    "@supabase/supabase-js": "^2.38.0",
    "uuid": "^9.0.0",
    "sharp": "^0.32.0"
  }
}
EOF

# Instalar dependências
echo "📥 Instalando dependências..."
npm install --production

# Criar zip do layer
cd /tmp/upload-layer
zip -r upload-layer.zip nodejs/

# Criar bucket temporário para o layer se não existir
LAYER_BUCKET="${PROJECT_NAME}-lambda-layers-${ENVIRONMENT}-$(aws sts get-caller-identity --query Account --output text)"

if ! aws s3 ls "s3://$LAYER_BUCKET" 2>/dev/null; then
    echo "🪣 Criando bucket temporário para layer..."
    aws s3 mb "s3://$LAYER_BUCKET"
fi

# Upload do layer
echo "📤 Fazendo upload do layer..."
aws s3 cp upload-layer.zip "s3://$LAYER_BUCKET/"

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
            --capabilities CAPABILITY_NAMED_IAM
        
        echo "⏳ Aguardando conclusão da atualização..."
        aws cloudformation wait stack-update-complete --stack-name "$STACK_NAME"
        echo "✅ Stack atualizada com sucesso!"
    else
        echo "⏭️  Pulando atualização da stack."
    fi
else
    echo "🚀 Criando nova stack de upload..."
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
FILES_BUCKET=$(aws cloudformation describe-stacks \
    --stack-name "$STACK_NAME" \
    --query 'Stacks[0].Outputs[?OutputKey==`FilesBucketName`].OutputValue' \
    --output text)

THUMBNAILS_BUCKET=$(aws cloudformation describe-stacks \
    --stack-name "$STACK_NAME" \
    --query 'Stacks[0].Outputs[?OutputKey==`ThumbnailsBucketName`].OutputValue' \
    --output text)

UPLOAD_API_URL=$(aws cloudformation describe-stacks \
    --stack-name "$STACK_NAME" \
    --query 'Stacks[0].Outputs[?OutputKey==`UploadAPIUrl`].OutputValue' \
    --output text)

PROCESSING_QUEUE_URL=$(aws cloudformation describe-stacks \
    --stack-name "$STACK_NAME" \
    --query 'Stacks[0].Outputs[?OutputKey==`ProcessingQueueUrl`].OutputValue' \
    --output text)

# Atualizar layer das funções Lambda
echo ""
echo "🔄 Atualizando layer das funções Lambda..."

# Criar layer
LAYER_ARN=$(aws lambda publish-layer-version \
    --layer-name "${PROJECT_NAME}-upload-layer-${ENVIRONMENT}" \
    --description "Dependências para serviço de upload" \
    --content S3Bucket=$LAYER_BUCKET,S3Key=upload-layer.zip \
    --compatible-runtimes nodejs18.x \
    --query 'LayerVersionArn' \
    --output text)

echo "✅ Layer criado: $LAYER_ARN"

# Atualizar funções Lambda para usar o layer
echo "🔄 Atualizando funções Lambda..."

aws lambda update-function-configuration \
    --function-name "${PROJECT_NAME}-generate-upload-url-${ENVIRONMENT}" \
    --layers "$LAYER_ARN" > /dev/null

aws lambda update-function-configuration \
    --function-name "${PROJECT_NAME}-process-upload-${ENVIRONMENT}" \
    --layers "$LAYER_ARN" > /dev/null

echo "✅ Funções Lambda atualizadas"

# Limpar arquivos temporários
rm -rf /tmp/upload-layer

# Salvar configurações
cat > upload-service-config.env << EOF
# Configurações Serviço de Upload - Gerado automaticamente
export FILES_BUCKET="$FILES_BUCKET"
export THUMBNAILS_BUCKET="$THUMBNAILS_BUCKET"
export UPLOAD_API_URL="$UPLOAD_API_URL"
export PROCESSING_QUEUE_URL="$PROCESSING_QUEUE_URL"
export LAYER_ARN="$LAYER_ARN"
export PROJECT_NAME="$PROJECT_NAME"
export ENVIRONMENT="$ENVIRONMENT"
EOF

echo ""
echo "✅ Configuração Serviço de Upload concluída!"
echo ""
echo "📋 Recursos criados:"
echo "  - Bucket de Arquivos: $FILES_BUCKET"
echo "  - Bucket de Thumbnails: $THUMBNAILS_BUCKET"
echo "  - API de Upload: $UPLOAD_API_URL"
echo "  - Fila de Processamento: $PROCESSING_QUEUE_URL"
echo "  - Layer Lambda: $LAYER_ARN"
echo ""
echo "💾 Configurações salvas em: upload-service-config.env"
echo ""
echo "🔧 Recursos configurados:"
echo "  ✅ S3 buckets com lifecycle policies otimizadas"
echo "  ✅ URLs pré-assinadas para upload direto"
echo "  ✅ Validação de tipos e tamanhos de arquivo"
echo "  ✅ Verificação de limites de usuário"
echo "  ✅ Processamento assíncrono com SQS"
echo "  ✅ Notificações automáticas S3 → Lambda"
echo "  ✅ CORS configurado para frontend"
echo "  ✅ Dead Letter Queue para falhas"
echo ""
echo "📡 Endpoints disponíveis:"
echo "  - POST ${UPLOAD_API_URL}/upload-url (gerar URL de upload)"
echo ""
echo "Próximo passo: Execute 09-setup-file-processing.sh para configurar processamento de arquivos"
