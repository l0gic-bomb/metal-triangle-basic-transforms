import SwiftUI
import MetalKit

// MetalView - Адаптер для MTKView (поверхности для рендеринга)
// Напрямую вывод из MTKView(AppKit) в ContentView(switfUI) недоступен для этого требуется адаптер

// NSViewRepresentable - протокол, который позволяет использовать AppKit компоненты в SwiftUI

struct MetalView: NSViewRepresentable {
    
    //! Принемаемые из ContentView позиция, угол поворота и мастшаб
    let position: SIMD2<Float>
    let rotation : Float
    let scale : Float
    
    //! Используется для сохранения ссылки на сам Renderer
    class Coordinator {
        var renderer: Renderer?
        
        init() {
            print("Coordinator created")
        }

        deinit {
            print("Coordinator destroyed")
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }
    
    //! Создание поверхности для рендеринга, вызывается SwiftUI
    func makeNSView(context: Context) -> MTKView {
        print("Creating makeNSView")
        let view = MTKView()

        //! MTLDevice устройство, которое позволяет взаимодействовать с GPU
        guard let device = MTLCreateSystemDefaultDevice() else {
            fatalError("Metal is not supported")
        }

        //! Связывка с рендерером
        view.device = device
        view.clearColor = MTLClearColor(
            red: 0.5,
            green: 0.0,
            blue: 0.2,
            alpha: 1.0
        )
        
        let renderer = Renderer(device: device)

        context.coordinator.renderer = renderer
        view.delegate = renderer

        return view
    }

    //! Вызов при каждом обновлении представления
    func updateNSView(_ view: MTKView, context: Context) {
        context.coordinator.renderer?.position = position
        context.coordinator.renderer?.rotation = rotation
        context.coordinator.renderer?.scale.x = scale
        context.coordinator.renderer?.scale.y = scale
    }
}
