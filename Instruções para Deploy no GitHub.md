# Instruções para Deploy no GitHub

## 📦 Repositórios Preparados

Preparei dois repositórios completos para você fazer o deploy no GitHub:

### 1. **Backend (Infraestrutura AWS)**
📁 **Localização**: `/home/ubuntu/aws-setup/`
🎯 **Conteúdo**: Scripts de infraestrutura AWS escalável

### 2. **Frontend (Aplicação React)**
📁 **Localização**: `/home/ubuntu/visualizador-3d-preview/`
🎯 **Conteúdo**: Aplicação React completa com todas as funcionalidades

## 🚀 Como Fazer o Deploy

### Opção 1: Upload Manual via GitHub Web

#### Backend:
1. Acesse [GitHub](https://github.com) e faça login
2. Clique em "New repository"
3. Nome: `visualizador-3d-backend`
4. Descrição: `AWS Infrastructure scripts for scalable 3D Visualizer platform`
5. Marque como **Public**
6. Clique em "Create repository"
7. Faça upload de todos os arquivos da pasta `/home/ubuntu/aws-setup/`

#### Frontend:
1. Crie outro repositório no GitHub
2. Nome: `visualizador-3d-frontend`
3. Descrição: `React application for 3D model visualization platform`
4. Marque como **Public**
5. Faça upload de todos os arquivos da pasta `/home/ubuntu/visualizador-3d-preview/`

### Opção 2: Git Command Line (Recomendado)

#### Backend:
```bash
# Navegar para o diretório
cd /home/ubuntu/aws-setup/

# Adicionar remote do seu repositório GitHub
git remote add origin https://github.com/SEU-USUARIO/visualizador-3d-backend.git

# Push para GitHub
git branch -M main
git push -u origin main
```

#### Frontend:
```bash
# Navegar para o diretório
cd /home/ubuntu/visualizador-3d-preview/

# Adicionar remote do seu repositório GitHub
git remote add origin https://github.com/SEU-USUARIO/visualizador-3d-frontend.git

# Push para GitHub
git branch -M main
git push -u origin main
```

## 📋 Checklist de Deploy

### ✅ Backend Repository
- [ ] Scripts de deploy AWS (10 arquivos .sh)
- [ ] Templates CloudFormation (5 arquivos .yaml)
- [ ] Políticas IAM (1 arquivo .json)
- [ ] README.md completo
- [ ] .gitignore configurado
- [ ] Documentação de custos e escalabilidade

### ✅ Frontend Repository
- [ ] Aplicação React completa
- [ ] Componentes de autenticação
- [ ] Sistema de upload de arquivos
- [ ] Visualizador 3D com Three.js
- [ ] Integração Stripe/Supabase
- [ ] README.md com instruções
- [ ] .env.example para configuração

## 🔧 Configuração Pós-Deploy

### 1. Configurar Secrets no GitHub
Vá em **Settings > Secrets and variables > Actions** e adicione:

```
# AWS (para backend)
AWS_ACCESS_KEY_ID
AWS_SECRET_ACCESS_KEY
AWS_REGION

# Supabase (para frontend)
VITE_SUPABASE_URL
VITE_SUPABASE_ANON_KEY

# Stripe (para frontend)
VITE_STRIPE_PUBLISHABLE_KEY
```

### 2. Configurar GitHub Actions (Opcional)
Crie `.github/workflows/deploy.yml` em cada repositório para deploy automático.

### 3. Configurar GitHub Pages (Frontend)
1. Vá em **Settings > Pages**
2. Source: **GitHub Actions**
3. Configure workflow para build e deploy automático

## 🌐 URLs de Exemplo

Após o deploy, seus repositórios ficarão disponíveis em:
- **Backend**: `https://github.com/SEU-USUARIO/visualizador-3d-backend`
- **Frontend**: `https://github.com/SEU-USUARIO/visualizador-3d-frontend`

## 📊 Estrutura dos Repositórios

### Backend (`aws-setup/`)
```
├── 01-configure-aws.sh
├── 02-create-iam-policies.sh
├── 03-setup-vpc.sh
├── 04-setup-domain-ssl.sh
├── 05-setup-s3-cloudfront.sh
├── 06-setup-supabase-auth.sh
├── 07-setup-stripe-payments.sh
├── 08-setup-upload-service.sh
├── 09-setup-file-processing.sh
├── 10-integrate-3d-viewer.sh
├── cloudformation/
│   ├── vpc-template.yaml
│   ├── s3-cloudfront-template.yaml
│   ├── payments-lambda-template.yaml
│   ├── upload-service-template.yaml
│   └── processing-workers-template.yaml
├── policies/
│   └── visualizador-3d-policies.json
├── README.md
└── .gitignore
```

### Frontend (`visualizador-3d-preview/`)
```
├── src/
│   ├── components/
│   │   ├── ui/
│   │   ├── AuthModal.jsx
│   │   ├── FileUploader.jsx
│   │   └── Viewer3D.jsx
│   ├── hooks/
│   │   ├── useAuth.jsx
│   │   └── usePayments.js
│   ├── lib/
│   │   ├── config.js
│   │   └── supabase.js
│   ├── App.jsx
│   ├── App.css
│   └── main.jsx
├── public/
├── package.json
├── vite.config.js
├── README.md
└── .env.example
```

## 🎯 Próximos Passos

Após fazer o deploy no GitHub:

1. **Testar a pré-visualização**: [https://branch-4--visualizador-3d-preview.manus.im](https://branch-4--visualizador-3d-preview.manus.im)
2. **Configurar Supabase** para autenticação real
3. **Configurar Stripe** para pagamentos reais
4. **Executar scripts AWS** para infraestrutura de produção
5. **Integrar seu visualizador 3D** existente do GitHub

## 📞 Suporte

Se precisar de ajuda com o deploy, me informe:
- Qual opção você escolheu (manual ou command line)
- Se encontrou algum erro específico
- Se precisa de ajuda com a configuração dos serviços

**Status**: Repositórios prontos para deploy! 🚀
