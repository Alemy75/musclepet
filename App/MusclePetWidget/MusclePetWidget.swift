import MusclePetCore
import SwiftUI
import WidgetKit

struct BeaverEntry: TimelineEntry {
    let date: Date
    let day: WidgetDay
    let name: String
}

/// Reads `widget-state.json` from the App Group. The app reloads the timeline after every
/// change; days ahead switch on their own at 04:00.
struct BeaverProvider: TimelineProvider {
    func placeholder(in context: Context) -> BeaverEntry {
        BeaverEntry(date: .now, day: WidgetState.placeholder.days[0], name: WidgetState.placeholder.name)
    }

    func getSnapshot(in context: Context, completion: @escaping (BeaverEntry) -> Void) {
        completion(entries().first ?? placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<BeaverEntry>) -> Void) {
        completion(Timeline(entries: entries(), policy: .never))
    }

    private func entries() -> [BeaverEntry] {
        let state = AppGroup.containerURL.flatMap { WidgetStateFile(directory: $0).read() } ?? .placeholder
        return state.entries(now: .now).map { BeaverEntry(date: $0.date, day: $0.day, name: state.name) }
    }
}

struct BeaverWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "BeaverWidget", provider: BeaverProvider()) { entry in
            BeaverEntryView(entry: entry)
        }
        .configurationDisplayName("Бобёр")
        .description("Сколько ладоней сегодня")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

private struct BeaverEntryView: View {
    let entry: BeaverEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        BeaverWidgetView(day: entry.day, name: entry.name, family: family)
            .containerBackground(Color.lodgeWall, for: .widget)
    }
}

@main
struct MusclePetWidgets: WidgetBundle {
    var body: some Widget {
        BeaverWidget()
    }
}
