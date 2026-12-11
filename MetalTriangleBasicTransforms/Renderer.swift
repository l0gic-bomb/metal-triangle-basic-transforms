import MetalKit
import simd

/*
 Renderer - напрямую управляет отрисовкой
 Рендерим на MTKView, котором затем с помощью адаптера попадет на ContentView
 
 NSObject — базовый класс из экосистемы Apple, необходимый для соответствия MTKViewDelegate.
 MTKViewDelegate — протокол с методами, которые вызываются при необходимости отрисовки
 */

class Renderer: NSObject, MTKViewDelegate {
    let device: MTLDevice
    let commandQueue: MTLCommandQueue
    
    //! Позволяет связать графический конвейер с шейдерами
    let pipelineState: MTLRenderPipelineState
    //! Буфферы вершин треугольника и круга (pivot)
    let triangleBuffer : MTLBuffer
    let circleBuffer: MTLBuffer
    
    //! Позиция, вращения и мастштаб для соответствующих матриц.
    var position: SIMD2<Float> = .zero
    var rotation: Float = 0.0
    var scale : SIMD2<Float> = .init(repeating: 1.0)
    
    //! Центр масс / точка относительно которой происходят трансформации
    let pivot: SIMD2<Float>
    
    //! Соотношение между шириной и высотой экрана, используется для вычисления пропорции
    var aspectRatio: Float = 1.0
    
    //! Отключить / включить pivot
    let withPivot : Bool
    
    init(device: MTLDevice) {
        self.device = device
        self.commandQueue = device.makeCommandQueue()!
        self.pipelineState = Renderer.createPipeline(device: device)
        
        let triangleVertices: [SIMD2<Float>] = [
            .init(0, 0.5),
            .init(-0.5, -0.5),
            .init(0.5, -0.5),
        ]
        self.triangleBuffer = device.makeBuffer(
            bytes: triangleVertices,
            length: MemoryLayout<SIMD2<Float>>.stride * triangleVertices.count,
            options: []
        )!
        
        let circeVertices = Self.createCircleVertices(center: Self.calculateCircleCentre(vertices: triangleVertices), radius: 0.01, segments: 64)
        self.circleBuffer = device.makeBuffer(
            bytes: circeVertices,
            length: MemoryLayout<SIMD2<Float>>.stride * circeVertices.count,
            options: []
        )!
        
        pivot = Self.calculateCircleCentre(vertices: triangleVertices)
        withPivot = true
        
        super.init()
        print("Creating Renderer")
    }
    
    deinit {
        print("Renderer destroyed")
    }
    
    // !!! Высление вершин / позиций / матриц !!!
    
    //! Вычисление центра круга / pivot
    static func calculateCircleCentre(vertices : [SIMD2<Float>]) -> SIMD2<Float> {
        var result : SIMD2<Float> = .zero
        
        for vertex in vertices {
            result.x += vertex.x
            result.y += vertex.y
        }
        result.x /= Float(vertices.count)
        result.y /= Float(vertices.count)
        
        return result
    }
    
    //! Вычисление вершин круга
    static func createCircleVertices(
        center: SIMD2<Float>,
        radius: Float,
        segments: Int
    ) -> [SIMD2<Float>] {
        var vertices: [SIMD2<Float>] = []
        let oneAngle = 2 * Float.pi / Float(segments) // угол между вершинами
        
        for i in 0...segments {
            let angle = Float(i) * oneAngle // перемещаем на следующий угол
            // по косинусу определяем x, по синусу y
            let point = SIMD2(center.x + radius * cos(angle), center.y + radius * sin(angle))
            vertices.append(point)
        }

        return vertices
    }
    
    //! Вычисление матрицы масштабирования
    func createScaleMatrix(scale : SIMD2<Float>) -> simd_float4x4 {
        return simd_float4x4(columns: (
            SIMD4<Float>(scale.x, 0, 0, 0),
            SIMD4<Float>(0, scale.y, 0, 0),
            SIMD4<Float>(0, 0, 1, 0),
            SIMD4<Float>(0, 0, 0, 1)
        ))
    }
    
    //! Вычисление матрицы поворота
    func createRotationMatrix(angle: Float) -> simd_float4x4 {
        let c = cos(angle)
        let s = sin(angle)

        return simd_float4x4(columns: (
            SIMD4<Float>(c, s, 0, 0),
            SIMD4<Float>(-s, c, 0, 0),
            SIMD4<Float>(0, 0, 1, 0),
            SIMD4<Float>(0, 0, 0, 1)
        ))
    }
    
