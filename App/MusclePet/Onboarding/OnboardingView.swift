import MusclePetCore
import SwiftUI

/// Four first-launch steps: welcome, the beaver's name, what a palm is, the starting goal.
struct OnboardingView: View {
    @State var model: OnboardingModel
    let onFinish: () -> Void
    /// VoiceOver moves to the new step's title; otherwise it stays on the button and the
    /// new text goes unread.
    @AccessibilityFocusState private var titleFocused: Bool

    var body: some View {
        ZStack {
            Color.lodgeWall.ignoresSafeArea()
            VStack(spacing: 16) {
                ScrollView {
                    content
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 24)
                        .padding(.top, 32)
                }
                .scrollBounceBehavior(.basedOnSize)
                button
                    .padding(.horizontal, 24)
                    .padding(.bottom, 12)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: model.step)
        .onChange(of: model.step) {
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(300))       // after the step's fade-in
                titleFocused = true
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch model.step {
        case .welcome:
            step(image: ArtName.beaver(.baby, .happy),
                 title: "Привет! Это твой бобёр.",
                 text: "Он растёт, когда ты ешь белок.")
        case .name:
            VStack(spacing: 18) {
                beaver(ArtName.beaver(.baby, .normal))
                Text("Как зовут твоего бобра?")
                    .font(.title2.bold())
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color.ink)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($titleFocused)
                TextField("Имя", text: $model.name)
                    .font(.title3)
                    .multilineTextAlignment(.center)
                    .padding(.vertical, 12)
                    .padding(.horizontal, 16)
                    .background(.white, in: RoundedRectangle(cornerRadius: 14))
                    .submitLabel(.done)
                    .onSubmit(model.next)
                    .accessibilityIdentifier("onboardingName")
                Text(model.nameTooLong ? "Не больше 20 символов" : "Имя можно поменять потом в настройках.")
                    .font(.footnote)
                    .foregroundStyle(Color.ink.opacity(0.7))
            }
        case .palm:
            VStack(spacing: 18) {
                Text("Что такое ладонь?")
                    .font(.title2.bold())
                    .foregroundStyle(Color.ink)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($titleFocused)
                PalmGuideView()
            }
        case .start:
            step(image: ArtName.beaver(.baby, .normal),
                 title: "Начнём с 2 ладоней в день",
                 text: "Бобёр растёт — растёт и норма.")
        }
    }

    private var button: some View {
        let isLast = model.step == .start
        return Button {
            if isLast {
                model.finish()
                onFinish()
            } else {
                model.next()
            }
        } label: {
            Text(isLast ? "Начать" : "Дальше")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .foregroundStyle(.white)
                .background(Color.accentCoral, in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .disabled(!model.canContinue)
        .opacity(model.canContinue ? 1 : 0.5)
        .accessibilityIdentifier(isLast ? "onboardingStart" : "onboardingNext")
    }

    private func step(image: String, title: LocalizedStringKey, text: LocalizedStringKey) -> some View {
        VStack(spacing: 18) {
            beaver(image)
            Text(title)
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($titleFocused)
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.ink)
            Text(text)
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.ink)
        }
    }

    private func beaver(_ name: String) -> some View {
        Image(name)
            .resizable()
            .scaledToFit()
            .frame(maxWidth: 220, maxHeight: 220)
            .accessibilityHidden(true)
    }
}
