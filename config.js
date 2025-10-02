// Configuração das APIs e serviços
export const config = {
  supabase: {
    url: import.meta.env.VITE_SUPABASE_URL || 'https://demo.supabase.co',
    anonKey: import.meta.env.VITE_SUPABASE_ANON_KEY || 'demo-key'
  },
  stripe: {
    publishableKey: import.meta.env.VITE_STRIPE_PUBLISHABLE_KEY || 'pk_test_demo'
  },
  api: {
    uploadUrl: import.meta.env.VITE_UPLOAD_API_URL || '/api/upload',
    paymentsUrl: import.meta.env.VITE_PAYMENTS_API_URL || '/api/payments'
  }
}

// Configuração de planos
export const plans = {
  basic: {
    id: 'basic',
    name: 'Básico',
    price: 29,
    priceId: 'price_basic',
    features: [
      '10 projetos',
      '5GB storage',
      'Suporte básico'
    ],
    limits: {
      projects: 10,
      storage: 5 * 1024 * 1024 * 1024 // 5GB em bytes
    }
  },
  pro: {
    id: 'pro',
    name: 'Pro',
    price: 79,
    priceId: 'price_pro',
    features: [
      '50 projetos',
      '50GB storage',
      'API access',
      'Suporte prioritário'
    ],
    limits: {
      projects: 50,
      storage: 50 * 1024 * 1024 * 1024 // 50GB em bytes
    }
  },
  enterprise: {
    id: 'enterprise',
    name: 'Empresarial',
    price: 199,
    priceId: 'price_enterprise',
    features: [
      'Projetos ilimitados',
      '500GB storage',
      'White-label',
      'Suporte 24/7'
    ],
    limits: {
      projects: -1, // ilimitado
      storage: 500 * 1024 * 1024 * 1024 // 500GB em bytes
    }
  }
}

// Tipos de arquivo suportados
export const supportedFileTypes = {
  'model/gltf-binary': { ext: '.glb', name: 'GLTF Binary' },
  'model/gltf+json': { ext: '.gltf', name: 'GLTF JSON' },
  'application/octet-stream': { ext: '.obj', name: 'Wavefront OBJ' },
  'model/obj': { ext: '.obj', name: 'Wavefront OBJ' },
  'application/zip': { ext: '.zip', name: 'ZIP Archive' }
}

// Configurações do visualizador 3D
export const viewerConfig = {
  maxFileSize: 100 * 1024 * 1024, // 100MB
  camera: {
    fov: 75,
    near: 0.1,
    far: 1000,
    position: [5, 5, 5]
  },
  controls: {
    enableDamping: true,
    dampingFactor: 0.05,
    enableZoom: true,
    enableRotate: true,
    enablePan: true
  },
  lighting: {
    ambient: { color: 0x404040, intensity: 0.6 },
    directional: { color: 0xffffff, intensity: 0.8, position: [10, 10, 5] }
  }
}