    //! Применение всех трансформаций
    func createTransformMatrix() -> simd_float4x4 {
        var transformMatrix = matrix_identity_float4x4
        

        // Из-за использования центра вращения / мастшабирования требуются смещения на pivot
        var toOrigin = matrix_identity_float4x4
        toOrigin.columns.3 = SIMD4<Float>(-pivot.x, -pivot.y, 0, 1)
        // И обратно
        var fromOrigin = matrix_identity_float4x4
        fromOrigin.columns.3 = SIMD4<Float>(pivot.x, pivot.y, 0, 1)
        
        // Translate
        var translateMatrix = matrix_identity_float4x4
        translateMatrix.columns.3 = SIMD4<Float>(position.x, position.y, 0, 1)
        // Rotation
        let rotationMatrix = createRotationMatrix(angle: rotation * Float.pi / 180)
        // Scale
        let scaleMatrix = createScaleMatrix(scale: scale)
        
        // Aspect ratio
        var aspectRatioMatrix = matrix_identity_float4x4
        aspectRatioMatrix.columns.0 = SIMD4<Float>(1 / aspectRatio, 0, 0, 0)
        
        if (withPivot) {
            transformMatrix = translateMatrix * aspectRatioMatrix * fromOrigin * rotationMatrix * scaleMatrix * toOrigin
        } else {
            transformMatrix =  translateMatrix * aspectRatioMatrix * rotationMatrix * scaleMatrix
        }
        
        return transformMatrix
    }
    
    static func createPipeline(device: MTLDevice) -> MTLRenderPipelineState {
        // Возвращает библиотеку с шейдерами
        let library = device.makeDefaultLibrary()!

        let vertexFunction = library.makeFunction(name: "vertexMain")!
        let fragmentFunction = library.makeFunction(name: "fragmentMain")!

        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = vertexFunction
        descriptor.fragmentFunction = fragmentFunction
        descriptor.colorAttachments[0].pixelFormat = .bgra8Unorm

        return try! device.makeRenderPipelineState(
            descriptor: descriptor
        )
    }
    
    //! Задание команд для encoder
    func drawPrimitives(encoder : MTLRenderCommandEncoder) {
        var transformMatrix = createTransformMatrix()
        
        //! Передача матрицы transform всем объектам
        encoder.setVertexBytes(
            &transformMatrix,
            length: MemoryLayout<simd_float4x4>.stride,
            index: 1
        )
        
        //! Передача данных треугольника
        encoder.setVertexBuffer(triangleBuffer, offset: 0, index: 0)
        var triangleColor = SIMD4<Float>(1.0, 0.3, 0.2, 1.0)
        encoder.setFragmentBytes(
            &triangleColor,
            length: MemoryLayout<SIMD4<Float>>.stride,
            index: 0
        )
        encoder.drawPrimitives(
            type: .triangle,
            vertexStart: 0,
            vertexCount: 3
        )
        
        //! Передача данных круга
        encoder.setVertexBuffer(circleBuffer, offset: 0, index: 0)
        var circleColor = SIMD4<Float>(0.0, 0.0, 0.0, 1.0)
        encoder.setFragmentBytes(
            &circleColor,
            length: MemoryLayout<SIMD4<Float>>.stride,
            index: 0
        )
        encoder.drawPrimitives(
            type: .lineStrip,
            vertexStart: 0,
            vertexCount: 65
        )
    }

    func draw(in view: MTKView) {
        // Хранит закодированные команды, которые будут отправлены на GPU
        guard let commandBuffer = commandQueue.makeCommandBuffer() else {
            return
        }
        // Представляет поверхность с текстурой, в которую рисуется текущий кадр и которая затем отображается на экране
        guard let drawable = view.currentDrawable else {
            return
        }
        // Описывает, куда рисовать, нужно ли очистить поверхность перед отрисовкой и что делать с результатом после неё
        guard let renderPassDescriptor = view.currentRenderPassDescriptor else {
            return
        }
        // Позволяет записывать конкретные команды рендеринга в commandBuffer: привязку буферов, шейдеров, отрисовку примитивов
        guard let encoder = commandBuffer.makeRenderCommandEncoder(
            descriptor: renderPassDescriptor
        ) else {
            return
        }
        
        //! Передаем информацию о том как обрабатывать геометрию
        encoder.setRenderPipelineState(pipelineState)
        //! Записываем графические команды
        drawPrimitives(encoder: encoder)
        
        //! Завершаем запись графических команд
        encoder.endEncoding()
        //! Планируем отображение результата
        commandBuffer.present(drawable)
        //! Отправляем команды GPU
        commandBuffer.commit()
    }
    
    
    //! Функция вызывается при каждом изменении размеров экрана
    //! Используем для вычисления aspectRatio
    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize)
    {
        if (size.height == 0 || size.width == 0) {
            return
        }
        aspectRatio = Float(size.width) / Float(size.height)
    }
}
