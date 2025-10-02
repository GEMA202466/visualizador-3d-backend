# Visualizador 3D - Backend Infrastructure

Infraestrutura AWS escalável para plataforma de visualização 3D online. Suporta 1000+ usuários simultâneos com arquitetura serverless.

## 🚀 Arquitetura

- **VPC Multi-AZ** com alta disponibilidade
- **CDN Global** via CloudFront (400+ edge locations)
- **Storage Otimizado** S3 com lifecycle policies
- **Processamento Assíncrono** Lambda workers
- **Autenticação** via Supabase
- **Pagamentos** via Stripe
- **Monitoramento** CloudWatch + alertas

## 📦 Componentes

### Scripts de Deploy
- `01-configure-aws.sh` - Configuração inicial AWS
- `02-create-iam-policies.sh` - Políticas IAM
- `03-setup-vpc.sh` - Infraestrutura de rede
- `04-setup-domain-ssl.sh` - DNS e SSL/TLS
- `05-setup-s3-cloudfront.sh` - Frontend + CDN
- `06-setup-supabase-auth.sh` - Autenticação
- `07-setup-stripe-payments.sh` - Pagamentos
- `08-setup-upload-service.sh` - Upload de arquivos
- `09-setup-file-processing.sh` - Processamento 3D
- `10-integrate-3d-viewer.sh` - Integração visualizador

### Templates CloudFormation
- `vpc-template.yaml` - VPC e networking
- `s3-cloudfront-template.yaml` - Frontend hosting
- `payments-lambda-template.yaml` - Sistema pagamentos
- `upload-service-template.yaml` - Serviço upload
- `processing-workers-template.yaml` - Workers processamento

## 🛠️ Instalação

### Pré-requisitos
- AWS CLI configurado
- Conta AWS com permissões administrativas
- Domínio registrado (opcional)

### Deploy Rápido
```bash
# 1. Configurar AWS
./01-configure-aws.sh

# 2. Criar políticas IAM
./02-create-iam-policies.sh

# 3. Setup VPC
./03-setup-vpc.sh

# 4. Configurar domínio (opcional)
./04-setup-domain-ssl.sh

# 5. Deploy frontend
./05-setup-s3-cloudfront.sh

# 6-10. Configurar serviços
./06-setup-supabase-auth.sh
./07-setup-stripe-payments.sh
./08-setup-upload-service.sh
./09-setup-file-processing.sh
./10-integrate-3d-viewer.sh
```

## 📊 Capacidades

### Escalabilidade
- **Usuários simultâneos**: 10.000+
- **Uploads diários**: 10.000 arquivos (50MB cada)
- **Throughput**: 500GB/dia
- **Disponibilidade**: 99.9%+

### Performance
- **Latência global**: <100ms
- **API response**: <200ms
- **Upload speed**: Limitado pela conexão
- **Processing**: 2-5min para arquivos 3D

### Custos (1000 usuários/mês)
- **Infraestrutura**: $200-300/mês
- **Storage (500GB)**: $50-80/mês
- **Transfer (1TB)**: $90-120/mês
- **Processing**: $100-150/mês
- **Total**: $440-650/mês

## 🔧 Configuração

### Variáveis de Ambiente
Copie e configure os arquivos `.env`:
```bash
# AWS
AWS_REGION=us-east-1
AWS_ACCOUNT_ID=123456789012

# Supabase
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_ANON_KEY=your-anon-key

# Stripe
STRIPE_PUBLISHABLE_KEY=pk_live_...
STRIPE_SECRET_KEY=sk_live_...
```

### Domínio Personalizado
1. Registre um domínio
2. Configure Route 53
3. Execute `./04-setup-domain-ssl.sh`

## 📈 Monitoramento

### CloudWatch Dashboards
- Métricas de performance
- Alertas automáticos
- Logs centralizados
- Cost monitoring

### Alertas Configurados
- CPU > 80%
- Memory > 85%
- Error rate > 1%
- Cost > $100/dia

## 🔒 Segurança

### Implementado
- VPC isolada com subnets privadas
- WAF para proteção DDoS
- SSL/TLS obrigatório
- IAM com menor privilégio
- Secrets Manager para chaves
- Encryption at rest/transit

### Compliance
- GDPR ready
- SOC 2 compatible
- PCI DSS (via Stripe)

## 🚦 Status dos Serviços

| Serviço | Status | Descrição |
|---------|--------|-----------|
| VPC | ✅ | Multi-AZ configurado |
| CloudFront | ✅ | CDN global ativo |
| S3 | ✅ | Storage otimizado |
| Lambda | ✅ | Workers assíncronos |
| Supabase | ✅ | Auth + Database |
| Stripe | ✅ | Pagamentos seguros |

## 📚 Documentação

- [Guia de Deploy](./docs/deploy-guide.md)
- [Troubleshooting](./docs/troubleshooting.md)
- [API Reference](./docs/api-reference.md)
- [Cost Optimization](./docs/cost-optimization.md)

## 🤝 Contribuição

1. Fork o projeto
2. Crie uma branch (`git checkout -b feature/nova-funcionalidade`)
3. Commit suas mudanças (`git commit -am 'Adiciona nova funcionalidade'`)
4. Push para a branch (`git push origin feature/nova-funcionalidade`)
5. Abra um Pull Request

## 📄 Licença

Este projeto está sob a licença MIT. Veja o arquivo [LICENSE](LICENSE) para detalhes.

## 📞 Suporte

- **Issues**: [GitHub Issues](https://github.com/seu-usuario/visualizador-3d-backend/issues)
- **Documentação**: [Wiki](https://github.com/seu-usuario/visualizador-3d-backend/wiki)
- **Email**: dev@visualizador3d.com

---

**Desenvolvido com ❤️ para escalar sua plataforma 3D**
