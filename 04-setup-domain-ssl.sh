#!/bin/bash

# Script de Configuração de Domínio e SSL
# Fase 3: Configurar domínio, DNS e SSL/TLS

set -e

PROJECT_NAME="visualizador-3d"
ENVIRONMENT="production"

echo "=== Configuração de Domínio e SSL para Visualizador 3D ==="
echo ""

# Verificar se as credenciais AWS estão configuradas
echo "🔐 Verificando credenciais AWS..."
if ! aws sts get-caller-identity &>/dev/null; then
    echo "❌ Credenciais AWS não configuradas. Execute 01-configure-aws.sh primeiro."
    exit 1
fi

echo "✅ Credenciais AWS válidas"
echo ""

# Solicitar informações do domínio
echo "🌐 Configuração do Domínio"
echo ""
read -p "Digite o nome do domínio (ex: visualizador3d.com): " DOMAIN_NAME
read -p "Deseja usar 'www' como subdomínio principal? (y/n): " USE_WWW

if [[ $USE_WWW == "y" || $USE_WWW == "Y" ]]; then
    PRIMARY_DOMAIN="www.$DOMAIN_NAME"
    ALTERNATE_DOMAIN="$DOMAIN_NAME"
else
    PRIMARY_DOMAIN="$DOMAIN_NAME"
    ALTERNATE_DOMAIN="www.$DOMAIN_NAME"
fi

echo ""
echo "📋 Configuração do domínio:"
echo "  - Domínio principal: $PRIMARY_DOMAIN"
echo "  - Domínio alternativo: $ALTERNATE_DOMAIN"
echo ""

# Verificar se o domínio já está registrado no Route 53
echo "🔍 Verificando se o domínio está no Route 53..."
HOSTED_ZONE_ID=""

if aws route53 list-hosted-zones-by-name --dns-name "$DOMAIN_NAME" --query "HostedZones[?Name=='$DOMAIN_NAME.']" --output text | grep -q "$DOMAIN_NAME"; then
    HOSTED_ZONE_ID=$(aws route53 list-hosted-zones-by-name --dns-name "$DOMAIN_NAME" --query "HostedZones[?Name=='$DOMAIN_NAME.'].Id" --output text | cut -d'/' -f3)
    echo "✅ Zona hospedada encontrada: $HOSTED_ZONE_ID"
else
    echo "⚠️  Zona hospedada não encontrada para $DOMAIN_NAME"
    read -p "Deseja criar uma nova zona hospedada? (y/n): " CREATE_ZONE
    
    if [[ $CREATE_ZONE == "y" || $CREATE_ZONE == "Y" ]]; then
        echo "🚀 Criando zona hospedada..."
        HOSTED_ZONE_ID=$(aws route53 create-hosted-zone \
            --name "$DOMAIN_NAME" \
            --caller-reference "$(date +%s)" \
            --hosted-zone-config Comment="Zona para $PROJECT_NAME" \
            --query 'HostedZone.Id' \
            --output text | cut -d'/' -f3)
        
        echo "✅ Zona hospedada criada: $HOSTED_ZONE_ID"
        
        # Obter name servers
        NAME_SERVERS=$(aws route53 get-hosted-zone --id "$HOSTED_ZONE_ID" --query 'DelegationSet.NameServers' --output text)
        
        echo ""
        echo "🔧 IMPORTANTE: Configure os seguintes name servers no seu registrador de domínio:"
        echo "$NAME_SERVERS" | tr '\t' '\n' | sed 's/^/  - /'
        echo ""
        read -p "Pressione Enter após configurar os name servers..."
    else
        echo "❌ Zona hospedada é necessária para continuar. Saindo..."
        exit 1
    fi
fi

# Solicitar certificado SSL via ACM
echo ""
echo "🔒 Solicitando certificado SSL..."

