#!/bin/bash

# Script de Configuração Supabase
# Fase 5: Implementar microsserviço de autenticação (Supabase)

set -e

PROJECT_NAME="visualizador-3d"
ENVIRONMENT="production"

echo "=== Configuração Supabase para Visualizador 3D ==="
echo ""

# Verificar se o Node.js está instalado
echo "🔍 Verificando Node.js..."
if ! command -v node &> /dev/null; then
    echo "❌ Node.js não encontrado. Instalando..."
    curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash -
    sudo apt-get install -y nodejs
fi

echo "✅ Node.js encontrado: $(node --version)"
echo ""

# Instalar Supabase CLI
echo "📦 Instalando Supabase CLI..."
if ! command -v supabase &> /dev/null; then
    npm install -g supabase
fi

echo "✅ Supabase CLI instalado: $(supabase --version)"
echo ""

# Criar diretório do projeto Supabase
echo "📁 Configurando projeto Supabase..."
mkdir -p /home/ubuntu/supabase-project
cd /home/ubuntu/supabase-project

# Inicializar projeto Supabase
if [ ! -f "supabase/config.toml" ]; then
    echo "🚀 Inicializando projeto Supabase..."
    supabase init
else
    echo "✅ Projeto Supabase já inicializado"
fi

# Criar schema do banco de dados
echo "🗄️  Criando schema do banco de dados..."
cat > supabase/migrations/001_initial_schema.sql << 'EOF'
-- Extensões necessárias
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- Tabela de perfis de usuário (estende auth.users)
CREATE TABLE public.profiles (
    id UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
    email TEXT UNIQUE NOT NULL,
    full_name TEXT,
    avatar_url TEXT,
    subscription_plan TEXT DEFAULT 'free' CHECK (subscription_plan IN ('free', 'basic', 'pro', 'enterprise')),
    subscription_status TEXT DEFAULT 'inactive' CHECK (subscription_status IN ('active', 'inactive', 'cancelled', 'past_due')),
    subscription_id TEXT,
    storage_used BIGINT DEFAULT 0,
    storage_limit BIGINT DEFAULT 1073741824, -- 1GB em bytes
    projects_count INTEGER DEFAULT 0,
    projects_limit INTEGER DEFAULT 5,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Tabela de projetos 3D
CREATE TABLE public.projects (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    name TEXT NOT NULL,
    description TEXT,
    file_name TEXT NOT NULL,
    file_size BIGINT NOT NULL,
    file_type TEXT NOT NULL,
    file_url TEXT NOT NULL,
    thumbnail_url TEXT,
    is_public BOOLEAN DEFAULT FALSE,
    view_count INTEGER DEFAULT 0,
    qr_code_url TEXT,
    share_token UUID DEFAULT uuid_generate_v4(),
    metadata JSONB DEFAULT '{}',
    processing_status TEXT DEFAULT 'pending' CHECK (processing_status IN ('pending', 'processing', 'completed', 'failed')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Tabela de compartilhamentos
CREATE TABLE public.shares (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    project_id UUID REFERENCES public.projects(id) ON DELETE CASCADE NOT NULL,
    shared_by UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    shared_with_email TEXT,
    access_level TEXT DEFAULT 'view' CHECK (access_level IN ('view', 'comment', 'edit')),
    expires_at TIMESTAMP WITH TIME ZONE,
    accessed_at TIMESTAMP WITH TIME ZONE,
    access_count INTEGER DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Tabela de logs de atividade
CREATE TABLE public.activity_logs (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
    project_id UUID REFERENCES public.projects(id) ON DELETE CASCADE,
    action TEXT NOT NULL,
    details JSONB DEFAULT '{}',
    ip_address INET,
    user_agent TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Índices para performance
CREATE INDEX idx_profiles_email ON public.profiles(email);
CREATE INDEX idx_profiles_subscription ON public.profiles(subscription_plan, subscription_status);
CREATE INDEX idx_projects_user_id ON public.projects(user_id);
CREATE INDEX idx_projects_public ON public.projects(is_public) WHERE is_public = TRUE;
CREATE INDEX idx_projects_share_token ON public.projects(share_token);
CREATE INDEX idx_shares_project_id ON public.shares(project_id);
CREATE INDEX idx_shares_email ON public.shares(shared_with_email);
CREATE INDEX idx_activity_logs_user_id ON public.activity_logs(user_id);
CREATE INDEX idx_activity_logs_created_at ON public.activity_logs(created_at);

-- Função para atualizar updated_at
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Triggers para updated_at
CREATE TRIGGER update_profiles_updated_at BEFORE UPDATE ON public.profiles
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_projects_updated_at BEFORE UPDATE ON public.projects
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Função para criar perfil automaticamente
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.profiles (id, email, full_name, avatar_url)
    VALUES (
        NEW.id,
        NEW.email,
        COALESCE(NEW.raw_user_meta_data->>'full_name', NEW.email),
        NEW.raw_user_meta_data->>'avatar_url'
    );
    RETURN NEW;
END;
$$ language 'plpgsql' SECURITY DEFINER;

-- Trigger para criar perfil quando usuário se registra
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Políticas RLS (Row Level Security)
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.projects ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.shares ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.activity_logs ENABLE ROW LEVEL SECURITY;

-- Políticas para profiles
CREATE POLICY "Usuários podem ver seu próprio perfil" ON public.profiles
    FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Usuários podem atualizar seu próprio perfil" ON public.profiles
    FOR UPDATE USING (auth.uid() = id);

-- Políticas para projects
CREATE POLICY "Usuários podem ver seus próprios projetos" ON public.projects
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Usuários podem ver projetos públicos" ON public.projects
    FOR SELECT USING (is_public = TRUE);

CREATE POLICY "Usuários podem inserir seus próprios projetos" ON public.projects
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Usuários podem atualizar seus próprios projetos" ON public.projects
    FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Usuários podem deletar seus próprios projetos" ON public.projects
    FOR DELETE USING (auth.uid() = user_id);

-- Políticas para shares
CREATE POLICY "Usuários podem ver compartilhamentos de seus projetos" ON public.shares
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.projects 
            WHERE projects.id = shares.project_id 
            AND projects.user_id = auth.uid()
        )
    );

CREATE POLICY "Usuários podem criar compartilhamentos de seus projetos" ON public.shares
    FOR INSERT WITH CHECK (
        EXISTS (
            SELECT 1 FROM public.projects 
            WHERE projects.id = project_id 
            AND projects.user_id = auth.uid()
        )
    );

-- Políticas para activity_logs
CREATE POLICY "Usuários podem ver seus próprios logs" ON public.activity_logs
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Sistema pode inserir logs" ON public.activity_logs
    FOR INSERT WITH CHECK (true);

-- Função para atualizar estatísticas do usuário
CREATE OR REPLACE FUNCTION update_user_stats()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        -- Incrementar contador de projetos e uso de storage
        UPDATE public.profiles 
        SET 
            projects_count = projects_count + 1,
            storage_used = storage_used + NEW.file_size
        WHERE id = NEW.user_id;
        
        RETURN NEW;
    ELSIF TG_OP = 'DELETE' THEN
        -- Decrementar contador de projetos e uso de storage
        UPDATE public.profiles 
        SET 
            projects_count = projects_count - 1,
            storage_used = storage_used - OLD.file_size
        WHERE id = OLD.user_id;
        
        RETURN OLD;
    END IF;
    
    RETURN NULL;
END;
$$ language 'plpgsql' SECURITY DEFINER;

-- Trigger para atualizar estatísticas
CREATE TRIGGER update_user_stats_trigger
    AFTER INSERT OR DELETE ON public.projects
    FOR EACH ROW EXECUTE FUNCTION update_user_stats();
EOF

# Criar funções Edge para APIs
echo "⚡ Criando Edge Functions..."
mkdir -p supabase/functions/upload-url
cat > supabase/functions/upload-url/index.ts << 'EOF'
import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    const supabaseClient = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_ANON_KEY') ?? '',
      { global: { headers: { Authorization: req.headers.get('Authorization')! } } }
    )

    // Verificar autenticação
    const { data: { user } } = await supabaseClient.auth.getUser()
    if (!user) {
      return new Response(
        JSON.stringify({ error: 'Unauthorized' }),
        { status: 401, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    const { fileName, fileType, fileSize } = await req.json()

    // Verificar limites do usuário
    const { data: profile } = await supabaseClient
      .from('profiles')
      .select('storage_used, storage_limit, projects_count, projects_limit')
      .eq('id', user.id)
      .single()

    if (!profile) {
      return new Response(
        JSON.stringify({ error: 'Profile not found' }),
        { status: 404, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    // Verificar limite de storage
    if (profile.storage_used + fileSize > profile.storage_limit) {
      return new Response(
        JSON.stringify({ error: 'Storage limit exceeded' }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    // Verificar limite de projetos
    if (profile.projects_count >= profile.projects_limit) {
      return new Response(
        JSON.stringify({ error: 'Projects limit exceeded' }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    // Gerar URL pré-assinada para upload
    const filePath = `${user.id}/${Date.now()}-${fileName}`
    
    const { data, error } = await supabaseClient.storage
      .from('projects')
      .createSignedUploadUrl(filePath)

    if (error) {
      return new Response(
        JSON.stringify({ error: error.message }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    return new Response(
      JSON.stringify({ 
        uploadUrl: data.signedUrl,
        filePath: filePath,
        token: data.token
      }),
      { headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )

  } catch (error) {
    return new Response(
      JSON.stringify({ error: error.message }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )
  }
})
EOF

# Criar função para processar projetos
mkdir -p supabase/functions/process-project
cat > supabase/functions/process-project/index.ts << 'EOF'
import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    const supabaseClient = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''
    )

    const { projectId, filePath, fileName, fileSize, fileType } = await req.json()

    // Atualizar projeto no banco
    const { error } = await supabaseClient
      .from('projects')
      .update({
        file_url: `${Deno.env.get('SUPABASE_URL')}/storage/v1/object/public/projects/${filePath}`,
        processing_status: 'completed'
      })
      .eq('id', projectId)

    if (error) {
      return new Response(
        JSON.stringify({ error: error.message }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    return new Response(
      JSON.stringify({ success: true }),
      { headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )

  } catch (error) {
    return new Response(
      JSON.stringify({ error: error.message }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )
  }
})
EOF

# Configurar storage buckets
echo "🪣 Configurando storage buckets..."
cat > supabase/migrations/002_storage_setup.sql << 'EOF'
-- Criar bucket para projetos 3D
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
    'projects',
    'projects',
    true,
    104857600, -- 100MB
    ARRAY['model/gltf-binary', 'model/gltf+json', 'application/octet-stream', 'model/obj', 'model/fbx']
);

-- Políticas para o bucket projects
CREATE POLICY "Usuários podem fazer upload de seus arquivos" ON storage.objects
    FOR INSERT WITH CHECK (
        bucket_id = 'projects' AND 
        auth.uid()::text = (storage.foldername(name))[1]
    );

CREATE POLICY "Arquivos públicos podem ser visualizados" ON storage.objects
    FOR SELECT USING (bucket_id = 'projects');

CREATE POLICY "Usuários podem deletar seus próprios arquivos" ON storage.objects
    FOR DELETE USING (
        bucket_id = 'projects' AND 
        auth.uid()::text = (storage.foldername(name))[1]
    );
EOF

echo ""
echo "📋 Configuração do Supabase preparada!"
echo ""
echo "🔧 Próximos passos manuais:"
echo "1. Acesse https://supabase.com e crie uma nova organização/projeto"
echo "2. Anote a URL do projeto e as chaves de API"
echo "3. Execute as migrações: supabase db push"
echo "4. Configure as variáveis de ambiente no frontend"
echo ""
echo "📁 Arquivos criados:"
echo "  - supabase/migrations/001_initial_schema.sql"
echo "  - supabase/migrations/002_storage_setup.sql"
echo "  - supabase/functions/upload-url/index.ts"
echo "  - supabase/functions/process-project/index.ts"
echo ""

# Criar arquivo de configuração para o frontend
echo "⚙️  Criando configuração para o frontend..."
cat > /home/ubuntu/visualizador-3d-online/.env.production << 'EOF'
# Configurações do Supabase - SUBSTITUA PELOS VALORES REAIS
VITE_SUPABASE_URL=https://seu-projeto.supabase.co
VITE_SUPABASE_ANON_KEY=sua-chave-anonima-aqui

# Configurações da aplicação
VITE_APP_NAME=Visualizador 3D
VITE_APP_URL=https://seu-dominio.com
VITE_ENVIRONMENT=production

# Configurações do Stripe
VITE_STRIPE_PUBLISHABLE_KEY=pk_live_sua-chave-stripe
EOF

echo "✅ Arquivo .env.production criado em /home/ubuntu/visualizador-3d-online/"
echo ""
echo "⚠️  IMPORTANTE: Edite o arquivo .env.production com suas credenciais reais!"
echo ""
echo "Próximo passo: Execute 07-setup-stripe-payments.sh para configurar pagamentos"

cd /home/ubuntu/aws-setup
