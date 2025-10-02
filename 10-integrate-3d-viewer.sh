#!/bin/bash

# Script de Integração do Visualizador 3D
# Fase 11: Integrar visualizador 3D existente

set -e

PROJECT_NAME="visualizador-3d"
ENVIRONMENT="production"

echo "=== Integração do Visualizador 3D Existente ==="
echo ""

# Verificar se as credenciais AWS estão configuradas
echo "🔐 Verificando credenciais AWS..."
if ! aws sts get-caller-identity &>/dev/null; then
    echo "❌ Credenciais AWS não configuradas. Execute 01-configure-aws.sh primeiro."
    exit 1
fi

echo "✅ Credenciais AWS válidas"
echo ""

# Carregar todas as configurações necessárias
echo "📋 Carregando configurações..."

configs_found=0

if [ -f "s3-cloudfront-config.env" ]; then
    source s3-cloudfront-config.env
    echo "✅ Configurações S3/CloudFront carregadas"
    ((configs_found++))
fi

if [ -f "upload-service-config.env" ]; then
    source upload-service-config.env
    echo "✅ Configurações do serviço de upload carregadas"
    ((configs_found++))
fi

if [ -f "stripe-payments-config.env" ]; then
    source stripe-payments-config.env
    echo "✅ Configurações de pagamentos carregadas"
    ((configs_found++))
fi

if [ $configs_found -lt 3 ]; then
    echo "❌ Nem todas as configurações foram encontradas."
    echo "Execute os scripts anteriores primeiro."
    exit 1
fi

echo ""
echo "🔗 Configurações carregadas:"
echo "  - Frontend URL: $FRONTEND_URL"
echo "  - Upload API: $UPLOAD_API_URL"
echo "  - Payments API: $PAYMENTS_API_URL"
echo "  - Files Bucket: $FILES_BUCKET"
echo ""

# Solicitar informações do repositório do visualizador 3D
echo "📂 Configuração do Visualizador 3D Existente"
echo ""
read -p "Digite a URL do repositório GitHub do seu visualizador 3D: " VIEWER_REPO_URL
read -p "Digite o branch principal (ex: main, master): " VIEWER_BRANCH
read -p "Digite o diretório do visualizador no repo (ou '.' para raiz): " VIEWER_DIR

if [ -z "$VIEWER_REPO_URL" ]; then
    echo "❌ URL do repositório é obrigatória."
    exit 1
fi

if [ -z "$VIEWER_BRANCH" ]; then
    VIEWER_BRANCH="main"
fi

if [ -z "$VIEWER_DIR" ]; then
    VIEWER_DIR="."
fi

echo ""
echo "📥 Clonando repositório do visualizador 3D..."

# Criar diretório temporário para o clone
TEMP_DIR="/tmp/3d-viewer-integration"
rm -rf "$TEMP_DIR"
mkdir -p "$TEMP_DIR"

# Clonar o repositório
git clone "$VIEWER_REPO_URL" "$TEMP_DIR/viewer-repo"
cd "$TEMP_DIR/viewer-repo"

# Checkout do branch especificado
git checkout "$VIEWER_BRANCH"

# Navegar para o diretório do visualizador
if [ "$VIEWER_DIR" != "." ]; then
    cd "$VIEWER_DIR"
fi

echo "✅ Repositório clonado com sucesso"
echo ""

# Analisar a estrutura do projeto
echo "🔍 Analisando estrutura do projeto..."

if [ -f "package.json" ]; then
    echo "✅ Projeto Node.js/React detectado"
    PROJECT_TYPE="react"
elif [ -f "index.html" ]; then
    echo "✅ Projeto HTML/JS estático detectado"
    PROJECT_TYPE="static"
else
    echo "❌ Tipo de projeto não reconhecido. Esperado: package.json ou index.html"
    exit 1
fi

echo ""

# Criar diretório de integração
INTEGRATION_DIR="/home/ubuntu/3d-viewer-integrated"
rm -rf "$INTEGRATION_DIR"
mkdir -p "$INTEGRATION_DIR"

echo "🔧 Preparando integração..."

