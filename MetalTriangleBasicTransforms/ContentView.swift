import SwiftUI

import SwiftUI

struct ContentView: View {

    @State private var positionX: Float = 0.0
    @State private var positionY: Float = 0.0
    @State private var rotation: Float = 0.0
    @State private var scale : Float = 1.0

    var body: some View {
        VStack {
            MetalView(position: SIMD2<Float>(positionX, positionY), rotation: rotation, scale: scale)

            HStack {
                Text("X")
                Slider(value: $positionX, in: -1.0...1.0)
                Text(String(format: "%.2f", positionX))
                    .monospacedDigit()
                    .frame(width: 50, alignment: .trailing)
                Text("Y")
                Slider(value: $positionY, in: -1.0...1.0)
                Text(String(format: "%.2f", positionY))
                    .monospacedDigit()
                    .frame(width: 50, alignment: .trailing)
            }
            HStack {
                Text("Rotation")
                Slider(value: $rotation, in: -180...180)
                Text(String(format: "%.0f°", rotation))
                    .monospacedDigit()
                    .frame(width: 50, alignment: .trailing)
            }
            HStack {
                Text("Scale")
                Slider(value: $scale, in: 0...2)
                Text(String(format: "%.0f°", scale))
                    .monospacedDigit()
                    .frame(width: 50, alignment: .trailing)
            }
        }
        .padding()
    }
}

#Preview {
    ContentView()
}
