#!/bin/bash

# Script de Configuração Stripe Payments
# Fase 6: Implementar microsserviço de pagamentos (Stripe)

set -e

PROJECT_NAME="visualizador-3d"
ENVIRONMENT="production"
STACK_NAME="${PROJECT_NAME}-payments-${ENVIRONMENT}"
TEMPLATE_FILE="cloudformation/payments-lambda-template.yaml"

echo "=== Configuração Stripe Payments para Visualizador 3D ==="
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
echo "📦 Preparando layer para dependências..."
mkdir -p /tmp/lambda-layer/nodejs
cd /tmp/lambda-layer/nodejs

# Criar package.json para as dependências
cat > package.json << 'EOF'
{
  "name": "payments-layer",
  "version": "1.0.0",
  "dependencies": {
    "stripe": "^14.0.0",
    "@supabase/supabase-js": "^2.38.0"
  }
}
EOF

# Instalar dependências
echo "📥 Instalando dependências..."
npm install --production

# Criar zip do layer
cd /tmp/lambda-layer
zip -r payments-layer.zip nodejs/

# Criar bucket temporário para o layer se não existir
LAYER_BUCKET="${PROJECT_NAME}-lambda-layers-${ENVIRONMENT}-$(aws sts get-caller-identity --query Account --output text)"

if ! aws s3 ls "s3://$LAYER_BUCKET" 2>/dev/null; then
    echo "🪣 Criando bucket temporário para layer..."
    aws s3 mb "s3://$LAYER_BUCKET"
fi

# Upload do layer
echo "📤 Fazendo upload do layer..."
aws s3 cp payments-layer.zip "s3://$LAYER_BUCKET/"

cd /home/ubuntu/aws-setup

# Configurar parâmetros SSM para Supabase
echo "⚙️  Configurando parâmetros SSM..."
read -p "Digite a URL do Supabase (ex: https://seu-projeto.supabase.co): " SUPABASE_URL
read -s -p "Digite a Service Key do Supabase: " SUPABASE_SERVICE_KEY
echo ""
read -p "Digite a URL do frontend (ex: https://seu-dominio.com): " FRONTEND_URL

# Criar parâmetros SSM
aws ssm put-parameter \
    --name "/${PROJECT_NAME}/supabase/url" \
    --value "$SUPABASE_URL" \
    --type "String" \
    --overwrite || true

aws ssm put-parameter \
    --name "/${PROJECT_NAME}/supabase/service-key" \
    --value "$SUPABASE_SERVICE_KEY" \
    --type "SecureString" \
    --overwrite || true

aws ssm put-parameter \
    --name "/${PROJECT_NAME}/frontend/url" \
    --value "$FRONTEND_URL" \
    --type "String" \
    --overwrite || true

echo "✅ Parâmetros SSM configurados"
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
    echo "🚀 Criando nova stack de pagamentos..."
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
PAYMENTS_API_URL=$(aws cloudformation describe-stacks \
    --stack-name "$STACK_NAME" \
    --query 'Stacks[0].Outputs[?OutputKey==`PaymentsAPIUrl`].OutputValue' \
    --output text)

STRIPE_SECRETS_ARN=$(aws cloudformation describe-stacks \
    --stack-name "$STACK_NAME" \
    --query 'Stacks[0].Outputs[?OutputKey==`StripeSecretsArn`].OutputValue' \
    --output text)

# Configurar chaves do Stripe
echo ""
echo "🔑 Configuração das chaves do Stripe"
echo "⚠️  IMPORTANTE: Você precisa configurar as chaves reais do Stripe no Secrets Manager"
echo ""
read -p "Digite sua chave secreta do Stripe (sk_live_...): " STRIPE_SECRET_KEY
read -p "Digite o webhook secret do Stripe (whsec_...): " STRIPE_WEBHOOK_SECRET

# Atualizar secrets do Stripe
aws secretsmanager update-secret \
    --secret-id "$STRIPE_SECRETS_ARN" \
    --secret-string "{\"stripe_secret_key\":\"$STRIPE_SECRET_KEY\",\"stripe_webhook_secret\":\"$STRIPE_WEBHOOK_SECRET\"}"

echo "✅ Chaves do Stripe configuradas no Secrets Manager"

# Limpar arquivos temporários
rm -rf /tmp/lambda-layer

# Salvar configurações
cat > stripe-payments-config.env << EOF
# Configurações Stripe Payments - Gerado automaticamente
export PAYMENTS_API_URL="$PAYMENTS_API_URL"
export STRIPE_SECRETS_ARN="$STRIPE_SECRETS_ARN"
export PROJECT_NAME="$PROJECT_NAME"
export ENVIRONMENT="$ENVIRONMENT"
EOF

echo ""
echo "✅ Configuração Stripe Payments concluída!"
echo ""
echo "📋 Recursos criados:"
echo "  - API de Pagamentos: $PAYMENTS_API_URL"
echo "  - Secrets Manager: $STRIPE_SECRETS_ARN"
echo "  - Lambda Checkout: ${PROJECT_NAME}-create-checkout-${ENVIRONMENT}"
echo "  - Lambda Webhook: ${PROJECT_NAME}-stripe-webhook-${ENVIRONMENT}"
echo ""
echo "💾 Configurações salvas em: stripe-payments-config.env"
echo ""
echo "🔧 Recursos configurados:"
echo "  ✅ Funções Lambda para checkout e webhooks"
echo "  ✅ API Gateway com endpoints seguros"
echo "  ✅ Secrets Manager para chaves do Stripe"
echo "  ✅ Parâmetros SSM para configurações"
echo "  ✅ Layer com dependências otimizadas"
echo "  ✅ VPC e security groups configurados"
echo ""
echo "🔗 Próximos passos manuais no Stripe:"
echo "1. Configure o webhook endpoint: ${PAYMENTS_API_URL}/webhook"
echo "2. Selecione os eventos: checkout.session.completed, invoice.payment_succeeded, invoice.payment_failed, customer.subscription.deleted"
echo "3. Crie os produtos e preços no dashboard do Stripe"
echo "4. Anote os Price IDs para configurar no frontend"
echo ""
echo "Próximo passo: Execute 08-setup-upload-service.sh para configurar upload de arquivos"
