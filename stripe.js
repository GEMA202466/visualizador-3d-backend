import { loadStripe } from '@stripe/stripe-js'

// Para desenvolvimento, você pode usar a chave pública de teste do Stripe
// Em produção, substitua pela sua chave pública real
const stripePublishableKey = 'pk_test_51234567890abcdef' // Chave de teste - substitua pela real

// Configuração temporária para desenvolvimento
const isDevelopment = true

let stripePromise

if (isDevelopment) {
  // Para desenvolvimento, vamos simular o Stripe
  stripePromise = Promise.resolve({
    redirectToCheckout: async ({ sessionId }) => {
      // Simulação de redirecionamento para checkout
      console.log('Simulando redirecionamento para checkout com sessionId:', sessionId)
      alert('Simulação: Redirecionando para o checkout do Stripe...')
      return { error: null }
    }
  })
} else {
  // Configuração real do Stripe para produção
  stripePromise = loadStripe(stripePublishableKey)
}

export { stripePromise }

// Simulação de preços dos planos
export const pricingPlans = {
  basic: {
    id: 'price_basic',
    name: 'Básico',
    price: 29,
    currency: 'BRL',
    interval: 'month',
    features: [
      'Até 5 projetos',
      '2GB de armazenamento',
      'Visualização básica',
      'Suporte por email'
    ]
  },
  pro: {
    id: 'price_pro',
    name: 'Pro',
    price: 79,
    currency: 'BRL',
    interval: 'month',
    features: [
      'Projetos ilimitados',
      '20GB de armazenamento',
      'QR Codes e links',
      'Recursos avançados',
      'Suporte prioritário'
    ]
  },
  enterprise: {
    id: 'price_enterprise',
    name: 'Empresarial',
    price: 199,
    currency: 'BRL',
    interval: 'month',
    features: [
      'Usuários ilimitados',
      '100GB de armazenamento',
      'Gestão de equipes',
      'API personalizada',
      'Suporte dedicado'
    ]
  }
}

// Função para criar sessão de checkout (simulada)
export const createCheckoutSession = async (priceId) => {
  try {
    if (isDevelopment) {
      // Simulação para desenvolvimento
      return {
        sessionId: 'cs_test_' + Date.now(),
        url: 'https://checkout.stripe.com/pay/cs_test_' + Date.now()
      }
    } else {
      // Em produção, você faria uma chamada para seu backend
      const response = await fetch('/api/create-checkout-session', {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          priceId: priceId,
        }),
      })

      const session = await response.json()
      return session
    }
  } catch (error) {
    console.error('Erro ao criar sessão de checkout:', error)
    throw error
  }
}
