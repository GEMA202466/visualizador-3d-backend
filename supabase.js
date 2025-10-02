import { createClient } from '@supabase/supabase-js'

// Para desenvolvimento, você pode usar estas configurações temporárias
// Em produção, substitua pelas suas credenciais reais do Supabase
const supabaseUrl = 'https://your-project-url.supabase.co'
const supabaseAnonKey = 'your-anon-key'

// Configuração temporária para desenvolvimento
// Quando você tiver um projeto Supabase real, substitua estas URLs
const isDevelopment = true

let supabase

if (isDevelopment) {
  // Para desenvolvimento, vamos simular o Supabase
  supabase = {
    auth: {
      signUp: async ({ email, password }) => {
        // Simulação de cadastro
        return {
          data: {
            user: {
              id: 'dev-user-' + Date.now(),
              email: email,
              user_metadata: { name: email.split('@')[0] }
            }
          },
          error: null
        }
      },
      signInWithPassword: async ({ email, password }) => {
        // Simulação de login
        return {
          data: {
            user: {
              id: 'dev-user-' + Date.now(),
              email: email,
              user_metadata: { name: email.split('@')[0] }
            },
            session: {
              access_token: 'dev-token-' + Date.now()
            }
          },
          error: null
        }
      },
      signOut: async () => {
        return { error: null }
      },
      getSession: async () => {
        return { data: { session: null }, error: null }
      },
      onAuthStateChange: (callback) => {
        // Simulação de listener de mudança de estado
        return {
          data: { subscription: { unsubscribe: () => {} } }
        }
      }
    },
    from: (table) => ({
      select: () => ({
        eq: () => ({ data: [], error: null })
      }),
      insert: () => ({ data: [], error: null }),
      update: () => ({ data: [], error: null }),
      delete: () => ({ data: [], error: null })
    })
  }
} else {
  // Configuração real do Supabase para produção
  supabase = createClient(supabaseUrl, supabaseAnonKey)
}

export { supabase }
