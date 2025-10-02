import { useState } from 'react'
import { useAuth } from './hooks/useAuth'
import { usePayments } from './hooks/usePayments'
import { SimpleAuthModal } from './components/SimpleAuthModal'
import { Button } from '@/components/ui/button.jsx'
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card.jsx'
import { Input } from '@/components/ui/input.jsx'
import { Badge } from '@/components/ui/badge.jsx'
import { Upload, Eye, QrCode, LogOut, User, CreditCard, Settings, FileText, Box, Zap, Users, Shield } from 'lucide-react'
import './App.css'

function App() {
  const { user, loading, signOut, signIn } = useAuth()
  const { handleSubscription, loading: paymentLoading } = usePayments()
  const [files, setFiles] = useState([])
  const [showAuthModal, setShowAuthModal] = useState(false)

  const handleLogin = async () => {
    // Para demonstração, vamos fazer login direto com dados de teste
    const { data, error } = await signIn('usuario@teste.com', '123456')
    if (error) {
      console.log('Erro no login:', error)
    } else {
      console.log('Login realizado com sucesso:', data)
    }
  }

  const handleLogout = async () => {
    await signOut()
    setFiles([])
  }

  const handleUpload = (event) => {
    const uploadedFiles = Array.from(event.target.files)
    const newFiles = uploadedFiles.map(file => ({
      name: file.name,
      size: (file.size / 1024 / 1024).toFixed(2) + ' MB',
      uploadDate: new Date().toLocaleDateString('pt-BR'),
      id: Date.now() + Math.random()
    }))
    setFiles([...files, ...newFiles])
  }

  const generateQRCode = (fileName) => {
    alert(`QR Code gerado para: ${fileName}`)
  }

  const viewModel = (fileName) => {
    alert(`Abrindo visualizador 3D para: ${fileName}`)
  }

  if (loading) {
    return (
      <div className="min-h-screen bg-gray-50 flex items-center justify-center">
        <div className="text-center">
          <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-blue-600 mx-auto mb-4"></div>
          <p className="text-gray-600">Carregando...</p>
        </div>
      </div>
    )
  }

  if (!user) {
    return (
      <div className="min-h-screen bg-gradient-to-br from-blue-50 via-white to-purple-50">
        {/* Header */}
        <header className="bg-white/80 backdrop-blur-sm border-b border-gray-200 sticky top-0 z-50">
          <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
            <div className="flex justify-between items-center py-4">
              <div className="flex items-center space-x-2">
                <Box className="h-8 w-8 text-blue-600" />
                <span className="text-2xl font-bold text-gray-900">Visualizador 3D</span>
              </div>
              <Button onClick={handleLogin} className="bg-blue-600 hover:bg-blue-700">
                Entrar / Criar Conta
              </Button>
            </div>
          </div>
        </header>

        {/* Hero Section */}
        <section className="py-20 px-4 sm:px-6 lg:px-8">
          <div className="max-w-4xl mx-auto text-center">
            <h1 className="text-5xl md:text-6xl font-bold text-gray-900 mb-6">
              Visualize seus projetos 3D
              <span className="text-blue-600 block">diretamente no navegador</span>
            </h1>
            <p className="text-xl text-gray-600 mb-8 max-w-2xl mx-auto">
              Compartilhe modelos 3D, arquivos BIM e projetos de engenharia com clientes e equipes de forma simples e profissional.
            </p>
            <div className="flex flex-col sm:flex-row gap-4 justify-center">
              <Button onClick={handleLogin} size="lg" className="bg-blue-600 hover:bg-blue-700 text-lg px-8 py-3">
                Começar Gratuitamente
              </Button>
              <Button variant="outline" size="lg" className="text-lg px-8 py-3">
                Ver Demonstração
              </Button>
            </div>
          </div>
        </section>

        {/* Features Section */}
        <section className="py-16 px-4 sm:px-6 lg:px-8 bg-white">
          <div className="max-w-6xl mx-auto">
            <h2 className="text-3xl font-bold text-center text-gray-900 mb-12">
              Recursos Principais
            </h2>
            <div className="grid grid-cols-1 md:grid-cols-3 gap-8">
              <div className="text-center p-6">
                <div className="bg-blue-100 w-16 h-16 rounded-full flex items-center justify-center mx-auto mb-4">
                  <Upload className="h-8 w-8 text-blue-600" />
                </div>
                <h3 className="text-xl font-semibold mb-2">Upload Simples</h3>
                <p className="text-gray-600">Faça upload de arquivos 3D em diversos formatos: GLB, GLTF, OBJ, FBX, IFC</p>
              </div>
              <div className="text-center p-6">
                <div className="bg-purple-100 w-16 h-16 rounded-full flex items-center justify-center mx-auto mb-4">
                  <Eye className="h-8 w-8 text-purple-600" />
                </div>
                <h3 className="text-xl font-semibold mb-2">Visualização Interativa</h3>
                <p className="text-gray-600">Rotação, zoom, seções e explosão de modelos diretamente no navegador</p>
              </div>
              <div className="text-center p-6">
                <div className="bg-green-100 w-16 h-16 rounded-full flex items-center justify-center mx-auto mb-4">
                  <QrCode className="h-8 w-8 text-green-600" />
                </div>
                <h3 className="text-xl font-semibold mb-2">Compartilhamento Fácil</h3>
                <p className="text-gray-600">Gere links e QR Codes para compartilhar projetos com clientes</p>
              </div>
            </div>
          </div>
        </section>

        {/* Pricing Section */}
        <section className="py-16 px-4 sm:px-6 lg:px-8 bg-gray-50">
          <div className="max-w-6xl mx-auto">
            <h2 className="text-3xl font-bold text-center text-gray-900 mb-12">
              Planos de Assinatura
            </h2>
            <div className="grid grid-cols-1 md:grid-cols-3 gap-8">
              <Card className="relative">
                <CardHeader>
                  <CardTitle className="text-2xl">Básico</CardTitle>
                  <CardDescription>Ideal para freelancers</CardDescription>
                  <div className="text-3xl font-bold">R$ 29<span className="text-lg font-normal">/mês</span></div>
                </CardHeader>
                <CardContent className="space-y-4">
                  <ul className="space-y-2">
                    <li className="flex items-center"><Shield className="h-4 w-4 text-green-500 mr-2" />Até 5 projetos</li>
                    <li className="flex items-center"><Shield className="h-4 w-4 text-green-500 mr-2" />2GB de armazenamento</li>
                    <li className="flex items-center"><Shield className="h-4 w-4 text-green-500 mr-2" />Visualização básica</li>
                    <li className="flex items-center"><Shield className="h-4 w-4 text-green-500 mr-2" />Suporte por email</li>
                  </ul>
                  <Button 
                    className="w-full" 
                    variant="outline"
                    onClick={() => handleSubscription('enterprise')}
                    disabled={paymentLoading}
                  >
                    {paymentLoading ? 'Processando...' : 'Escolher Plano'}
                  </Button>
                </CardContent>
              </Card>

              <Card className="relative border-blue-500 border-2">
                <Badge className="absolute -top-3 left-1/2 transform -translate-x-1/2 bg-blue-600">
                  Mais Popular
                </Badge>
                <CardHeader>
                  <CardTitle className="text-2xl">Pro</CardTitle>
                  <CardDescription>Para pequenas equipes</CardDescription>
                  <div className="text-3xl font-bold">R$ 79<span className="text-lg font-normal">/mês</span></div>
                </CardHeader>
                <CardContent className="space-y-4">
                  <ul className="space-y-2">
                    <li className="flex items-center"><Zap className="h-4 w-4 text-blue-500 mr-2" />Projetos ilimitados</li>
                    <li className="flex items-center"><Zap className="h-4 w-4 text-blue-500 mr-2" />20GB de armazenamento</li>
                    <li className="flex items-center"><Zap className="h-4 w-4 text-blue-500 mr-2" />QR Codes e links</li>
                    <li className="flex items-center"><Zap className="h-4 w-4 text-blue-500 mr-2" />Recursos avançados</li>
                    <li className="flex items-center"><Zap className="h-4 w-4 text-blue-500 mr-2" />Suporte prioritário</li>
                  </ul>
                  <Button 
                    className="w-full bg-blue-600 hover:bg-blue-700"
                    onClick={() => handleSubscription('pro')}
                    disabled={paymentLoading}
                  >
                    {paymentLoading ? 'Processando...' : 'Escolher Plano'}
                  </Button>
                </CardContent>
              </Card>

              <Card className="relative">
                <CardHeader>
                  <CardTitle className="text-2xl">Empresarial</CardTitle>
                  <CardDescription>Para grandes equipes</CardDescription>
                  <div className="text-3xl font-bold">R$ 199<span className="text-lg font-normal">/mês</span></div>
                </CardHeader>
                <CardContent className="space-y-4">
                  <ul className="space-y-2">
                    <li className="flex items-center"><Users className="h-4 w-4 text-purple-500 mr-2" />Usuários ilimitados</li>
                    <li className="flex items-center"><Users className="h-4 w-4 text-purple-500 mr-2" />100GB de armazenamento</li>
                    <li className="flex items-center"><Users className="h-4 w-4 text-purple-500 mr-2" />Gestão de equipes</li>
                    <li className="flex items-center"><Users className="h-4 w-4 text-purple-500 mr-2" />API personalizada</li>
                    <li className="flex items-center"><Users className="h-4 w-4 text-purple-500 mr-2" />Suporte dedicado</li>
                  </ul>
                  <Button 
                    className="w-full" 
                    variant="outline"
                    onClick={() => handleSubscription('enterprise')}
                    disabled={paymentLoading}
                  >
                    {paymentLoading ? 'Processando...' : 'Escolher Plano'}
                  </Button>
                </CardContent>
              </Card>
            </div>
          </div>
        </section>

        {/* Footer */}
        <footer className="bg-gray-900 text-white py-12 px-4 sm:px-6 lg:px-8">
          <div className="max-w-6xl mx-auto">
            <div className="grid grid-cols-1 md:grid-cols-4 gap-8">
              <div>
                <div className="flex items-center space-x-2 mb-4">
                  <Box className="h-6 w-6" />
                  <span className="text-xl font-bold">Visualizador 3D</span>
                </div>
                <p className="text-gray-400">
                  A plataforma mais simples para compartilhar e visualizar projetos 3D online.
                </p>
              </div>
              <div>
                <h3 className="font-semibold mb-4">Produto</h3>
                <ul className="space-y-2 text-gray-400">
                  <li>Recursos</li>
                  <li>Preços</li>
                  <li>Demonstração</li>
                </ul>
              </div>
              <div>
                <h3 className="font-semibold mb-4">Suporte</h3>
                <ul className="space-y-2 text-gray-400">
                  <li>Documentação</li>
                  <li>Contato</li>
                  <li>FAQ</li>
                </ul>
              </div>
              <div>
                <h3 className="font-semibold mb-4">Legal</h3>
                <ul className="space-y-2 text-gray-400">
                  <li>Termos de Uso</li>
                  <li>Política de Privacidade</li>
                </ul>
              </div>
            </div>
            <div className="border-t border-gray-800 mt-8 pt-8 text-center text-gray-400">
              <p>&copy; 2024 Visualizador 3D. Todos os direitos reservados.</p>
            </div>
          </div>
        </footer>
      </div>
    )
  }

  return (
    <div className="min-h-screen bg-gray-50">
      {/* Header do Dashboard */}
      <header className="bg-white shadow-sm border-b">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="flex justify-between items-center py-4">
            <div className="flex items-center space-x-4">
              <Box className="h-8 w-8 text-blue-600" />
              <div>
                <h1 className="text-2xl font-bold text-gray-900">Painel do Assinante</h1>
                <p className="text-sm text-gray-500">Bem-vindo, {user.user_metadata?.name || user.email}</p>
              </div>
            </div>
            <div className="flex items-center space-x-4">
              <Badge variant="secondary" className="bg-blue-100 text-blue-800">
                Plano Pro
              </Badge>
              <Button variant="ghost" size="sm">
                <Settings className="h-4 w-4 mr-2" />
                Configurações
              </Button>
              <Button variant="destructive" onClick={handleLogout} size="sm">
                <LogOut className="h-4 w-4 mr-2" />
                Sair
              </Button>
            </div>
          </div>
        </div>
      </header>

      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
        {/* Stats Cards */}
        <div className="grid grid-cols-1 md:grid-cols-4 gap-6 mb-8">
          <Card>
            <CardContent className="p-6">
              <div className="flex items-center justify-between">
                <div>
                  <p className="text-sm font-medium text-gray-600">Projetos</p>
                  <p className="text-2xl font-bold text-gray-900">{files.length}</p>
                </div>
                <FileText className="h-8 w-8 text-blue-600" />
              </div>
            </CardContent>
          </Card>
          
          <Card>
            <CardContent className="p-6">
              <div className="flex items-center justify-between">
                <div>
                  <p className="text-sm font-medium text-gray-600">Limite</p>
                  <p className="text-2xl font-bold text-gray-900">50</p>
                </div>
                <Box className="h-8 w-8 text-green-600" />
              </div>
            </CardContent>
          </Card>

          <Card>
            <CardContent className="p-6">
              <div className="flex items-center justify-between">
                <div>
                  <p className="text-sm font-medium text-gray-600">Plano</p>
                  <p className="text-2xl font-bold text-gray-900">Pro</p>
                </div>
                <CreditCard className="h-8 w-8 text-purple-600" />
              </div>
            </CardContent>
          </Card>

          <Card>
            <CardContent className="p-6">
              <div className="flex items-center justify-between">
                <div>
                  <p className="text-sm font-medium text-gray-600">Usuário</p>
                  <p className="text-2xl font-bold text-gray-900">Ativo</p>
                </div>
                <User className="h-8 w-8 text-orange-600" />
              </div>
            </CardContent>
          </Card>
        </div>

        {/* Upload Section */}
        <Card className="mb-8">
          <CardHeader>
            <CardTitle className="flex items-center">
              <Upload className="h-5 w-5 mr-2" />
              Upload de Arquivos 3D
            </CardTitle>
            <CardDescription>
              Faça upload de seus modelos 3D (GLB, GLTF, OBJ, FBX, IFC)
            </CardDescription>
          </CardHeader>
          <CardContent>
            <div className="border-2 border-dashed border-gray-300 rounded-lg p-8 text-center hover:border-blue-400 transition-colors">
              <Upload className="h-12 w-12 text-gray-400 mx-auto mb-4" />
              <p className="text-lg font-medium text-gray-900 mb-2">
                Arraste arquivos aqui ou clique para selecionar
              </p>
              <p className="text-sm text-gray-500 mb-4">
                Suporte para GLB, GLTF, OBJ, FBX, IFC (máx. 100MB por arquivo)
              </p>
              <Input
                type="file"
                multiple
                accept=".glb,.gltf,.obj,.fbx,.ifc"
                onChange={handleUpload}
                className="hidden"
                id="file-upload"
              />
              <Button asChild>
                <label htmlFor="file-upload" className="cursor-pointer">
                  Selecionar Arquivos
                </label>
              </Button>
            </div>
          </CardContent>
        </Card>

        {/* Projects List */}
        <Card>
          <CardHeader>
            <CardTitle>Meus Projetos</CardTitle>
            <CardDescription>
              Gerencie e visualize seus modelos 3D
            </CardDescription>
          </CardHeader>
          <CardContent>
            {files.length === 0 ? (
              <div className="text-center py-12">
                <Box className="h-16 w-16 text-gray-300 mx-auto mb-4" />
                <p className="text-lg font-medium text-gray-900 mb-2">
                  Nenhum projeto ainda
                </p>
                <p className="text-gray-500">
                  Faça upload do seu primeiro modelo 3D para começar
                </p>
              </div>
            ) : (
              <div className="space-y-4">
                {files.map((file) => (
                  <div key={file.id} className="flex items-center justify-between p-4 border rounded-lg hover:bg-gray-50 transition-colors">
                    <div className="flex items-center space-x-4">
                      <div className="bg-blue-100 p-2 rounded-lg">
                        <Box className="h-6 w-6 text-blue-600" />
                      </div>
                      <div>
                        <h3 className="font-medium text-gray-900">{file.name}</h3>
                        <p className="text-sm text-gray-500">
                          {file.size} • Enviado em {file.uploadDate}
                        </p>
                      </div>
                    </div>
                    <div className="flex items-center space-x-2">
                      <Button
                        size="sm"
                        onClick={() => viewModel(file.name)}
                        className="bg-blue-600 hover:bg-blue-700"
                      >
                        <Eye className="h-4 w-4 mr-1" />
                        Visualizar
                      </Button>
                      <Button
                        size="sm"
                        variant="outline"
                        onClick={() => generateQRCode(file.name)}
                      >
                        <QrCode className="h-4 w-4 mr-1" />
                        QR Code
                      </Button>
                    </div>
                  </div>
                ))}
              </div>
            )}
          </CardContent>
        </Card>
      </div>

      <SimpleAuthModal 
        isOpen={showAuthModal} 
        onClose={() => setShowAuthModal(false)} 
      />
    </div>
  )
}

export default App
