import { useState, useCallback } from 'react'
import { useDropzone } from 'react-dropzone'
import { Button } from '@/components/ui/button.jsx'
import { Progress } from '@/components/ui/progress.jsx'
import { Alert, AlertDescription } from '@/components/ui/alert.jsx'
import { Upload, FileText, AlertCircle, CheckCircle } from 'lucide-react'
import { useAuth } from '../hooks/useAuth.jsx'
import { projects } from '../lib/supabase.js'
import { config, supportedFileTypes } from '../lib/config.js'
import { v4 as uuidv4 } from 'uuid'

export function FileUploader({ onUploadSuccess, onUploadError }) {
  const { user, profile } = useAuth()
  const [uploading, setUploading] = useState(false)
  const [progress, setProgress] = useState(0)
  const [error, setError] = useState(null)
  const [success, setSuccess] = useState(false)

  const validateFile = (file) => {
    // Verificar tipo de arquivo
    const isValidType = Object.keys(supportedFileTypes).includes(file.type) ||
                       file.name.toLowerCase().endsWith('.obj') ||
                       file.name.toLowerCase().endsWith('.fbx') ||
                       file.name.toLowerCase().endsWith('.glb') ||
                       file.name.toLowerCase().endsWith('.gltf')

    if (!isValidType) {
      return 'Tipo de arquivo não suportado. Use GLB, GLTF, OBJ, FBX ou ZIP.'
    }

    // Verificar tamanho
    if (file.size > config.viewerConfig.maxFileSize) {
      return 'Arquivo muito grande. Máximo permitido: 100MB.'
    }

    // Verificar limites do usuário
    if (profile) {
      if (profile.projects_count >= profile.projects_limit && profile.projects_limit !== -1) {
        return 'Limite de projetos atingido. Faça upgrade do seu plano.'
      }

      if (profile.storage_used + file.size > profile.storage_limit) {
        return 'Limite de armazenamento atingido. Faça upgrade do seu plano.'
      }
    }

    return null
  }

  const simulateUpload = async (file) => {
    return new Promise((resolve) => {
      let currentProgress = 0
      const interval = setInterval(() => {
        currentProgress += Math.random() * 15
        if (currentProgress >= 100) {
          currentProgress = 100
          clearInterval(interval)
          resolve()
        }
        setProgress(Math.min(currentProgress, 100))
      }, 200)
    })
  }

  const onDrop = useCallback(async (acceptedFiles) => {
    const file = acceptedFiles[0]
    if (!file) return

    setError(null)
    setSuccess(false)
    setUploading(true)
    setProgress(0)

    try {
      // Validar arquivo
      const validationError = validateFile(file)
      if (validationError) {
        setError(validationError)
        return
      }

      // Simular upload (em produção, usaria URLs pré-assinadas)
      await simulateUpload(file)

      // Criar projeto no banco de dados
      const projectData = {
        user_id: user.id,
        name: file.name.replace(/\.[^/.]+$/, ''),
        file_name: file.name,
        file_size: file.size,
        file_type: file.type || 'application/octet-stream',
        file_url: `https://demo-bucket.s3.amazonaws.com/uploads/${user.id}/${uuidv4()}-${file.name}`,
        processing_status: 'processing',
        metadata: {
          original_name: file.name,
          upload_timestamp: new Date().toISOString()
        }
      }

      const { data: project, error: projectError } = await projects.createProject(projectData)
      
      if (projectError) {
        throw new Error(projectError.message)
      }

      setSuccess(true)
      setProgress(100)
      
      // Simular processamento
      setTimeout(() => {
        projects.updateProject(project.id, {
          processing_status: 'completed',
          thumbnail_url: `https://demo-thumbnails.s3.amazonaws.com/${project.id}.jpg`
        })
      }, 3000)

      if (onUploadSuccess) {
        onUploadSuccess(project)
      }

    } catch (error) {
      console.error('Upload error:', error)
      setError(error.message || 'Erro durante o upload')
      if (onUploadError) {
        onUploadError(error)
      }
    } finally {
      setUploading(false)
      setTimeout(() => {
        setProgress(0)
        setSuccess(false)
        setError(null)
      }, 3000)
    }
  }, [user, profile, onUploadSuccess, onUploadError])

  const { getRootProps, getInputProps, isDragActive } = useDropzone({
    onDrop,
    accept: {
      'model/gltf-binary': ['.glb'],
      'model/gltf+json': ['.gltf'],
      'application/octet-stream': ['.obj', '.fbx'],
      'model/obj': ['.obj'],
      'application/zip': ['.zip']
    },
    maxSize: config.viewerConfig.maxFileSize,
    multiple: false,
    disabled: uploading
  })

  if (!user) {
    return (
      <Alert>
        <AlertCircle className="h-4 w-4" />
        <AlertDescription>
          Faça login para fazer upload de arquivos 3D.
        </AlertDescription>
      </Alert>
    )
  }

  return (
    <div className="space-y-4">
      <div
        {...getRootProps()}
        className={`border-2 border-dashed rounded-lg p-8 text-center cursor-pointer transition-all duration-200 ${
          isDragActive 
            ? 'border-blue-400 bg-blue-50' 
            : uploading 
              ? 'border-gray-200 bg-gray-50 cursor-not-allowed' 
              : 'border-gray-300 hover:border-gray-400 hover:bg-gray-50'
        }`}
      >
        <input {...getInputProps()} />
        
        <div className="space-y-4">
          {uploading ? (
            <div className="space-y-3">
              <Upload className="h-12 w-12 text-blue-500 mx-auto animate-pulse" />
              <div>
                <p className="text-lg font-medium text-gray-900">Fazendo upload...</p>
                <p className="text-sm text-gray-600">{Math.round(progress)}% concluído</p>
              </div>
              <Progress value={progress} className="w-full max-w-xs mx-auto" />
            </div>
          ) : success ? (
            <div className="space-y-3">
              <CheckCircle className="h-12 w-12 text-green-500 mx-auto" />
              <div>
                <p className="text-lg font-medium text-green-900">Upload concluído!</p>
                <p className="text-sm text-green-600">Arquivo enviado com sucesso</p>
              </div>
            </div>
          ) : (
            <div className="space-y-3">
              <Upload className="h-12 w-12 text-gray-400 mx-auto" />
              <div>
                <p className="text-lg font-medium text-gray-900">
                  {isDragActive
                    ? 'Solte o arquivo aqui...'
                    : 'Arraste e solte seu arquivo 3D aqui'}
                </p>
                <p className="text-sm text-gray-600">
                  ou clique para selecionar um arquivo
                </p>
              </div>
              <Button variant="outline" disabled={uploading}>
                <FileText className="mr-2 h-4 w-4" />
                Selecionar Arquivo
              </Button>
            </div>
          )}
        </div>
      </div>

      <div className="text-xs text-gray-500 space-y-1">
        <p>Formatos suportados: GLB, GLTF, OBJ, FBX, ZIP</p>
        <p>Tamanho máximo: 100MB</p>
        {profile && (
          <p>
            Projetos: {profile.projects_count}/{profile.projects_limit === -1 ? '∞' : profile.projects_limit} | 
            Storage: {Math.round(profile.storage_used / (1024 * 1024))}MB/{Math.round(profile.storage_limit / (1024 * 1024))}MB
          </p>
        )}
      </div>

      {error && (
        <Alert variant="destructive">
          <AlertCircle className="h-4 w-4" />
          <AlertDescription>{error}</AlertDescription>
        </Alert>
      )}
    </div>
  )
}
