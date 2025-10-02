import { useState } from 'react'
import { stripePromise, createCheckoutSession } from '../lib/stripe'

export function usePayments() {
  const [loading, setLoading] = useState(false)
  const [error, setError] = useState(null)

  const redirectToCheckout = async (priceId) => {
    try {
      setLoading(true)
      setError(null)

      // Criar sessão de checkout
      const { sessionId } = await createCheckoutSession(priceId)

      // Obter instância do Stripe
      const stripe = await stripePromise

      // Redirecionar para checkout
      const { error } = await stripe.redirectToCheckout({
        sessionId: sessionId,
      })

      if (error) {
        setError(error.message)
      }
    } catch (err) {
      setError(err.message)
      console.error('Erro no checkout:', err)
    } finally {
      setLoading(false)
    }
  }

  const handleSubscription = async (planId) => {
    try {
      setLoading(true)
      setError(null)

      // Mapear planId para priceId do Stripe
      const priceMapping = {
        'basic': 'price_basic',
        'pro': 'price_pro',
        'enterprise': 'price_enterprise'
      }

      const priceId = priceMapping[planId]
      if (!priceId) {
        throw new Error('Plano não encontrado')
      }

      await redirectToCheckout(priceId)
    } catch (err) {
      setError(err.message)
      console.error('Erro ao processar assinatura:', err)
    } finally {
      setLoading(false)
    }
  }

  return {
    loading,
    error,
    handleSubscription,
    redirectToCheckout
  }
}
