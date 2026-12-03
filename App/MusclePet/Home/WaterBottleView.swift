import SwiftUI

/// The lodge's water bottle (plan 7, Art/tools/barrel.mjs): water as a layer under the glass,
/// as high as today's glasses, masked by the bottle's silhouette.
struct WaterBottleView: View {
    /// 0…1.
    let level: Double

    /// Art units of the 120×160 bottle: full water reaches 56, empty is 152.
    static let aspect: CGFloat = 120.0 / 160.0
    private static let waterTop: CGFloat = 56.0 / 160.0
    private static let waterBottom: CGFloat = 152.0 / 160.0

    var body: some View {
        GeometryReader { geo in
            let height = geo.size.height
            let water = height * (Self.waterBottom - Self.waterTop) * min(max(level, 0), 1)
            ZStack {
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    VStack(spacing: 0) {
                        Color.waterShine.frame(height: min(water, height * 0.02))
                        Color.water
                    }
                    .frame(height: water)
                    Color.clear.frame(height: height * (1 - Self.waterBottom))
                }
                .mask(Image("barrel-water-mask").resizable())
                Image("barrel").resizable()
            }
        }
        .aspectRatio(Self.aspect, contentMode: .fit)
        .animation(.easeOut(duration: 0.4), value: level)
        .accessibilityHidden(true)
    }
}
