import MusclePetCore
import SwiftUI
import WidgetKit

/// The widget (design §6.6): the beaver for its stage and mood, today's palms and the name.
/// Static art: Rive does not run in widgets.
struct BeaverWidgetView: View {
    let day: WidgetDay
    let name: String
    let family: WidgetFamily

    var body: some View {
        Group {
            if family == .systemMedium { medium } else { small }
        }
        .foregroundStyle(Color.ink)
        // a widget has a fixed size: past this the text would push the beaver out
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(PetDescription.accessibilityLabel(name: name, stage: day.stage, mood: day.mood)
            + ", " + String(localized: "\(day.palms) из \(day.goal) ладоней") + waterLabel)
    }

    private var beaver: some View {
        Image(ArtName.beaver(day.stage, day.mood))
            .resizable()
            .scaledToFit()
    }

    private var small: some View {
        VStack(spacing: 2) {
            beaver
            Text("\(day.palms) из \(day.goal)")
                .font(.headline.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(name)
                .font(.caption.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .opacity(0.8)
        }
    }

    private var medium: some View {
        HStack(spacing: 12) {
            beaver
            VStack(alignment: .leading, spacing: 6) {
                Text(name)
                    .font(.headline.weight(.bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                VStack(alignment: .leading, spacing: 4) {
                    palmsRow
                    if let glasses = day.glasses, let goal = day.waterGoal { glassesRow(glasses, of: goal) }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(.white, in: RoundedRectangle(cornerRadius: 12))
                Text("\(day.palms) из \(day.goal) ладоней")
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// One icon per palm of the goal, plus any palms over it (up to 10 in a day), on a white
    /// strip like the app's panel: empty palms are too pale on the lodge wall.
    private var palmsRow: some View {
        HStack(spacing: 3) {
            ForEach(0..<max(day.goal, day.palms), id: \.self) { index in
                Image(index < day.palms ? "icon-palm-full" : "icon-palm-empty")
                    .resizable()
                    .aspectRatio(1, contentMode: .fit)
                    .frame(maxWidth: 22)
            }
        }
    }

    /// Glasses under the palms on the same white strip (plan 7): fixed small icons, two sizes
    /// so even 10 glasses and a few over the goal stay in one row.
    private func glassesRow(_ glasses: Int, of goal: Int) -> some View {
        let count = max(goal, glasses)
        let side: CGFloat = count <= 8 ? 18 : 13
        return HStack(spacing: 2) {
            ForEach(0..<count, id: \.self) { index in
                Image(index < glasses ? "icon-glass-full" : "icon-glass-empty")
                    .resizable()
                    .frame(width: side, height: side)
            }
        }
    }

    private var waterLabel: String {
        guard let glasses = day.glasses, let goal = day.waterGoal else { return "" }
        return ", " + String(localized: "\(glasses) из \(goal) стаканов")
    }
}
