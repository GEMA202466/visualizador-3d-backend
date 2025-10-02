#!/bin/bash

# Script de Configuração IAM
# Fase 1: Criar políticas e roles IAM necessárias

set -e

PROJECT_NAME="visualizador-3d"
POLICY_NAME="${PROJECT_NAME}-deployment-policy"
ROLE_NAME="${PROJECT_NAME}-deployment-role"

echo "=== Configuração IAM para Visualizador 3D ==="
echo ""

# Verificar se as credenciais AWS estão configuradas
echo "🔐 Verificando credenciais AWS..."
if ! aws sts get-caller-identity &>/dev/null; then
    echo "❌ Credenciais AWS não configuradas. Execute 01-configure-aws.sh primeiro."
    exit 1
fi

echo "✅ Credenciais AWS válidas"
echo ""

# Criar política IAM
echo "📋 Criando política IAM: $POLICY_NAME"
POLICY_ARN=$(aws iam create-policy \
    --policy-name "$POLICY_NAME" \
    --policy-document file://policies/visualizador-3d-policies.json \
    --description "Política para deployment do Visualizador 3D" \
    --query 'Policy.Arn' \
    --output text 2>/dev/null || \
    aws iam get-policy \
    --policy-arn "arn:aws:iam::$(aws sts get-caller-identity --query Account --output text):policy/$POLICY_NAME" \
    --query 'Policy.Arn' \
    --output text)

echo "✅ Política criada/encontrada: $POLICY_ARN"

# Criar trust policy para a role
cat > /tmp/trust-policy.json << EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Service": [
          "lambda.amazonaws.com",
          "apigateway.amazonaws.com",
          "ec2.amazonaws.com"
        ]
      },
      "Action": "sts:AssumeRole"
    },
    {
      "Effect": "Allow",
      "Principal": {
        "AWS": "arn:aws:iam::$(aws sts get-caller-identity --query Account --output text):root"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
EOF

# Criar role IAM
echo "👤 Criando role IAM: $ROLE_NAME"
ROLE_ARN=$(aws iam create-role \
    --role-name "$ROLE_NAME" \
    --assume-role-policy-document file:///tmp/trust-policy.json \
    --description "Role para deployment do Visualizador 3D" \
    --query 'Role.Arn' \
    --output text 2>/dev/null || \
    aws iam get-role \
    --role-name "$ROLE_NAME" \
    --query 'Role.Arn' \
    --output text)

echo "✅ Role criada/encontrada: $ROLE_ARN"

# Anexar política à role
echo "🔗 Anexando política à role..."
aws iam attach-role-policy \
    --role-name "$ROLE_NAME" \
    --policy-arn "$POLICY_ARN"

echo "✅ Política anexada à role"

# Criar usuário para deployment (opcional)
echo ""
read -p "Deseja criar um usuário específico para deployment? (y/n): " create_user

if [[ $create_user == "y" || $create_user == "Y" ]]; then
    USER_NAME="${PROJECT_NAME}-deployment-user"
    
    echo "👤 Criando usuário: $USER_NAME"
    aws iam create-user \
        --user-name "$USER_NAME" \
        --path "/visualizador-3d/" 2>/dev/null || echo "Usuário já existe"
    
    # Anexar política ao usuário
    aws iam attach-user-policy \
        --user-name "$USER_NAME" \
        --policy-arn "$POLICY_ARN"
    
    echo "🔑 Criando chaves de acesso para o usuário..."
    ACCESS_KEYS=$(aws iam create-access-key --user-name "$USER_NAME" --output json)
    
    echo ""
    echo "🔐 IMPORTANTE: Salve estas credenciais em local seguro!"
    echo "Access Key ID: $(echo $ACCESS_KEYS | jq -r '.AccessKey.AccessKeyId')"
    echo "Secret Access Key: $(echo $ACCESS_KEYS | jq -r '.AccessKey.SecretAccessKey')"
    echo ""
    echo "⚠️  Estas credenciais não serão mostradas novamente!"
fi

# Limpar arquivos temporários
rm -f /tmp/trust-policy.json

echo ""
echo "✅ Configuração IAM concluída!"
echo ""
echo "Recursos criados:"
echo "  - Política: $POLICY_ARN"
echo "  - Role: $ROLE_ARN"
if [[ $create_user == "y" || $create_user == "Y" ]]; then
    echo "  - Usuário: $USER_NAME"
fi
echo ""
echo "Próximo passo: Execute 03-setup-vpc.sh para configurar a VPC"
