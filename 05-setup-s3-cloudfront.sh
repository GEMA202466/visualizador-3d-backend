#!/bin/bash

# Script de Configuração S3 e CloudFront
# Fase 4: Hospedar frontend estático em S3 e integrar com CDN

set -e

PROJECT_NAME="visualizador-3d"
ENVIRONMENT="production"
STACK_NAME="${PROJECT_NAME}-s3-cloudfront-${ENVIRONMENT}"
TEMPLATE_FILE="cloudformation/s3-cloudfront-template.yaml"

echo "=== Configuração S3 e CloudFront para Visualizador 3D ==="
echo ""

# Verificar se as credenciais AWS estão configuradas
echo "🔐 Verificando credenciais AWS..."
if ! aws sts get-caller-identity &>/dev/null; then
    echo "❌ Credenciais AWS não configuradas. Execute 01-configure-aws.sh primeiro."
    exit 1
fi

echo "✅ Credenciais AWS válidas"
echo ""

# Carregar configurações de domínio e SSL
if [ -f "domain-ssl-config.env" ]; then
    source domain-ssl-config.env
    echo "✅ Configurações de domínio carregadas"
else
    echo "❌ Arquivo domain-ssl-config.env não encontrado."
    echo "Execute 04-setup-domain-ssl.sh primeiro."
    exit 1
fi

echo ""
echo "📋 Configurações carregadas:"
echo "  - Domínio principal: $PRIMARY_DOMAIN"
echo "  - Domínio alternativo: $ALTERNATE_DOMAIN"
echo "  - Certificado SSL: $CERTIFICATE_ARN"
echo "  - Zona hospedada: $HOSTED_ZONE_ID"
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
                ParameterKey=PrimaryDomain,ParameterValue=$PRIMARY_DOMAIN \
                ParameterKey=AlternateDomain,ParameterValue=$ALTERNATE_DOMAIN \
                ParameterKey=CertificateArn,ParameterValue=$CERTIFICATE_ARN \
                ParameterKey=HostedZoneId,ParameterValue=$HOSTED_ZONE_ID \
            --capabilities CAPABILITY_IAM
        
        echo "⏳ Aguardando conclusão da atualização..."
        aws cloudformation wait stack-update-complete --stack-name "$STACK_NAME"
        echo "✅ Stack atualizada com sucesso!"
    else
        echo "⏭️  Pulando atualização da stack."
    fi
else
    echo "🚀 Criando nova stack S3 e CloudFront..."
    aws cloudformation create-stack \
        --stack-name "$STACK_NAME" \
        --template-body file://$TEMPLATE_FILE \
        --parameters \
            ParameterKey=ProjectName,ParameterValue=$PROJECT_NAME \
            ParameterKey=Environment,ParameterValue=$ENVIRONMENT \
            ParameterKey=PrimaryDomain,ParameterValue=$PRIMARY_DOMAIN \
            ParameterKey=AlternateDomain,ParameterValue=$ALTERNATE_DOMAIN \
            ParameterKey=CertificateArn,ParameterValue=$CERTIFICATE_ARN \
            ParameterKey=HostedZoneId,ParameterValue=$HOSTED_ZONE_ID \
        --capabilities CAPABILITY_IAM \
        --tags \
            Key=Project,Value=$PROJECT_NAME \
            Key=Environment,Value=$ENVIRONMENT \
            Key=ManagedBy,Value=CloudFormation
    
    echo "⏳ Aguardando conclusão da criação da stack..."
    echo "   Isso pode levar 10-15 minutos devido ao CloudFront..."
    aws cloudformation wait stack-create-complete --stack-name "$STACK_NAME"
    echo "✅ Stack criada com sucesso!"
fi

echo ""
echo "📊 Obtendo informações da stack..."

# Obter outputs da stack
BUCKET_NAME=$(aws cloudformation describe-stacks \
    --stack-name "$STACK_NAME" \
    --query 'Stacks[0].Outputs[?OutputKey==`WebsiteBucketName`].OutputValue' \
    --output text)

