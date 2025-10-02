import { Suspense, useRef, useState } from 'react'
import { Canvas, useFrame, useLoader } from '@react-three/fiber'
import { OrbitControls, Environment, ContactShadows, Text, Box } from '@react-three/drei'
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader'
import { OBJLoader } from 'three/examples/jsm/loaders/OBJLoader'
import { Button } from '@/components/ui/button.jsx'
import { Card, CardContent } from '@/components/ui/card.jsx'
import { Badge } from '@/components/ui/badge.jsx'
import { 
  Play, 
  Pause, 
  RotateCcw, 
  ZoomIn, 
  ZoomOut, 
  Settings,
  Maximize,
  Download,
  Share2
} from 'lucide-react'
import * as THREE from 'three'

// Componente do modelo 3D
function Model({ url, fileType }) {
  const meshRef = useRef()
  const [model, setModel] = useState(null)
  const [error, setError] = useState(null)

  // Carregar modelo baseado no tipo
  try {
    let loadedModel
    if (fileType?.includes('gltf') || url?.endsWith('.glb') || url?.endsWith('.gltf')) {
      loadedModel = useLoader(GLTFLoader, url)
      if (loadedModel.scene) {
        if (!model) setModel(loadedModel.scene)
      }
    } else if (fileType?.includes('obj') || url?.endsWith('.obj')) {
      loadedModel = useLoader(OBJLoader, url)
      if (!model) setModel(loadedModel)
    }
  } catch (err) {
    if (!error) setError(err.message)
  }

  // Animação de rotação
  useFrame((state, delta) => {
    if (meshRef.current) {
      meshRef.current.rotation.y += delta * 0.2
    }
  })

  if (error) {
    return (
      <Text
        position={[0, 0, 0]}
        fontSize={0.5}
        color="red"
        anchorX="center"
        anchorY="middle"
      >
        Erro ao carregar modelo
      </Text>
    )
  }

  if (!model) {
    return (
      <Box ref={meshRef} args={[1, 1, 1]} position={[0, 0, 0]}>
        <meshStandardMaterial color="gray" />
      </Box>
    )
  }

  return (
    <primitive 
      ref={meshRef} 
      object={model} 
      scale={[1, 1, 1]}
      position={[0, 0, 0]}
    />
  )
}

// Componente de loading
function Loader() {
  return (
    <div className="flex items-center justify-center h-full">
      <div className="text-center">
        <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-blue-600 mx-auto mb-4"></div>
        <p className="text-gray-600">Carregando modelo 3D...</p>
      </div>
    </div>
  )
}