# Verificar se já existe um certificado para o domínio
CERT_ARN=$(aws acm list-certificates \
    --query "CertificateSummaryList[?DomainName=='$PRIMARY_DOMAIN'].CertificateArn" \
    --output text)

if [ -n "$CERT_ARN" ] && [ "$CERT_ARN" != "None" ]; then
    echo "✅ Certificado SSL já existe: $CERT_ARN"
else
    echo "🚀 Solicitando novo certificado SSL..."
    CERT_ARN=$(aws acm request-certificate \
        --domain-name "$PRIMARY_DOMAIN" \
        --subject-alternative-names "$ALTERNATE_DOMAIN" \
        --validation-method DNS \
        --query 'CertificateArn' \
        --output text)
    
    echo "✅ Certificado solicitado: $CERT_ARN"
    
    # Aguardar informações de validação
    echo "⏳ Aguardando informações de validação DNS..."
    sleep 10
    
    # Obter registros de validação DNS
    VALIDATION_RECORDS=$(aws acm describe-certificate \
        --certificate-arn "$CERT_ARN" \
        --query 'Certificate.DomainValidationOptions[*].ResourceRecord' \
        --output json)
    
    echo "🔧 Criando registros DNS para validação..."
    
    # Criar registros DNS para validação
    echo "$VALIDATION_RECORDS" | jq -r '.[] | "\(.Name) \(.Type) \(.Value)"' | while read name type value; do
        if [ -n "$name" ] && [ -n "$type" ] && [ -n "$value" ]; then
            echo "  Criando registro: $name ($type)"
            
            # Criar arquivo JSON para o registro
            cat > /tmp/dns-record.json << EOF
{
    "Changes": [{
        "Action": "CREATE",
        "ResourceRecordSet": {
            "Name": "$name",
            "Type": "$type",
            "TTL": 300,
            "ResourceRecords": [{
                "Value": "$value"
            }]
        }
    }]
}
EOF
            
            # Criar o registro DNS
            aws route53 change-resource-record-sets \
                --hosted-zone-id "$HOSTED_ZONE_ID" \
                --change-batch file:///tmp/dns-record.json > /dev/null
        fi
    done
    
    echo "✅ Registros DNS de validação criados"
    echo "⏳ Aguardando validação do certificado (isso pode levar alguns minutos)..."
    
    # Aguardar validação do certificado
    aws acm wait certificate-validated --certificate-arn "$CERT_ARN"
    echo "✅ Certificado SSL validado e emitido!"
fi

# Salvar configurações
cat > domain-ssl-config.env << EOF
# Configurações de Domínio e SSL - Gerado automaticamente
export DOMAIN_NAME="$DOMAIN_NAME"
export PRIMARY_DOMAIN="$PRIMARY_DOMAIN"
export ALTERNATE_DOMAIN="$ALTERNATE_DOMAIN"
export HOSTED_ZONE_ID="$HOSTED_ZONE_ID"
export CERTIFICATE_ARN="$CERT_ARN"
export PROJECT_NAME="$PROJECT_NAME"
export ENVIRONMENT="$ENVIRONMENT"
EOF

# Limpar arquivos temporários
rm -f /tmp/dns-record.json

echo ""
echo "✅ Configuração de Domínio e SSL concluída!"
echo ""
echo "📋 Recursos configurados:"
echo "  - Domínio principal: $PRIMARY_DOMAIN"
echo "  - Domínio alternativo: $ALTERNATE_DOMAIN"
echo "  - Zona hospedada: $HOSTED_ZONE_ID"
echo "  - Certificado SSL: $CERT_ARN"
echo ""
echo "💾 Configurações salvas em: domain-ssl-config.env"
echo ""
echo "🔧 Próximos passos automáticos:"
echo "  ✅ Zona DNS configurada no Route 53"
echo "  ✅ Certificado SSL válido emitido"
echo "  ✅ Validação DNS automática"
echo ""
echo "Próximo passo: Execute 05-setup-s3-cloudfront.sh para configurar hospedagem estática"