CLOUDFRONT_ID=$(aws cloudformation describe-stacks \
    --stack-name "$STACK_NAME" \
    --query 'Stacks[0].Outputs[?OutputKey==`CloudFrontDistributionId`].OutputValue' \
    --output text)

CLOUDFRONT_DOMAIN=$(aws cloudformation describe-stacks \
    --stack-name "$STACK_NAME" \
    --query 'Stacks[0].Outputs[?OutputKey==`CloudFrontDomainName`].OutputValue' \
    --output text)

WEBSITE_URL=$(aws cloudformation describe-stacks \
    --stack-name "$STACK_NAME" \
    --query 'Stacks[0].Outputs[?OutputKey==`WebsiteURL`].OutputValue' \
    --output text)

# Fazer build do frontend React
echo ""
echo "🔨 Fazendo build do frontend React..."
cd /home/ubuntu/visualizador-3d-online

# Verificar se o projeto existe
if [ ! -f "package.json" ]; then
    echo "❌ Projeto React não encontrado. Certifique-se de que o projeto está em /home/ubuntu/visualizador-3d-online"
    exit 1
fi

# Instalar dependências se necessário
if [ ! -d "node_modules" ]; then
    echo "📦 Instalando dependências..."
    pnpm install
fi

# Fazer build
echo "🏗️  Fazendo build de produção..."
pnpm run build

# Fazer upload para S3
echo ""
echo "📤 Fazendo upload do build para S3..."
aws s3 sync dist/ s3://$BUCKET_NAME/ --delete --cache-control "public, max-age=31536000" --exclude "*.html"
aws s3 sync dist/ s3://$BUCKET_NAME/ --delete --cache-control "public, max-age=0, must-revalidate" --include "*.html"

echo "✅ Upload concluído!"

# Invalidar cache do CloudFront
echo ""
echo "🔄 Invalidando cache do CloudFront..."
INVALIDATION_ID=$(aws cloudfront create-invalidation \
    --distribution-id "$CLOUDFRONT_ID" \
    --paths "/*" \
    --query 'Invalidation.Id' \
    --output text)

echo "✅ Invalidação criada: $INVALIDATION_ID"

# Voltar ao diretório original
cd /home/ubuntu/aws-setup

# Salvar configurações
cat > s3-cloudfront-config.env << EOF
# Configurações S3 e CloudFront - Gerado automaticamente
export BUCKET_NAME="$BUCKET_NAME"
export CLOUDFRONT_ID="$CLOUDFRONT_ID"
export CLOUDFRONT_DOMAIN="$CLOUDFRONT_DOMAIN"
export WEBSITE_URL="$WEBSITE_URL"
export PROJECT_NAME="$PROJECT_NAME"
export ENVIRONMENT="$ENVIRONMENT"
EOF

echo ""
echo "✅ Configuração S3 e CloudFront concluída!"
echo ""
echo "📋 Recursos criados:"
echo "  - Bucket S3: $BUCKET_NAME"
echo "  - CloudFront ID: $CLOUDFRONT_ID"
echo "  - CloudFront Domain: $CLOUDFRONT_DOMAIN"
echo "  - Website URL: $WEBSITE_URL"
echo ""
echo "💾 Configurações salvas em: s3-cloudfront-config.env"
echo ""
echo "🔧 Recursos configurados:"
echo "  ✅ Bucket S3 com criptografia e versionamento"
echo "  ✅ CloudFront com HTTP/2 e HTTP/3"
echo "  ✅ WAF com proteção DDoS e rate limiting"
echo "  ✅ Certificado SSL configurado"
echo "  ✅ Registros DNS apontando para CloudFront"
echo "  ✅ Cache otimizado para assets estáticos"
echo "  ✅ Logs centralizados"
echo "  ✅ Monitoramento com CloudWatch"
echo ""
echo "🌐 Seu site está disponível em: $WEBSITE_URL"
echo ""
echo "Próximo passo: Execute 06-setup-supabase-auth.sh para configurar autenticação"