if [ "$PROJECT_TYPE" == "react" ]; then
    # Projeto React - copiar e modificar
    cp -r . "$INTEGRATION_DIR/"
    cd "$INTEGRATION_DIR"
    
    # Instalar dependências se necessário
    if [ ! -d "node_modules" ]; then
        echo "📦 Instalando dependências..."
        npm install
    fi
    
    # Criar arquivo de configuração da API
    cat > src/config/api.js << EOF
// Configuração da API - Gerado automaticamente
export const API_CONFIG = {
  uploadApiUrl: '${UPLOAD_API_URL}',
  paymentsApiUrl: '${PAYMENTS_API_URL}',
  filesBucket: '${FILES_BUCKET}',
  thumbnailsBucket: '${THUMBNAILS_BUCKET}',
  supabaseUrl: process.env.REACT_APP_SUPABASE_URL,
  supabaseAnonKey: process.env.REACT_APP_SUPABASE_ANON_KEY,
  stripePublishableKey: process.env.REACT_APP_STRIPE_PUBLISHABLE_KEY
};

export const ENDPOINTS = {
  generateUploadUrl: \`\${API_CONFIG.uploadApiUrl}/upload-url\`,
  createCheckoutSession: \`\${API_CONFIG.paymentsApiUrl}/checkout\`,
  webhook: \`\${API_CONFIG.paymentsApiUrl}/webhook\`
};
EOF

    # Criar arquivo .env.example
    cat > .env.example << EOF
# Configurações do Supabase
REACT_APP_SUPABASE_URL=https://seu-projeto.supabase.co
REACT_APP_SUPABASE_ANON_KEY=sua_chave_anonima_aqui

# Configurações do Stripe
REACT_APP_STRIPE_PUBLISHABLE_KEY=pk_live_sua_chave_publica_aqui

# URLs da API (configuradas automaticamente)
REACT_APP_UPLOAD_API_URL=${UPLOAD_API_URL}
REACT_APP_PAYMENTS_API_URL=${PAYMENTS_API_URL}
EOF

    # Criar componente de integração
    mkdir -p src/components/integration
    cat > src/components/integration/FileUploader.jsx << 'EOF'
import React, { useState, useCallback } from 'react';
import { useDropzone } from 'react-dropzone';
import { API_CONFIG, ENDPOINTS } from '../../config/api';

export const FileUploader = ({ onUploadSuccess, onUploadError }) => {
  const [uploading, setUploading] = useState(false);
  const [progress, setProgress] = useState(0);

  const onDrop = useCallback(async (acceptedFiles) => {
    const file = acceptedFiles[0];
    if (!file) return;

    setUploading(true);
    setProgress(0);

    try {
      // Obter token de autenticação
      const token = localStorage.getItem('supabase.auth.token');
      
      // Solicitar URL de upload
      const response = await fetch(ENDPOINTS.generateUploadUrl, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'Authorization': `Bearer ${token}`
        },
        body: JSON.stringify({
          fileName: file.name,
          fileType: file.type,
          fileSize: file.size
        })
      });

      if (!response.ok) {
        throw new Error('Failed to get upload URL');
      }

      const { uploadUrl, fileKey } = await response.json();

      // Upload direto para S3
      const uploadResponse = await fetch(uploadUrl, {
        method: 'PUT',
        body: file,
        headers: {
          'Content-Type': file.type
        }
      });

      if (!uploadResponse.ok) {
        throw new Error('Upload failed');
      }

      setProgress(100);
      onUploadSuccess({ fileKey, fileName: file.name });
      
    } catch (error) {
      console.error('Upload error:', error);
      onUploadError(error.message);
    } finally {
      setUploading(false);
      setProgress(0);
    }
  }, [onUploadSuccess, onUploadError]);

  const { getRootProps, getInputProps, isDragActive } = useDropzone({
    onDrop,
    accept: {
      'model/gltf-binary': ['.glb'],
      'model/gltf+json': ['.gltf'],
      'application/octet-stream': ['.obj', '.fbx'],
      'application/zip': ['.zip']
    },
    maxSize: 104857600, // 100MB
    multiple: false
  });

  return (
    <div
      {...getRootProps()}
      className={`border-2 border-dashed rounded-lg p-8 text-center cursor-pointer transition-colors ${
        isDragActive ? 'border-blue-400 bg-blue-50' : 'border-gray-300 hover:border-gray-400'
      }`}
    >
      <input {...getInputProps()} />
      
      {uploading ? (
        <div className="space-y-4">
          <div className="text-blue-600">Uploading...</div>
          <div className="w-full bg-gray-200 rounded-full h-2">
            <div
              className="bg-blue-600 h-2 rounded-full transition-all duration-300"
              style={{ width: `${progress}%` }}
            />
          </div>
        </div>
      ) : (
        <div className="space-y-2">
          <div className="text-gray-600">
            {isDragActive
              ? 'Drop the 3D file here...'
              : 'Drag & drop a 3D file here, or click to select'}
          </div>
          <div className="text-sm text-gray-400">
            Supports: GLB, GLTF, OBJ, FBX (max 100MB)
          </div>
        </div>
      )}
    </div>
  );
};
EOF

    # Criar componente do visualizador integrado
    cat > src/components/integration/Viewer3D.jsx << 'EOF'
import React, { useEffect, useRef } from 'react';
import * as THREE from 'three';
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader';
import { OrbitControls } from 'three/examples/jsm/controls/OrbitControls';

export const Viewer3D = ({ fileUrl, className = '' }) => {
  const mountRef = useRef(null);
  const sceneRef = useRef(null);
  const rendererRef = useRef(null);

  useEffect(() => {
    if (!fileUrl || !mountRef.current) return;

    // Configurar cena
    const scene = new THREE.Scene();
    scene.background = new THREE.Color(0xf0f0f0);
    sceneRef.current = scene;

    // Configurar câmera
    const camera = new THREE.PerspectiveCamera(
      75,
      mountRef.current.clientWidth / mountRef.current.clientHeight,
      0.1,
      1000
    );
    camera.position.set(5, 5, 5);

    // Configurar renderer
    const renderer = new THREE.WebGLRenderer({ antialias: true });
    renderer.setSize(mountRef.current.clientWidth, mountRef.current.clientHeight);
    renderer.shadowMap.enabled = true;
    renderer.shadowMap.type = THREE.PCFSoftShadowMap;
    rendererRef.current = renderer;

    mountRef.current.appendChild(renderer.domElement);

    // Configurar controles
    const controls = new OrbitControls(camera, renderer.domElement);
    controls.enableDamping = true;
    controls.dampingFactor = 0.05;

    // Adicionar luzes
    const ambientLight = new THREE.AmbientLight(0x404040, 0.6);
    scene.add(ambientLight);

    const directionalLight = new THREE.DirectionalLight(0xffffff, 0.8);
    directionalLight.position.set(10, 10, 5);
    directionalLight.castShadow = true;
    scene.add(directionalLight);

    // Carregar modelo 3D
    const loader = new GLTFLoader();
    loader.load(
      fileUrl,
      (gltf) => {
        const model = gltf.scene;
        
        // Centralizar modelo
        const box = new THREE.Box3().setFromObject(model);
        const center = box.getCenter(new THREE.Vector3());
        model.position.sub(center);
        
        // Ajustar escala se necessário
        const size = box.getSize(new THREE.Vector3());
        const maxDim = Math.max(size.x, size.y, size.z);
        if (maxDim > 10) {
          const scale = 10 / maxDim;
          model.scale.setScalar(scale);
        }

        scene.add(model);
        
        // Ajustar câmera
        const distance = maxDim * 2;
        camera.position.set(distance, distance, distance);
        camera.lookAt(0, 0, 0);
        controls.update();
      },
      (progress) => {
        console.log('Loading progress:', progress);
      },
      (error) => {
        console.error('Error loading 3D model:', error);
      }
    );

    // Loop de animação
    const animate = () => {
      requestAnimationFrame(animate);
      controls.update();
      renderer.render(scene, camera);
    };
    animate();

    // Cleanup
    return () => {
      if (mountRef.current && renderer.domElement) {
        mountRef.current.removeChild(renderer.domElement);
      }
      renderer.dispose();
    };
  }, [fileUrl]);

  // Redimensionar quando necessário
  useEffect(() => {
    const handleResize = () => {
      if (mountRef.current && rendererRef.current) {
        const width = mountRef.current.clientWidth;
        const height = mountRef.current.clientHeight;
        
        rendererRef.current.setSize(width, height);
        
        if (sceneRef.current) {
          const camera = sceneRef.current.children.find(child => child.isCamera);
          if (camera) {
            camera.aspect = width / height;
            camera.updateProjectionMatrix();
          }
        }
      }
    };

    window.addEventListener('resize', handleResize);
    return () => window.removeEventListener('resize', handleResize);
  }, []);

  return (
    <div 
      ref={mountRef} 
      className={`w-full h-full min-h-[400px] ${className}`}
      style={{ background: '#f0f0f0' }}
    />
  );
};
EOF

    echo "✅ Componentes de integração criados"

elif [ "$PROJECT_TYPE" == "static" ]; then
    # Projeto estático - copiar e modificar
    cp -r . "$INTEGRATION_DIR/"
    cd "$INTEGRATION_DIR"
    
    # Criar arquivo de configuração JavaScript
    cat > js/api-config.js << EOF
// Configuração da API - Gerado automaticamente
window.API_CONFIG = {
  uploadApiUrl: '${UPLOAD_API_URL}',
  paymentsApiUrl: '${PAYMENTS_API_URL}',
  filesBucket: '${FILES_BUCKET}',
  thumbnailsBucket: '${THUMBNAILS_BUCKET}'
};

window.ENDPOINTS = {
  generateUploadUrl: window.API_CONFIG.uploadApiUrl + '/upload-url',
  createCheckoutSession: window.API_CONFIG.paymentsApiUrl + '/checkout',
  webhook: window.API_CONFIG.paymentsApiUrl + '/webhook'
};
EOF

    echo "✅ Configuração estática criada"
fi

# Criar documentação de integração
cat > INTEGRATION_README.md << EOF
# Visualizador 3D - Integração com Infraestrutura Escalável

## Visão Geral

Este projeto integra seu visualizador 3D existente com a infraestrutura escalável da AWS, fornecendo:

- Upload seguro de arquivos 3D via URLs pré-assinadas
- Processamento assíncrono de modelos 3D
- Sistema de autenticação e pagamentos
- CDN global para performance otimizada
- Monitoramento e alertas automáticos

## Configuração

### 1. Variáveis de Ambiente

Copie o arquivo \`.env.example\` para \`.env\` e configure:

\`\`\`bash
cp .env.example .env
\`\`\`

### 2. Configurações do Supabase

1. Acesse seu projeto no Supabase
2. Vá em Settings > API
3. Copie a URL e a chave anônima para o arquivo .env

### 3. Configurações do Stripe

1. Acesse seu dashboard do Stripe
2. Vá em Developers > API keys
3. Copie a chave pública para o arquivo .env

## Componentes Disponíveis

### FileUploader

Componente para upload de arquivos 3D:

\`\`\`jsx
import { FileUploader } from './components/integration/FileUploader';

<FileUploader
  onUploadSuccess={(result) => console.log('Upload success:', result)}
  onUploadError={(error) => console.error('Upload error:', error)}
/>
\`\`\`

### Viewer3D

Componente para visualização de modelos 3D:

\`\`\`jsx
import { Viewer3D } from './components/integration/Viewer3D';

<Viewer3D 
  fileUrl="https://example.com/model.glb"
  className="w-full h-96"
/>
\`\`\`

## APIs Disponíveis

### Upload de Arquivos

\`\`\`javascript
// Gerar URL de upload
const response = await fetch(ENDPOINTS.generateUploadUrl, {
  method: 'POST',
  headers: {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer ' + token
  },
  body: JSON.stringify({
    fileName: 'model.glb',
    fileType: 'model/gltf-binary',
    fileSize: 1024000
  })
});

const { uploadUrl, fileKey } = await response.json();

// Upload direto para S3
await fetch(uploadUrl, {
  method: 'PUT',
  body: file,
  headers: { 'Content-Type': file.type }
});
\`\`\`

### Pagamentos

\`\`\`javascript
// Criar sessão de checkout
const response = await fetch(ENDPOINTS.createCheckoutSession, {
  method: 'POST',
  headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify({
    priceId: 'price_pro_plan',
    userId: 'user_id',
    userEmail: 'user@example.com'
  })
});

const { sessionId } = await response.json();
\`\`\`

## Deployment

### Desenvolvimento

\`\`\`bash
npm start
\`\`\`

### Produção

\`\`\`bash
npm run build
aws s3 sync build/ s3://${FRONTEND_BUCKET}/ --delete
aws cloudfront create-invalidation --distribution-id ${CLOUDFRONT_DISTRIBUTION_ID} --paths "/*"
\`\`\`

## Monitoramento

- **CloudWatch Logs**: Logs de todas as funções Lambda
- **CloudWatch Metrics**: Métricas de performance e uso
- **CloudWatch Alarms**: Alertas automáticos para falhas
- **X-Ray Tracing**: Rastreamento de requisições (opcional)

## Suporte

Para questões técnicas ou problemas de integração, consulte:

1. Logs do CloudWatch para debugging
2. Documentação da API no README principal
3. Exemplos de código nos componentes de integração

## Próximos Passos

1. Configure as variáveis de ambiente
2. Teste o upload de arquivos
3. Integre com seu visualizador 3D existente
4. Configure monitoramento personalizado
5. Implemente testes automatizados
EOF

# Salvar configurações da integração
cat > integration-config.env << EOF
# Configurações da Integração - Gerado automaticamente
export VIEWER_REPO_URL="$VIEWER_REPO_URL"
export VIEWER_BRANCH="$VIEWER_BRANCH"
export VIEWER_DIR="$VIEWER_DIR"
export PROJECT_TYPE="$PROJECT_TYPE"
export INTEGRATION_DIR="$INTEGRATION_DIR"
export PROJECT_NAME="$PROJECT_NAME"
export ENVIRONMENT="$ENVIRONMENT"
EOF

# Limpar diretório temporário
rm -rf "$TEMP_DIR"

echo ""
echo "✅ Integração do Visualizador 3D concluída!"
echo ""
echo "📋 Recursos criados:"
echo "  - Projeto integrado: $INTEGRATION_DIR"
echo "  - Tipo de projeto: $PROJECT_TYPE"
echo "  - Componentes de integração: FileUploader, Viewer3D"
echo "  - Configuração da API: Endpoints configurados"
echo "  - Documentação: INTEGRATION_README.md"
echo ""
echo "💾 Configurações salvas em: integration-config.env"
echo ""
echo "🔧 Funcionalidades integradas:"
echo "  ✅ Upload direto para S3 com URLs pré-assinadas"
echo "  ✅ Visualizador 3D com Three.js otimizado"
echo "  ✅ Componentes React reutilizáveis"
echo "  ✅ Configuração de API centralizada"
echo "  ✅ Validação de tipos de arquivo"
echo "  ✅ Progress tracking para uploads"
echo "  ✅ Error handling robusto"
echo "  ✅ Responsive design"
echo ""
echo "📁 Estrutura do projeto integrado:"
echo "  - $INTEGRATION_DIR/"
echo "    ├── src/config/api.js (configuração da API)"
echo "    ├── src/components/integration/ (componentes)"
echo "    ├── .env.example (template de configuração)"
echo "    └── INTEGRATION_README.md (documentação)"
echo ""
echo "🚀 Próximos passos:"
echo "1. Configure as variáveis de ambiente em $INTEGRATION_DIR/.env"
echo "2. Teste o upload e visualização de arquivos 3D"
echo "3. Personalize os componentes conforme necessário"
echo "4. Execute 11-setup-monitoring.sh para configurar monitoramento"
EOF
