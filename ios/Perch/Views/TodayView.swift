import SwiftUI

struct TodayView: View {
    @Environment(Journal.self) private var journal
    @State private var showingSettings = false

    var body: some View {
        Screen(load: journal.today) { today in
            let recent = journal.visible(today.recent)
            ScrollView {
                if let latest = recent.first {
                    VStack(alignment: .leading, spacing: 28) {
                        LatestVisit(visit: latest, isNew: latest.id == today.latest?.id && today.latest?.isFirstVisit == true)
                        TodaySummary(today: today)
                        if recent.count > 1 {
                            RecentVisits(visits: Array(recent.dropFirst().prefix(6)))
                        }
                    }
                    .padding()
                } else {
                    ContentUnavailableView(
                        "No Visitors Yet",
                        systemImage: "bird",
                        description: Text("The first bird Perch identifies will appear here.")
                    )
                    .containerRelativeFrame(.vertical) { height, _ in height * 0.7 }
                }
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Today")
        .navigationSubtitle(Date.now.formatted(.dateTime.weekday(.wide).month(.wide).day()))
        .toolbar {
            Button("Settings", systemImage: "gearshape") { showingSettings = true }
        }
        .sheet(isPresented: $showingSettings) { SettingsView() }
    }
}

private struct LatestVisit: View {
    let visit: Visit
    let isNew: Bool

    var body: some View {
        VisitLink(visit: visit) {
            Photo(path: visit.photo)
                .aspectRatio(1, contentMode: .fit)
                .overlay(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(isNew ? "First Visit" : "Latest Visitor")
                            .font(.subheadline.bold())
                            .opacity(0.85)
                        Text(visit.name)
                            .font(.title.bold())
                        Text(visit.capturedAt, format: .relative(presentation: .named))
                            .font(.subheadline)
                            .opacity(0.85)
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .padding(.top, 60)
                    .background {
                        LinearGradient(colors: [.clear, .black.opacity(0.7)], startPoint: .top, endPoint: .bottom)
                    }
                }
                .clipShape(.rect(cornerRadius: 26))
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

private struct TodaySummary: View {
    let today: Today

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(alignment: .top) {
                Stat(title: "Visits", value: today.visitsToday.formatted())
                Stat(title: "Species", value: today.speciesToday.formatted())
                Stat(title: "Busiest", value: today.busiestHour.map(Hour.label) ?? "–")
            }
            if today.visitsToday > 0 {
                ActivityChart(hours: today.hourlyActivity)
            }
        }
        .padding(20)
        .card()
    }
}

private struct RecentVisits: View {
    let visits: [Visit]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Recent")
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                NavigationLink("See All", value: Route.history)
            }
            VStack(spacing: 0) {
                ForEach(visits) { visit in
                    VisitLink(visit: visit) {
                        VisitRow(visit: visit)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                    }
                    if visit.id != visits.last?.id {
                        Divider().padding(.leading, 84)
                    }
                }
            }
            .card()
        }
    }
}
