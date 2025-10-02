_Este documento será mesclado ao relatório final._

## Estimativa de Custos e Recursos Necessários

Para a arquitetura proposta, considerando **1.000 usuários mensais** e **10.000 uploads diários de 50 MB**, a estimativa de custos será baseada nos serviços de nuvem da AWS e Google Cloud Platform (GCP), que oferecem modelos de precificação semelhantes. É importante notar que estas são estimativas e os custos reais podem variar dependendo da região, negociações de volume e otimizações específicas.

### Premissas para o Cálculo

*   **Usuários Ativos Mensais**: 1.000
*   **Uploads Diários**: 10.000 arquivos
*   **Tamanho Médio do Arquivo**: 50 MB
*   **Volume Diário de Upload**: 10.000 * 50 MB = 500 GB
*   **Volume Mensal de Upload**: 500 GB * 30 dias = 15 TB
*   **Armazenamento Total (Estimativa)**: Assumindo que os arquivos são retidos por um tempo, e considerando um crescimento, estimamos um armazenamento total de **50 TB** após alguns meses.
*   **Duração Média da Função Serverless**: 500 ms (para processamento de upload)
*   **Memória da Função Serverless**: 512 MB
*   **Requisições de Visualização**: Estimamos 100.000 requisições de visualização de arquivos por dia (GET requests).

### Detalhamento dos Custos por Componente (Estimativa Mensal)

| Componente | Serviço (Exemplo) | Unidade | Quantidade Mensal | Preço Unitário (Estimativa) | Custo Mensal (Estimativa) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Armazenamento de Objetos** | Amazon S3 Standard / GCS Standard | GB/mês | 50.000 GB | $0.023/GB | $1.150,00 |
| **Requisições de Upload** | Amazon S3 PUT / GCS Class A | 1.000 requisições | 300.000 (10k/dia * 30) | $0.005/1.000 | $1,50 |
| **Requisições de Download** | Amazon S3 GET / GCS Class B | 1.000 requisições | 3.000.000 (100k/dia * 30) | $0.0004/1.000 | $1,20 |
| **Funções Serverless (Upload)** | AWS Lambda / GCF | Invocação | 300.000 | $0.0000002/invocação | $0,06 |
| **Funções Serverless (Duração)** | AWS Lambda / GCF | GB-segundo | 7.680 GB-segundos (300k * 0.5s * 0.5GB) | $0.0000166667/GB-s | $0,13 |
| **Banco de Dados Gerenciado** | Amazon RDS PostgreSQL (db.t3.medium) / Cloud SQL | Instância/mês | 1 | $70.00/mês | $70,00 |
| **CDN (Transferência de Dados)** | CloudFront / Cloudflare | GB | 1.000 GB (1 TB) | $0.085/GB | $85,00 |
| **Gateway de API** | API Gateway | Milhões de requisições | 3 (300k uploads + 3M downloads) | $3.50/milhão | $10,50 |
| **Fila de Mensagens** | Amazon SQS / Google Pub/Sub | Milhões de requisições | 0.3 (300k uploads) | $0.40/milhão | $0,12 |
| **Serviços de Autenticação** | Supabase / Auth0 / Cognito | Usuário Ativo | 1.000 | $0.005/usuário | $5,00 |
| **Serviços de Pagamento** | Stripe / Mercado Pago | Transação | 100 (estimativa) | 2.9% + $0.30/transação | $30,00 |
| **Monitoramento e Logs** | CloudWatch / Cloud Logging | Variável | - | Variável | $20,00 |
| **Total Mensal Estimado** | | | | | **~$1.373,51** |

