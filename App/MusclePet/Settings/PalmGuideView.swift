import SwiftUI

/// "What is a palm": the palm-portion illustration and one sentence (design §6.1, §6.5).
struct PalmGuideView: View {
    var body: some View {
        VStack(spacing: 14) {
            Image("palm-guide")
                .resizable()
                .scaledToFit()
                .frame(maxWidth: 340)
                .accessibilityLabel(Text("Мясо, рыба, творог и три яйца, каждая порция размером с ладонь"))
                .accessibilityIdentifier("palm-guide")
            Text("Порция белка размером с твою ладонь: кусок мяса, рыбы, творога или три яйца.")
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.ink)
        }
    }
}
