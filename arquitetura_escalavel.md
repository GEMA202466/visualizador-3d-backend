_Este documento será mesclado ao relatório final._

## Arquitetura Otimizada para Alta Escalabilidade

Para suportar **1.000 usuários ativos mensais** e um volume de **10.000 uploads diários de 50 MB** (totalizando 500 GB/dia), é essencial adotar uma arquitetura de microsserviços desacoplada e baseada em nuvem. A arquitetura proposta visa garantir alta disponibilidade, baixa latência e escalabilidade elástica, utilizando componentes de nuvem gerenciados para reduzir a sobrecarga operacional.

A seguir, apresentamos os componentes principais da arquitetura e um diagrama que ilustra o fluxo de dados e interações.

### Componentes da Arquitetura

| Componente | Tecnologia Sugerida | Justificativa |
| :--- | :--- | :--- |
| **Frontend** | React (Vite) | A aplicação existente é moderna e performática. Sendo um aplicativo de página única (SPA), pode ser hospedado de forma estática, o que melhora a velocidade de entrega e reduz custos. |
| **Gateway de API** | Amazon API Gateway / Google Cloud Endpoints | Centraliza o acesso aos microsserviços, gerenciando autenticação, autorização, limitação de taxa (rate limiting) e roteamento de requisições. |
| **Serviço de Autenticação** | Supabase / Auth0 / AWS Cognito | Soluções gerenciadas que cuidam de todo o ciclo de vida do usuário (registro, login, recuperação de senha, JWT), oferecendo segurança e escalabilidade. |
| **Serviço de Pagamentos** | Stripe / Mercado Pago | Integração já existente. A lógica de backend para criar sessões de checkout e gerenciar webhooks deve ser implementada em um microsserviço dedicado. |
| **Serviço de Upload** | Funções Serverless (AWS Lambda / Google Cloud Functions) | Para lidar com o alto volume de uploads, o uso de funções serverless com URLs pré-assinadas para o storage de objetos é a abordagem mais escalável. Isso evita que os arquivos passem pelo servidor da aplicação. |
| **Armazenamento de Objetos** | Amazon S3 / Google Cloud Storage | Ideal para armazenar grandes volumes de dados não estruturados, como os arquivos 3D. Oferece durabilidade extremamente alta, escalabilidade "infinita" e custo-benefício superior aos sistemas de arquivos tradicionais. |
| **Processamento Assíncrono** | Fila de Mensagens (Amazon SQS / Google Pub/Sub) + Workers | Para tarefas demoradas pós-upload (ex: otimização de modelos, geração de thumbnails), uma fila de mensagens desacopla o processo. Workers (em contêineres ou funções serverless) consomem as mensagens e executam as tarefas em segundo plano. |
| **Banco de Dados** | PostgreSQL Gerenciado (Amazon RDS / Google Cloud SQL) | Um banco de dados relacional gerenciado é ideal para armazenar metadados dos arquivos, informações de usuários e status de assinaturas. Os serviços gerenciados cuidam de backups, patches e escalabilidade. |
| **Rede de Distribuição de Conteúdo (CDN)** | Amazon CloudFront / Cloudflare | Essencial para distribuir o frontend estático e os arquivos 3D armazenados no S3/GCS com baixa latência para usuários em qualquer lugar do mundo. A CDN também adiciona uma camada de segurança contra ataques DDoS. |

### Diagrama da Arquitetura

O diagrama abaixo ilustra o fluxo de interações entre os componentes, desde o acesso do usuário até o processamento e entrega dos arquivos 3D.

```mermaid
graph TD
    subgraph "Usuário"
        A[Navegador do Usuário]
    end

    subgraph "Nuvem (AWS/Google Cloud)"
        B[CDN (CloudFront / Cloudflare)]
        C[Gateway de API]
        D{Serviço de Autenticação <br>(Supabase/Cognito)}
        E[Serviço de Pagamentos <br>(Função Serverless)]
        F[Serviço de Upload <br>(Função Serverless)]
        G[Armazenamento de Objetos (S3 / GCS)]
        H[Fila de Mensagens (SQS / Pub/Sub)]
        I[Workers de Processamento <br>(Contêineres/Funções)]
        J[Banco de Dados (RDS / Cloud SQL)]
    end

    A -- 1. Acessa o site --> B
    B -- 2. Entrega Frontend Estático --> A
    A -- 3. Requisições de API (Login, Upload) --> C
    C -- 4. Valida Token --> D
    C -- 5. Roteia para Microsserviços --> E
    C -- 6. Roteia para Microsserviços --> F
    F -- 7. Gera URL Pré-Assinada para G --> A
    A -- 8. Faz Upload Direto para --> G
    G -- 9. Dispara Evento (Upload Concluído) --> H
    H -- 10. Envia Mensagem para --> I
    I -- 11. Processa Arquivo (ex: otimização) --> G
    I -- 12. Atualiza Metadados --> J
    A -- 13. Visualiza Arquivo --> B
    B -- 14. Busca Arquivo no Cache ou em --> G

    E -- Interage com --> J
    F -- Interage com --> J
```

Este design modular e desacoplado permite que cada parte do sistema escale de forma independente, garantindo que a aplicação permaneça responsiva e disponível mesmo sob carga intensa.