// Componente principal do visualizador
export function Viewer3D({ 
  fileUrl, 
  fileType, 
  fileName = 'Modelo 3D',
  className = '',
  showControls = true,
  autoRotate = false 
}) {
  const [isPlaying, setIsPlaying] = useState(autoRotate)
  const [isFullscreen, setIsFullscreen] = useState(false)
  const canvasRef = useRef()

  const handleReset = () => {
    // Reset da câmera será implementado via ref dos controles
    window.location.reload() // Solução temporária
  }

  const handleFullscreen = () => {
    if (!document.fullscreenElement) {
      canvasRef.current?.requestFullscreen()
      setIsFullscreen(true)
    } else {
      document.exitFullscreen()
      setIsFullscreen(false)
    }
  }

  const handleDownload = () => {
    if (fileUrl) {
      const link = document.createElement('a')
      link.href = fileUrl
      link.download = fileName
      link.click()
    }
  }

  const handleShare = async () => {
    if (navigator.share) {
      try {
        await navigator.share({
          title: fileName,
          text: 'Confira este modelo 3D',
          url: window.location.href
        })
      } catch (err) {
        console.log('Erro ao compartilhar:', err)
      }
    } else {
      // Fallback: copiar URL para clipboard
      navigator.clipboard.writeText(window.location.href)
      alert('Link copiado para a área de transferência!')
    }
  }

  if (!fileUrl) {
    return (
      <Card className={`${className}`}>
        <CardContent className="flex items-center justify-center h-96">
          <div className="text-center">
            <div className="w-24 h-24 bg-gray-100 rounded-lg flex items-center justify-center mx-auto mb-4">
              <Settings className="h-12 w-12 text-gray-400" />
            </div>
            <h3 className="text-lg font-medium text-gray-900 mb-2">Nenhum modelo selecionado</h3>
            <p className="text-gray-600">Selecione um projeto para visualizar</p>
          </div>
        </CardContent>
      </Card>
    )
  }

  return (
    <Card className={`${className} relative overflow-hidden`}>
      {/* Header com informações do arquivo */}
      <div className="absolute top-4 left-4 z-10">
        <Badge variant="secondary" className="bg-white/90 backdrop-blur-sm">
          {fileName}
        </Badge>
      </div>

      {/* Controles do visualizador */}
      {showControls && (
        <div className="absolute top-4 right-4 z-10 flex space-x-2">
          <Button
            size="sm"
            variant="outline"
            className="bg-white/90 backdrop-blur-sm"
            onClick={() => setIsPlaying(!isPlaying)}
          >
            {isPlaying ? <Pause className="h-4 w-4" /> : <Play className="h-4 w-4" />}
          </Button>
          <Button
            size="sm"
            variant="outline"
            className="bg-white/90 backdrop-blur-sm"
            onClick={handleReset}
          >
            <RotateCcw className="h-4 w-4" />
          </Button>
          <Button
            size="sm"
            variant="outline"
            className="bg-white/90 backdrop-blur-sm"
            onClick={handleFullscreen}
          >
            <Maximize className="h-4 w-4" />
          </Button>
        </div>
      )}

      {/* Controles inferiores */}
      {showControls && (
        <div className="absolute bottom-4 right-4 z-10 flex space-x-2">
          <Button
            size="sm"
            variant="outline"
            className="bg-white/90 backdrop-blur-sm"
            onClick={handleDownload}
          >
            <Download className="h-4 w-4" />
          </Button>
          <Button
            size="sm"
            variant="outline"
            className="bg-white/90 backdrop-blur-sm"
            onClick={handleShare}
          >
            <Share2 className="h-4 w-4" />
          </Button>
        </div>
      )}

      {/* Canvas 3D */}
      <div ref={canvasRef} className="w-full h-96">
        <Canvas
          camera={{ position: [5, 5, 5], fov: 75 }}
          shadows
          className="bg-gradient-to-br from-gray-50 to-gray-100"
        >
          {/* Iluminação */}
          <ambientLight intensity={0.6} />
          <directionalLight 
            position={[10, 10, 5]} 
            intensity={0.8} 
            castShadow
            shadow-mapSize-width={2048}
            shadow-mapSize-height={2048}
          />
          
          {/* Controles de órbita */}
          <OrbitControls 
            enableDamping 
            dampingFactor={0.05}
            autoRotate={isPlaying}
            autoRotateSpeed={2}
          />
          
          {/* Ambiente */}
          <Environment preset="studio" />
          
          {/* Sombras de contato */}
          <ContactShadows 
            position={[0, -1, 0]} 
            opacity={0.4} 
            scale={10} 
            blur={2} 
            far={4} 
          />
          
          {/* Modelo 3D */}
          <Suspense fallback={null}>
            <Model url={fileUrl} fileType={fileType} />
          </Suspense>
        </Canvas>
      </div>

      {/* Loading overlay */}
      <Suspense fallback={<Loader />}>
        <div style={{ display: 'none' }}>
          <Model url={fileUrl} fileType={fileType} />
        </div>
      </Suspense>
    </Card>
  )
}

// Componente simplificado para preview
export function Viewer3DPreview({ project, className = '' }) {
  return (
    <Viewer3D
      fileUrl={project?.file_url}
      fileType={project?.file_type}
      fileName={project?.name}
      className={className}
      showControls={false}
      autoRotate={true}
    />
  )
}
