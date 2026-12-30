import SwiftUI

struct LaunchSequenceView: View {
    @Environment(AppState.self) private var state

    @State private var lightReveal: Double = 0.0
    @State private var slabScale: CGFloat = 0.92
    @State private var slabOpacity: Double = 0.0
    @State private var markReveal: CGFloat = 0.0
    @State private var textOpacity: Double = 0.0

    var body: some View {
        ZStack {
            // Tactile cast architectural white concrete GPU backdrop
            MetalAtmosphereView(mode: .launchAperture, intensity: lightReveal)
                .ignoresSafeArea()

            VStack(spacing: 28) {
                Spacer()

                // Sculptural Natural Honeyed-Oak Timber Card resting on Cast White Concrete!
                ZStack {
                    WoodSurfaceView(tone: .paleOak, cornerRadius: 34)
                        .frame(width: 340, height: 220)
                        .shadow(color: Color(red: 0.22, green: 0.16, blue: 0.10).opacity(0.18), radius: 34, y: 16)

                    VStack(spacing: 18) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(Color.white.opacity(0.92))
                                .frame(width: 68, height: 68)
                                .shadow(color: Color(red: 0.20, green: 0.14, blue: 0.09).opacity(0.10), radius: 12, y: 5)
                            KORAMark(size: 40, revealProgress: markReveal, showDatumDot: true)
                        }

                        VStack(spacing: 5) {
                            Text("Sable")
                                .font(KORATheme.serif(34, weight: .regular))
                                .tracking(1.0)
                                .foregroundStyle(KORATheme.espresso)

                            Text("Quiet intelligence, entirely yours.")
                                .font(.system(size: 12.5, weight: .regular))
                                .foregroundStyle(KORATheme.walnutDeep.opacity(0.85))
                        }
                        .opacity(textOpacity)
                    }
                }
                .scaleEffect(slabScale)
                .opacity(slabOpacity)

                Spacer()

                HStack(spacing: 8) {
                    Circle()
                        .fill(state.ollamaOnline ? KORATheme.statusEmerald : KORATheme.cedarAccent)
                        .frame(width: 6, height: 6)
                    Text(state.ollamaOnline ? "Ready on your Mac" : "Waking up locally…")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color(red: 0.98, green: 0.97, blue: 0.95))
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 9)
                .background(Capsule().fill(KORATheme.espresso))
                .opacity(textOpacity)
                .padding(.bottom, 34)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(KORATheme.springCinema) {
                state.showLaunchSequence = false
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.8)) {
                lightReveal = 1.0
            }
            withAnimation(.spring(response: 0.72, dampingFraction: 0.86).delay(0.06)) {
                slabScale = 1.0
                slabOpacity = 1.0
            }
            withAnimation(.spring(response: 0.78, dampingFraction: 0.86).delay(0.16)) {
                markReveal = 1.0
            }
            withAnimation(.easeOut(duration: 0.45).delay(0.32)) {
                textOpacity = 1.0
            }
        }
    }
}