**Observações:**
*   Os custos de transferência de dados (egress) entre serviços na mesma região geralmente são gratuitos ou muito baixos. A maior parte do custo de transferência de dados virá da CDN para os usuários finais. [2]
*   Muitos serviços de nuvem oferecem um **nível gratuito (free tier)** generoso que pode cobrir parte dos custos iniciais, especialmente para funções serverless e bancos de dados menores.
*   A otimização de custos pode ser alcançada através de instâncias reservadas para cargas de trabalho estáveis, uso de classes de armazenamento mais baratas para dados acessados com menos frequência (ex: S3 Infrequent Access), e monitoramento contínuo para ajustar os recursos.

### Recursos Humanos

Além dos custos de infraestrutura, é crucial considerar os recursos humanos necessários para gerenciar e manter a aplicação:

*   **Desenvolvedor(es) Backend**: Para implementar e manter os microsserviços, APIs e integrações.
*   **Desenvolvedor(es) Frontend**: Para manter e evoluir a interface do usuário.
*   **Engenheiro(s) DevOps/SRE**: Para gerenciar a infraestrutura, monitoramento, automação de deploy e otimização de performance.
*   **Especialista em Segurança**: Para auditorias, conformidade e resposta a incidentes.

### Referências

[1] Amazon S3 Pricing. (n.d.). Retrieved from [https://aws.amazon.com/s3/pricing/](https://aws.amazon.com/s3/pricing/)
[2] Google Cloud Storage Pricing. (n.d.). Retrieved from [https://cloud.google.com/storage/pricing](https://cloud.google.com/storage/pricing)
[3] AWS Lambda Pricing. (n.d.). Retrieved from [https://aws.amazon.com/lambda/pricing/](https://aws.amazon.com/lambda/pricing/)
[4] Google Cloud Functions Pricing. (n.d.). Retrieved from [https://cloud.google.com/functions/pricing](https://cloud.google.com/functions/pricing)
[5] Amazon RDS for PostgreSQL Pricing. (n.d.). Retrieved from [https://aws.amazon.com/rds/postgresql/pricing/](https://aws.amazon.com/rds/postgresql/pricing/)
[6] Google Cloud SQL for PostgreSQL Pricing. (n.d.). Retrieved from [https://cloud.google.com/sql/docs/postgres/pricing](https://cloud.google.com/sql/docs/postgres/pricing)
[7] Amazon CloudFront Pricing. (n.d.). Retrieved from [https://aws.amazon.com/cloudfront/pricing/](https://aws.amazon.com/cloudfront/pricing/)
[8] Cloudflare Pricing. (n.d.). Retrieved from [https://www.cloudflare.com/plans/](https://www.cloudflare.com/plans/)
[9] AWS API Gateway Pricing. (n.d.). Retrieved from [https://aws.amazon.com/api-gateway/pricing/](https://aws.amazon.com/api-gateway/pricing/)
[10] Google Cloud Endpoints Pricing. (n.d.). Retrieved from [https://cloud.google.com/endpoints/pricing](https://cloud.google.com/endpoints/pricing)
[11] Amazon SQS Pricing. (n.d.). Retrieved from [https://aws.amazon.com/sqs/pricing/](https://aws.amazon.com/sqs/pricing/)
[12] Google Pub/Sub Pricing. (n.d.). Retrieved from [https://cloud.google.com/pubsub/pricing](https://cloud.google.com/pubsub/pricing)
[13] Supabase Pricing. (n.d.). Retrieved from [https://supabase.com/pricing](https://supabase.com/pricing)
[14] Auth0 Pricing. (n.d.). Retrieved from [https://auth0.com/pricing](https://auth0.com/pricing)
[15] AWS Cognito Pricing. (n.d.). Retrieved from [https://aws.amazon.com/cognito/pricing/](https://aws.amazon.com/cognito/pricing/)
[16] Stripe Pricing. (n.d.). Retrieved from [https://stripe.com/pricing](https://stripe.com/pricing)
[17] Mercado Pago Pricing. (n.d.). Retrieved from [https://www.mercadopago.com.br/custos-e-tarifas](https://www.mercadopago.com.br/custos-e-tarifas)

