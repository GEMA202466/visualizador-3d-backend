# Visualizador 3D Online

Uma plataforma completa para compartilhar e visualizar projetos 3D diretamente no navegador, com sistema de assinaturas e área do usuário.

## 🚀 Funcionalidades Implementadas

### ✅ Landing Page Profissional
- **Design moderno e responsivo** com gradientes e animações
- **Seção Hero** com call-to-action claro
- **Recursos principais** destacados com ícones
- **Planos de assinatura** com preços e recursos detalhados
- **Footer completo** com links organizados

### ✅ Sistema de Autenticação
- **Integração com Supabase** (configurado para desenvolvimento)
- **Hook personalizado** `useAuth` para gerenciar estado de autenticação
- **Modal de login/cadastro** com validação de formulários
- **Proteção de rotas** e gerenciamento de sessão

### ✅ Área do Assinante
- **Dashboard completo** com estatísticas do usuário
- **Cards informativos** (projetos, limite, plano, status)
- **Sistema de upload** com drag & drop para arquivos 3D
- **Lista de projetos** com ações (visualizar, gerar QR Code)
- **Interface limpa** e profissional

### ✅ Sistema de Pagamentos
- **Integração com Stripe** (configurado para desenvolvimento)
- **Hook personalizado** `usePayments` para gerenciar checkout
- **Botões funcionais** nos planos de assinatura
- **Simulação de pagamentos** para desenvolvimento

## 🛠️ Tecnologias Utilizadas

- **React 19** - Framework principal
- **Vite** - Build tool e dev server
- **Tailwind CSS** - Estilização
- **shadcn/ui** - Componentes de interface
- **Lucide React** - Ícones
- **Supabase** - Autenticação e banco de dados
- **Stripe** - Sistema de pagamentos

## 📁 Estrutura do Projeto

```
src/
├── components/
│   ├── ui/                 # Componentes shadcn/ui
│   ├── AuthModal.jsx       # Modal de autenticação (completo)
│   └── SimpleAuthModal.jsx # Modal simplificado
├── hooks/
│   ├── useAuth.js          # Hook de autenticação
│   └── usePayments.js      # Hook de pagamentos
├── lib/
│   ├── supabase.js         # Configuração Supabase
│   └── stripe.js           # Configuração Stripe
├── App.jsx                 # Componente principal
├── App.css                 # Estilos globais
└── main.jsx                # Entry point
```

## 🔧 Configuração para Produção

### 1. Supabase
1. Crie um projeto no [Supabase](https://supabase.com)
2. Substitua as configurações em `src/lib/supabase.js`:
   ```javascript
   const supabaseUrl = 'https://seu-projeto.supabase.co'
   const supabaseAnonKey = 'sua-chave-anonima'
   const isDevelopment = false // Altere para false
   ```

### 2. Stripe
1. Crie uma conta no [Stripe](https://stripe.com)
2. Configure os produtos e preços no dashboard
3. Substitua as configurações em `src/lib/stripe.js`:
   ```javascript
   const stripePublishableKey = 'pk_live_sua_chave_publica'
   const isDevelopment = false // Altere para false
   ```

### 3. Backend para Stripe
Você precisará criar endpoints no backend para:
- `/api/create-checkout-session` - Criar sessões de checkout
- `/api/webhooks/stripe` - Processar webhooks do Stripe

## 🎯 Próximos Passos - Integração do Visualizador 3D

### 1. Preparação dos Arquivos
O sistema já está preparado para receber arquivos 3D com:
- **Upload funcional** que aceita formatos: `.glb`, `.gltf`, `.obj`, `.fbx`, `.ifc`
- **Armazenamento de metadados** (nome, tamanho, data)
- **Lista de projetos** com botões de ação

### 2. Integração Sugerida
Para integrar seu visualizador 3D do GitHub:

1. **Instale seu visualizador** como dependência ou copie os arquivos
2. **Substitua a função `viewModel`** em `App.jsx`:
   ```javascript
   const viewModel = (fileName, fileUrl) => {
     // Abrir seu visualizador 3D
     // Exemplo: window.open(`/viewer?file=${fileUrl}`, '_blank')
     // Ou renderizar em modal/página dedicada
   }
   ```

3. **Crie uma rota/página** para o visualizador:
   ```javascript
   // Exemplo de integração
   import { Seu3DViewer } from './components/Seu3DViewer'
   
   const ViewerPage = ({ fileUrl }) => {
     return (
       <div className="min-h-screen">
         <Seu3DViewer fileUrl={fileUrl} />
       </div>
     )
   }
   ```

### 3. Funcionalidades Adicionais
- **QR Code Generator** - Já tem botão, precisa implementar geração
- **Compartilhamento** - Links únicos para cada projeto
- **Upload real** - Integrar com storage (Supabase Storage, AWS S3, etc.)

## 🚀 Como Executar

```bash
# Instalar dependências
pnpm install

# Executar em desenvolvimento
pnpm run dev

# Build para produção
pnpm run build

# Preview da build
pnpm run preview
```

## 📝 Notas de Desenvolvimento

- **Autenticação simulada** - Está configurada para desenvolvimento
- **Pagamentos simulados** - Mostra alerts em vez de redirecionar
- **Upload simulado** - Adiciona arquivos à lista local
- **Dados mockados** - Usuário e planos são simulados

## 🎨 Personalização

O design está totalmente customizável através do Tailwind CSS. Os componentes seguem o padrão do shadcn/ui e podem ser facilmente modificados.

## 📞 Suporte

Para integração do visualizador 3D ou dúvidas sobre o projeto, consulte a documentação dos componentes ou entre em contato.

---

**Status**: ✅ Pronto para integração do visualizador 3D
**Próximo passo**: Integrar seu visualizador 3D do GitHub
