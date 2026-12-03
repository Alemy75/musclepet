import MusclePetCore
import SwiftUI

/// "How is your goal?" (design §5.5), asked once after the third strength day at the default ceiling.
struct CeilingQuestionView: View {
    let goal: Int
    let onAnswer: (CeilingAnswer) -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Image(ArtName.beaver(.adult, .normal))
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 150)
                    .accessibilityHidden(true)
                Text("Как тебе норма?")
                    .font(.title2.bold())
                    .foregroundStyle(Color.ink)
                Text("Сейчас — \(goal) ладони в день.")
                    .font(.body)
                    .foregroundStyle(Color.ink)
                VStack(spacing: 10) {
                    answer("В самый раз", .justRight, primary: true, id: "ceilingRight")
                    answer("Хочу больше", .more, primary: false, id: "ceilingMore")
                    answer("Тяжело", .harder, primary: false, id: "ceilingLess")
                }
                .padding(.top, 6)
            }
            .padding(24)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("ceiling")
        .presentationDetents([.medium, .large])
        .interactiveDismissDisabled()
    }

    private func answer(_ title: LocalizedStringKey, _ value: CeilingAnswer, primary: Bool, id: String) -> some View {
        Button { onAnswer(value) } label: {
            Text(title)
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .foregroundStyle(primary ? Color.white : Color.ink)
                .background(primary ? Color.accentCoral : Color.white, in: RoundedRectangle(cornerRadius: 14))
                .overlay {
                    if !primary { RoundedRectangle(cornerRadius: 14).stroke(Color.ink.opacity(0.25), lineWidth: 1.5) }
                }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }
}
